# Funciones comunes de los scripts de medición (Windows PowerShell 5.1+).

$Script:Paquete = 'com.unsaac.danzas_cusco_ar'
$Script:CsvEnDispositivo = "/sdcard/Android/data/$Script:Paquete/files/bench.csv"
$Script:CarpetaResultados = Join-Path $PSScriptRoot 'resultados'

function Get-Adb {
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $candidatos = @(
        (Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'),
        $(if ($env:ANDROID_HOME) { Join-Path $env:ANDROID_HOME 'platform-tools\adb.exe' }),
        $(if ($env:ANDROID_SDK_ROOT) { Join-Path $env:ANDROID_SDK_ROOT 'platform-tools\adb.exe' })
    )
    foreach ($p in $candidatos) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    throw 'No se encontró adb. Instale Android SDK Platform-Tools o agréguelo al PATH.'
}

function Assert-Dispositivo([string]$Adb) {
    $lineas = & $Adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' }
    if (-not $lineas) {
        throw 'No hay ningún dispositivo Android conectado con depuración USB autorizada (adb devices).'
    }
    if (@($lineas).Count -gt 1) {
        throw 'Hay más de un dispositivo conectado; deje solo el teléfono de pruebas.'
    }
}

function New-CarpetaResultados {
    if (-not (Test-Path $Script:CarpetaResultados)) {
        New-Item -ItemType Directory -Path $Script:CarpetaResultados | Out-Null
    }
    return $Script:CarpetaResultados
}

# Copia bench.csv del teléfono a resultados\ con marca de fecha y hora.
function Copy-BenchCsv([string]$Adb) {
    $dir = New-CarpetaResultados
    $destino = Join-Path $dir ("bench_{0}.csv" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    & $Adb pull $Script:CsvEnDispositivo $destino | Out-Null
    if (Test-Path $destino) {
        Write-Host "CSV copiado a: $destino"
        return $destino
    }
    Write-Warning "No se encontró $Script:CsvEnDispositivo. ¿La app se compiló con --dart-define=BENCH=true?"
    return $null
}

# Datos del teléfono para la ficha de registro (Anexo B).
function Get-InfoDispositivo([string]$Adb) {
    $marca = (& $Adb shell getprop ro.product.manufacturer).Trim()
    $modelo = (& $Adb shell getprop ro.product.model).Trim()
    $android = (& $Adb shell getprop ro.build.version.release).Trim()
    $sdk = (& $Adb shell getprop ro.build.version.sdk).Trim()
    return "$marca $modelo, Android $android (API $sdk)"
}
