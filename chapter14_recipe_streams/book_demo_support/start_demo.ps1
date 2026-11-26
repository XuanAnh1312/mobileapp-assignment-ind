$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$origin = 'http://127.0.0.1:8788'
$adbCandidates = @(
    "$env:ANDROID_HOME/platform-tools/adb.exe"
    "$env:ANDROID_SDK_ROOT/platform-tools/adb.exe"
    "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
    'D:/avd-androi/platform-tools/adb.exe'
)

try {
    $node = (Get-Command node.exe -ErrorAction Stop).Source
    $adb = $adbCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (!$adb) {
        $adb = (Get-Command adb.exe -ErrorAction Stop).Source
    }
    $devices = & $adb devices
    $device = $devices | Where-Object { $_ -match '^emulator-\d+\s+device\s*$' } | Select-Object -First 1
    if (!$device) {
        throw 'Hay mo may ao Android, cho khoi dong xong va bam RUN_DEMO.cmd lai.'
    }
    $deviceId = ($device -split '\s+')[0]

    function Test-DemoServer {
        try {
            $state = Invoke-RestMethod -Uri "$origin/api/bookmarks" -TimeoutSec 2
            return $state.type -eq 'snapshot'
        } catch {
            return $false
        }
    }

    if (!(Test-DemoServer)) {
        $env:DEMO_MODE = 'book'
        $env:DEMO_PORT = '8788'
        $server = Join-Path $project 'presentation_web/server/server.mjs'
        Start-Process -FilePath $node -ArgumentList @('"' + $server + '"') -WorkingDirectory $project -WindowStyle Hidden
        $ready = $false
        for ($attempt = 0; $attempt -lt 15; $attempt++) {
            if (Test-DemoServer) {
                $ready = $true
                break
            }
            Start-Sleep -Milliseconds 500
        }
        if (!$ready) { throw 'Backend khong khoi dong duoc tai cong 8788.' }
    }

    # Install this APK to select the book UI with the flowchart connection.
    $apk = Join-Path $PSScriptRoot 'build/chapter14-book-flowchart.apk'
    if (!(Test-Path -LiteralPath $apk)) { throw "Khong tim thay APK: $apk" }
    & $adb -s $deviceId install -r $apk
    if ($LASTEXITCODE -ne 0) { throw 'Cai APK tren may ao that bai.' }
    & $adb -s $deviceId shell am start -n com.kodeco.recipe_finder/.MainActivity
    if ($LASTEXITCODE -ne 0) { throw 'Khong mo duoc app sach.' }
    Start-Process -FilePath "$origin/"
    Write-Host 'Da mo app Chapter 14 va web flowchart.'
    exit 0
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
