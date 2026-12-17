<#
.SYNOPSIS
  Prueba de estabilidad automatizada con UI/Application Exerciser Monkey.

.DESCRIPTION
  Envía eventos aleatorios (toques, gestos, navegación) a la app y cuenta los
  cierres inesperados (CRASH), las aplicaciones sin respuesta (ANR) y los
  fallos nativos registrados por Android. La semilla (-Semilla) hace que la
  secuencia de eventos sea reproducible.

  Genera en resultados\:
    monkey_<fecha>.txt   salida completa de monkey
    logcat_<fecha>.txt   registro del sistema durante la prueba
    estabilidad_<fecha>.txt  resumen con los conteos

.EXAMPLE
  .\estabilidad_monkey.ps1 -Eventos 2000 -Corridas 10
#>
param(
    [int]$Eventos = 2000,
    [int]$Corridas = 10,
    [int]$Semilla = 2026,
    [int]$PausaMs = 250
)
$ErrorActionPreference = 'Continue'  # adb escribe avisos en stderr; los errores propios usan throw
. (Join-Path $PSScriptRoot 'comun.ps1')

$adb = Get-Adb
Assert-Dispositivo $adb
$info = Get-InfoDispositivo $adb
$dir = New-CarpetaResultados
$sello = Get-Date -Format 'yyyyMMdd_HHmmss'
$monkeyTxt = Join-Path $dir "monkey_$sello.txt"
$logcatTxt = Join-Path $dir "logcat_$sello.txt"
$resumenTxt = Join-Path $dir "estabilidad_$sello.txt"

try { & $adb logcat -G 16M | Out-Null } catch { }

$crashes = 0; $anrs = 0; $nativos = 0; $corridasOk = 0
for ($c = 1; $c -le $Corridas; $c++) {
    $seed = $Semilla + $c
    Write-Host ("Corrida {0} de {1} (semilla {2}, {3} eventos)" -f $c, $Corridas, $seed, $Eventos)
    & $adb logcat -c
    & $adb shell am force-stop $Script:Paquete
    $salida = & $adb shell monkey -p $Script:Paquete -s $seed --throttle $PausaMs `
        --pct-syskeys 0 --pct-appswitch 5 --monitor-native-crashes `
        --ignore-crashes --ignore-timeouts -v $Eventos
    $salida | Out-File -FilePath $monkeyTxt -Encoding utf8 -Append
    $log = & $adb logcat -d
    $log | Out-File -FilePath $logcatTxt -Encoding utf8 -Append

    $cCrash = @($salida | Select-String "// CRASH: $([regex]::Escape($Script:Paquete))").Count
    $cAnr = @($salida | Select-String "// NOT RESPONDING: $([regex]::Escape($Script:Paquete))").Count
    $cNativo = @($log | Select-String 'Fatal signal' |
        Where-Object { $_.Line -match [regex]::Escape($Script:Paquete) }).Count
    $crashes += $cCrash; $anrs += $cAnr; $nativos += $cNativo
    if (($cCrash + $cAnr + $cNativo) -eq 0) { $corridasOk++ }
    Write-Host ("  CRASH={0}  ANR={1}  nativos={2}" -f $cCrash, $cAnr, $cNativo)
}
& $adb shell am force-stop $Script:Paquete

$resumen = @"
Prueba de estabilidad con Monkey - $(Get-Date -Format 'yyyy-MM-dd HH:mm')
Dispositivo: $info
Corridas: $Corridas  |  Eventos por corrida: $Eventos  |  Pausa: $PausaMs ms  |  Semilla base: $Semilla
Eventos totales: $($Eventos * $Corridas)
Corridas sin fallos: $corridasOk de $Corridas ($([math]::Round(100.0 * $corridasOk / $Corridas, 1)) %)
Cierres inesperados (CRASH): $crashes
Aplicación sin respuesta (ANR): $anrs
Fallos nativos (Fatal signal): $nativos
"@
$resumen | Out-File -FilePath $resumenTxt -Encoding utf8
Write-Host ''
Write-Host $resumen
Write-Host "Resumen guardado en: $resumenTxt"
Copy-BenchCsv $adb | Out-Null
