<#
.SYNOPSIS
  Copia bench.csv del teléfono a tool\bench\resultados\ (con fecha y hora).

.PARAMETER Borrar
  Después de copiarlo, elimina bench.csv del teléfono para empezar una serie
  de mediciones nueva.

.EXAMPLE
  .\obtener_csv.ps1
  .\obtener_csv.ps1 -Borrar
#>
param([switch]$Borrar)
$ErrorActionPreference = 'Continue'  # adb escribe avisos en stderr; los errores propios usan throw
. (Join-Path $PSScriptRoot 'comun.ps1')

$adb = Get-Adb
Assert-Dispositivo $adb
Write-Host ("Dispositivo: {0}" -f (Get-InfoDispositivo $adb))
$copia = Copy-BenchCsv $adb
if ($Borrar -and $copia) {
    & $adb shell rm $Script:CsvEnDispositivo
    Write-Host 'bench.csv eliminado del teléfono (la copia quedó en resultados\).'
}
