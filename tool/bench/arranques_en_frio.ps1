<#
.SYNOPSIS
  Repite arranques en frío de la app para medir el catálogo con n >= 30.

.DESCRIPTION
  En cada repetición cierra por completo la app (am force-stop), la vuelve a
  abrir y espera a que cargue el catálogo. La app debe estar instalada con:

    flutter run --release --dart-define=BENCH=true --dart-define=BENCH_AUTO=true

  (BENCH_AUTO hace que la pantalla de bienvenida pase sola al inicio.)

  Registra además el tiempo de arranque que informa Android (am start -W,
  "TotalTime": desde el lanzamiento hasta el primer cuadro de la actividad)
  en resultados\arranque_android_<fecha>.csv, con el mismo formato que
  bench.csv, y al final copia bench.csv del teléfono a resultados\.

.EXAMPLE
  .\arranques_en_frio.ps1 -Repeticiones 35 -EsperaSeg 12
#>
param(
    [int]$Repeticiones = 35,
    [int]$EsperaSeg = 12
)
$ErrorActionPreference = 'Continue'  # adb escribe avisos en stderr; los errores propios usan throw
. (Join-Path $PSScriptRoot 'comun.ps1')

$adb = Get-Adb
Assert-Dispositivo $adb
$info = Get-InfoDispositivo $adb
Write-Host "Dispositivo: $info"

$dir = New-CarpetaResultados
$csvAndroid = Join-Path $dir ("arranque_android_{0}.csv" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
'fecha_hora,sesion,modo,so,escenario,objeto,condicion,resultado,valor_ms,extra' |
    Out-File -FilePath $csvAndroid -Encoding utf8

for ($i = 1; $i -le $Repeticiones; $i++) {
    Write-Host ("Arranque en frío {0} de {1}" -f $i, $Repeticiones)
    & $adb shell am force-stop $Script:Paquete
    Start-Sleep -Seconds 2
    $salida = & $adb shell am start -W -n "$Script:Paquete/.MainActivity"
    $total = ($salida | Select-String 'TotalTime:\s*(\d+)').Matches |
        ForEach-Object { $_.Groups[1].Value } | Select-Object -First 1
    $ok = if ($total) { 'ok' } else { 'error' }
    $fila = @(
        (Get-Date -Format 'o'), "arranque$i", 'release', ($info -replace ',', ' '),
        'arranque_android', 'TotalTime', 'primera', $ok, $total, 'am start -W'
    ) -join ','
    $fila | Out-File -FilePath $csvAndroid -Encoding utf8 -Append
    Start-Sleep -Seconds $EsperaSeg
}

& $adb shell am force-stop $Script:Paquete
Write-Host "Tiempos de arranque de Android: $csvAndroid"
Copy-BenchCsv $adb | Out-Null
