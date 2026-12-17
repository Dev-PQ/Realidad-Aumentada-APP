<#
.SYNOPSIS
  Mide la carga del visor 3D automatizando las aperturas por USB.

.DESCRIPTION
  Por cada ronda y danza: cierra la app, la abre, entra a la ficha de la danza
  y abre el visor varias veces (la primera queda como "primera" y las demas
  como "repetida"). Requiere la app compilada con BENCH=true y BENCH_AUTO=true,
  los modelos ya descargados y el telefono desbloqueado.
  Las posiciones se leen de la pantalla con uiautomator.
  Guarda bench.csv y un resumen en resultados\visor_<fecha>\.

.EXAMPLE
  .\medir_visor.ps1 -Rondas 5 -Aperturas 5
#>
param(
    [int]$Rondas = 5,
    [int]$Aperturas = 5,
    [int]$LimiteSeg = 30,
    [string[]]$Danzas = @('Alzados', 'Qanchi de Mamuera', "Q'ello Qanchi",
        'Qhashwa de Checca', 'Tupay', 'Wallatas')
)
$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'comun.ps1')

$adb = Get-Adb
Assert-Dispositivo $adb
$dir = Join-Path (New-CarpetaResultados) ("visor_{0}" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Path $dir | Out-Null

function Get-Nodos {
    & $adb shell rm -f /sdcard/ui.xml
    & $adb shell uiautomator dump /sdcard/ui.xml | Out-Null
    $texto = (& $adb shell cat /sdcard/ui.xml) -join ''
    if (-not $texto.StartsWith('<?xml')) { return @() }
    return @(([xml]$texto).SelectNodes('//node[@content-desc!=""]'))
}

# Busca un elemento cuyo texto empiece por $Prefijo y devuelve su centro.
function Find-Centro([string]$Prefijo, [int]$Intentos = 8, [switch]$Desplazar) {
    for ($i = 0; $i -lt $Intentos; $i++) {
        $n = Get-Nodos | Where-Object {
            $d = $_.GetAttribute('content-desc')
            $d.StartsWith($Prefijo) -or $d.StartsWith("Danza $Prefijo")
        } | Select-Object -First 1
        if ($n) {
            $b = [regex]::Matches($n.GetAttribute('bounds'), '\d+') | ForEach-Object { [int]$_.Value }
            return @([int](($b[0] + $b[2]) / 2), [int](($b[1] + $b[3]) / 2))
        }
        if ($Desplazar) { & $adb shell input swipe 640 2000 640 1100 400 }
        Start-Sleep -Milliseconds 800
    }
    return $null
}

function Invoke-Toque($Punto) { & $adb shell input tap $Punto[0] $Punto[1] }

function Get-Cargas {
    return @(& $adb shell cat $Script:CsvEnDispositivo 2>$null |
        Where-Object { $_ -match ',ra_modelo_cargado,' }).Count
}

& $adb shell rm -f $Script:CsvEnDispositivo
$fallos = @()
for ($r = 1; $r -le $Rondas; $r++) {
    foreach ($danza in $Danzas) {
        & $adb shell am force-stop $Script:Paquete
        & $adb shell am start -n "$($Script:Paquete)/.MainActivity" | Out-Null
        $tab = Find-Centro "Danzas`nTab"
        if (-not $tab) { $fallos += "ronda $r, $danza : no se encontro la pestana Danzas"; continue }
        Invoke-Toque $tab
        Start-Sleep -Seconds 1
        $tarjeta = Find-Centro $danza -Desplazar
        if (-not $tarjeta) { $fallos += "ronda $r, $danza : no se encontro la tarjeta"; continue }
        Invoke-Toque $tarjeta
        $boton = Find-Centro 'Ver en realidad aumentada'
        if (-not $boton) { $fallos += "ronda $r, $danza : no se encontro el boton del visor"; continue }

        $ok = 0
        for ($a = 1; $a -le $Aperturas; $a++) {
            $antes = Get-Cargas
            Invoke-Toque $boton
            $reloj = [System.Diagnostics.Stopwatch]::StartNew()
            $cargo = $false
            while ($reloj.Elapsed.TotalSeconds -lt $LimiteSeg) {
                Start-Sleep -Milliseconds 700
                if ((Get-Cargas) -gt $antes) { $cargo = $true; break }
            }
            if ($cargo) { $ok++ } else { $fallos += "ronda $r, $danza, apertura $a : sin carga en $LimiteSeg s" }
            Start-Sleep -Milliseconds 800
            & $adb shell input keyevent 4
            Start-Sleep -Milliseconds 1500
        }
        Write-Host ("Ronda {0}/{1}  {2}: {3} de {4} cargas" -f $r, $Rondas, $danza, $ok, $Aperturas)
    }
}
& $adb shell am force-stop $Script:Paquete
& $adb pull $Script:CsvEnDispositivo (Join-Path $dir 'bench.csv') | Out-Null

$resumen = @(
    "Visor 3D - $(Get-Date -Format 'yyyy-MM-dd HH:mm')",
    "Dispositivo: $(Get-InfoDispositivo $adb)",
    "Rondas: $Rondas  |  Aperturas por ronda y danza: $Aperturas  |  Danzas: $($Danzas.Count)",
    "Fallos: $($fallos.Count)"
) + $fallos
$resumen | Out-File -FilePath (Join-Path $dir 'resumen.txt') -Encoding utf8
$resumen | ForEach-Object { Write-Host $_ }
Write-Host "Resultados en: $dir"
