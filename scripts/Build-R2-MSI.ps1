$ErrorActionPreference = 'Stop'
$root = Join-Path $env:GITHUB_WORKSPACE $env:CRAFT_TARGET
$build = Join-Path $root 'build\nextcloud-client\work\build'
$stage = Join-Path $env:GITHUB_WORKSPACE 'msi-stage'
$payload = Join-Path $stage 'payload'
$harvest = Join-Path $stage 'harvest'
$work = Join-Path $stage 'wix'
$out = Join-Path $env:GITHUB_WORKSPACE 'msi-candidate'
New-Item -ItemType Directory -Path $payload,$harvest,$work,$out -Force | Out-Null
$exe = Get-ChildItem "$env:GITHUB_WORKSPACE\packages" -Filter '*.exe' -File | Select-Object -First 1
$seven = Join-Path $env:ProgramFiles '7-Zip\7z.exe'
if (!(Test-Path $seven)) { throw '7-Zip missing' }
& $seven x $exe.FullName "-o$stage\nsis" -y
if ($LASTEXITCODE -ne 0) { throw 'NSIS extraction failed' }
$archive = @(Get-ChildItem "$stage\nsis" -Filter '*.7z' -Recurse -File)
if ($archive.Count -ne 1) { throw 'Expected one nested payload' }
& $seven x $archive[0].FullName "-o$payload" -y
if ($LASTEXITCODE -ne 0) { throw 'Payload extraction failed' }
# Native MSI expects the main executable and shell DLLs at INSTALLDIR.
Copy-Item "$payload\bin\*" $harvest -Recurse -Force
foreach ($dir in @('i18n','share','translations','plugins')) {
    if (Test-Path "$payload\$dir") { Copy-Item "$payload\$dir" $harvest -Recurse -Force }
}
foreach ($name in @('nextcloud.exe','NCOverlays.dll','NCContextMenu.dll','CfApiShellExtensions.dll','i18n\client_ru.qm')) {
    if (!(Test-Path "$harvest\$name")) { throw "Missing payload: $name" }
}
# Generated WiX files are installed by the upstream BUILD_WIN_MSI option.
foreach ($name in @('make-msi.bat','OEM.wxi','collect-transform.xsl','Nextcloud.wxs','Platform.wxi','RegistryCleanup.vbs','RegistryCleanupCustomAction.wxs','EnsureACL.js','banner.bmp','dialog.bmp','NCMsiHelper.wxs','NCMsiHelper64.dll','WinShellExt.wxs')) {
    $file = Join-Path "$root\msi" $name
    if (!(Test-Path $file)) { throw "Missing upstream MSI input: $file" }
    Copy-Item $file $work
}
$icon = Get-ChildItem "$build\src\gui" -Filter 'Nextcloud.ico' -Recurse -File | Select-Object -First 1
if (!$icon) { throw 'Generated product icon missing' }
Copy-Item $icon.FullName "$harvest\Nextcloud.ico"
# Use VS developer environment for uuidgen and upstream WiX script.
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -property installationPath
if (!$vs) { throw 'Visual Studio not found' }
$dev = Join-Path $vs 'Common7\Tools\VsDevCmd.bat'
Push-Location $work
try {
    & cmd.exe /d /c "`"$dev`" -arch=x64 && call make-msi.bat `"$harvest`""
    if ($LASTEXITCODE -ne 0) { throw 'Native MSI build failed' }
} finally { Pop-Location }
$msi = @(Get-ChildItem $work -Filter '*.msi' -File | Where-Object Name -NotMatch '^en-us_')
if ($msi.Count -ne 1) { throw 'Expected one final MSI' }
Copy-Item $msi[0].FullName "$out\Nextcloud-35.0.6-x64-okflex-R2-CANDIDATE.msi"
Copy-Item "$env:GITHUB_WORKSPACE\packages\*" $out -Exclude '*.exe','SHA256SUMS.txt'
'UNSIGNED TEST CANDIDATE. NOT APPROVED FOR DISTRIBUTION.' | Set-Content "$out\CANDIDATE.txt"
Get-ChildItem $out -File | Get-FileHash -Algorithm SHA256 | ForEach-Object { "$($_.Hash)  $([IO.Path]::GetFileName($_.Path))" } | Set-Content "$out\SHA256SUMS.txt"
