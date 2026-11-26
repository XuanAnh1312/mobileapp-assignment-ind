param(
    [string]$Flutter = 'flutter',
    [string]$JavaHome = $env:JAVA_HOME,
    [string]$AndroidSdk = $env:ANDROID_HOME,
    [string]$Device = 'emulator-5554',
    [string]$FlowchartOrigin,
    [switch]$BuildOnly
)

$ErrorActionPreference = 'Stop'
$flutterCommand = (Get-Command $Flutter -CommandType Application).Source
$flutterSdk = Split-Path -Parent (Split-Path -Parent $flutterCommand)
if (!$JavaHome -or !(Test-Path -LiteralPath (Join-Path $JavaHome 'bin/java.exe'))) {
    throw 'Truyen duong dan JDK 17 qua -JavaHome.'
}
if (!$AndroidSdk -or !(Test-Path -LiteralPath (Join-Path $AndroidSdk 'platform-tools/adb.exe'))) {
    throw 'Truyen duong dan Android SDK qua -AndroidSdk.'
}

$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../book_demo')).Path
$runProject = Join-Path ([IO.Path]::GetTempPath()) ('recipe-book-demo-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $runProject | Out-Null
foreach ($name in 'android', 'assets', 'lib', 'pubspec.yaml', 'pubspec.lock', 'analysis_options.yaml') {
    Copy-Item -LiteralPath (Join-Path $project $name) -Destination $runProject -Recurse
}
if ($FlowchartOrigin) {
    & (Join-Path $PSScriptRoot 'enable_presentation_catalog.ps1') -BuildProject $runProject
}
$runLib = Join-Path $runProject 'lib'
foreach ($name in 'offline_main.dart', 'flowchart_repository.dart', 'presentation_recipe_service.dart') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $runLib
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot '../mobile_demo/lib/bookmark_repository.dart') -Destination $runLib
Write-Output "Ban sao Android cua sach: $runProject"
$previousJavaHome = $env:JAVA_HOME
$previousAndroidHome = $env:ANDROID_HOME
Push-Location -LiteralPath $runProject
try {
    $env:JAVA_HOME = (Resolve-Path -LiteralPath $JavaHome).Path
    $env:ANDROID_HOME = (Resolve-Path -LiteralPath $AndroidSdk).Path
    & $flutterCommand precache --android
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    & $flutterCommand pub get
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $properties = @(
        "sdk.dir=$($env:ANDROID_HOME.Replace('\', '/'))"
        "flutter.sdk=$($flutterSdk.Replace('\', '/'))"
        'flutter.buildMode=debug'
        'flutter.versionName=1.0.0'
        'flutter.versionCode=1'
    )
    $properties | Set-Content -LiteralPath 'android/local.properties' -Encoding ASCII

    Push-Location -LiteralPath 'android'
    try {
        $gradleArgs = @(':app:assembleDebug', '-Ptarget=lib/offline_main.dart', '-Ptarget-platform=android-x64')
        if ($FlowchartOrigin) {
            $define = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("BOOK_DEMO_FLOWCHART_ORIGIN=$FlowchartOrigin"))
            $gradleArgs += "-Pdart-defines=$define"
        }
        & .\gradlew.bat @gradleArgs
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    } finally {
        Pop-Location
    }

    $apk = (Resolve-Path -LiteralPath 'build/app/outputs/flutter-apk/app-debug.apk').Path
    Write-Output "APK: $apk"
    if ($BuildOnly) { exit 0 }
    $adb = Join-Path $env:ANDROID_HOME 'platform-tools/adb.exe'
    & $adb -s $Device install -r $apk
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    & $adb -s $Device shell am start -n 'com.kodeco.recipe_finder/.MainActivity'
    exit $LASTEXITCODE
} finally {
    $env:JAVA_HOME = $previousJavaHome
    $env:ANDROID_HOME = $previousAndroidHome
    Pop-Location
}
