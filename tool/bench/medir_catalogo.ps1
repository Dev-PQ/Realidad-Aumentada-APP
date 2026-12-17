<#
.SYNOPSIS
  Mide la carga del catalogo en sus dos casos: primera ejecucion y con copia guardada.

.DESCRIPTION
  La app debe estar instalada en el telefono con:

    flutter run --release --dart-define=BENCH=true --dart-define=BENCH_AUTO=true

  Fase 1 (primera ejecucion): en cada repeticion BORRA LOS DATOS DE LA APP
  (pm clear), la abre y espera el registro 'precarga_bloqueante'. Como pm clear
  tambien borra bench.csv, copia el archivo despues de cada repeticion.

  Fase 2 (copia guardada): abre la app una vez para que guarde el catalogo y
  la multimedia, y luego repite arranques en frio esperando el registro 'disco'.

  Los CSV quedan en resultados\catalogo_<fecha>\.

.EXAMPLE
  .\tool\bench\medir_catalogo.ps1 -Repeticiones 3      # prueba corta
  .\tool\bench\medir_catalogo.ps1 -Repeticiones 35     # medicion definitiva
#>
param(
    [int]$Repeticiones = 35,
    [int]$LimiteSeg = 90,
    [int]$PreparacionSeg = 120
)
$ErrorActionPreference = 'Continue'  # adb escribe avisos en stderr
. (Join-Path $PSScriptRoot 'comun.ps1')

$adb = Get-Adb
Assert-Dispositivo $adb
Write-Host ("Dispositivo: {0}" -f (Get-InfoDispositivo $adb))

$dir = Join-Path (New-CarpetaResultados) ("catalogo_{0}" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Path $dir | Out-Null

function Open-App {
    & $adb shell am start -W -n "$Script:Paquete/.MainActivity" | Out-Null
}

# Filas de bench.csv que corresponden a un registro del catalogo.
function Get-Filas([string]$Objeto) {
    $texto = & $adb shell "cat $Script:CsvEnDispositivo 2>/dev/null"
    return @($texto | Where-Object { $_ -match ",catalogo_datos,$Objeto," })
}

# Espera hasta que existan al menos $Cantidad filas; devuelve la ultima o $null.
function Wait-Filas([string]$Objeto, [int]$Cantidad) {
    $fin = (Get-Date).AddSeconds($LimiteSeg)
    while ((Get-Date) -lt $fin) {
        $filas = @(Get-Filas $Objeto)
        if ($filas.Count -ge $Cantidad) { return $filas[-1] }
        Start-Sleep -Seconds 1
    }
    return $null
}

function Show-Fila([string]$Fila) {
    if (-not $Fila) { Write-Warning '  sin registro dentro del tiempo limite'; return }
    $c = $Fila.Split(',')
    Write-Host ("  {0}: {1} ms ({2})" -f $c[5], $c[8], $c[7])
}

function Clear-DatosApp {
    $r = & $adb shell pm clear $Script:Paquete
    if ("$r" -notmatch 'Success') {
        throw "No se pudieron borrar los datos de la app ($r). En Xiaomi active 'Depuracion USB (Ajustes de seguridad)' en Opciones de desarrollador."
    }
}

Write-Host "`n== Fase 1: primera ejecucion ($Repeticiones repeticiones) =="
for ($i = 1; $i -le $Repeticiones; $i++) {
    Write-Host ("Repeticion {0} de {1}" -f $i, $Repeticiones)
    Clear-DatosApp
    Start-Sleep -Seconds 2
    Open-App
    Show-Fila (Wait-Filas 'precarga_bloqueante' 1)
    Start-Sleep -Seconds 2
    & $adb shell am force-stop $Script:Paquete
    & $adb pull $Script:CsvEnDispositivo (Join-Path $dir ("primera_{0:D2}.csv" -f $i)) | Out-Null
}

Write-Host "`n== Fase 2: con copia guardada ($Repeticiones repeticiones) =="
Write-Host "Preparando la copia en el telefono ($PreparacionSeg s)..."
Clear-DatosApp
Open-App
Start-Sleep -Seconds $PreparacionSeg
& $adb shell am force-stop $Script:Paquete
& $adb shell rm $Script:CsvEnDispositivo

for ($i = 1; $i -le $Repeticiones; $i++) {
    Write-Host ("Repeticion {0} de {1}" -f $i, $Repeticiones)
    Open-App
    Show-Fila (Wait-Filas 'disco' $i)
    Start-Sleep -Seconds 5   # deja terminar la actualizacion en segundo plano
    & $adb shell am force-stop $Script:Paquete
    Start-Sleep -Seconds 2
}
& $adb pull $Script:CsvEnDispositivo (Join-Path $dir 'copia_guardada.csv') | Out-Null

Write-Host "`nResultados en: $dir"
Write-Host "Estadisticos:"
Write-Host ("  dart tool\bench\bench_stats.dart --latex={0}\tablas.tex {0}\*.csv" -f $dir)
