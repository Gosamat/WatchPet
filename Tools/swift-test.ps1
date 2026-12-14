# Runs the logic-only SwiftPM tests on Windows (Swift toolchain + VS Build Tools installed).
# Uses the native build system because the default one fails on SwiftShims here.
$sw = Join-Path $env:LOCALAPPDATA 'Programs\Swift'
$ver = (Get-ChildItem (Join-Path $sw 'Platforms') | Select-Object -First 1).Name
$sdk = "$sw\Platforms\$ver\Windows.platform\Developer\SDKs\Windows.sdk"
$vcvars = Get-ChildItem 'C:\Program Files*\Microsoft Visual Studio' -Recurse -Filter vcvars64.bat -ErrorAction SilentlyContinue | Select-Object -First 1
$tc = (Get-ChildItem "$sw\Toolchains" | Select-Object -First 1).Name
$root = Split-Path $PSScriptRoot -Parent
& $env:ComSpec /c "call `"$($vcvars.FullName)`" >nul 2>&1 && set `"PATH=$sw\Toolchains\$tc\usr\bin;$sw\Runtimes\$ver\usr\bin;%PATH%`" && set `"SDKROOT=$sdk`" && cd /d `"$root`" && swift test --build-system native $args 2>&1"
