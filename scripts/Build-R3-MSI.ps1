# SPDX-License-Identifier: GPL-2.0-or-later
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
$icon = Get-ChildItem "$build\src\gui" -Filter 'OKFlexSync.ico' -Recurse -File | Select-Object -First 1
if (!$icon) { throw 'Generated product icon missing' }
Copy-Item $icon.FullName "$harvest\OKFlexSync.ico"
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
Copy-Item $msi[0].FullName "$out\OKFlex-Sync-35.0.6-x64-R3-CANDIDATE.msi"
$msiPath = Join-Path $out 'OKFlex-Sync-35.0.6-x64-R3-CANDIDATE.msi'
$version = (Get-Item "$harvest\nextcloud.exe").VersionInfo
if ($version.ProductName -ne 'OKFlex Sync' -or $version.CompanyName -ne 'Okflex') {
    throw "Unexpected executable identity: $($version.ProductName) / $($version.CompanyName)"
}
$installer = New-Object -ComObject WindowsInstaller.Installer
$db = $installer.OpenDatabase($msiPath, 0)
function MsiQuery([string]$sql) {
    $view = $db.OpenView($sql)
    $view.Execute()
    try {
        while ($record = $view.Fetch()) {
            $fields = for ($i=1; $i -le $record.FieldCount; $i++) { $record.StringData($i) }
            $fields -join '|'
        }
    } finally { $view.Close() }
}
$properties = @{}
foreach ($line in (MsiQuery 'SELECT `Property`, `Value` FROM `Property`')) {
    $key,$value = $line -split '\|',2
    $properties[$key] = $value
}
$properties.GetEnumerator() | Sort-Object Name |
    ForEach-Object { "$($_.Name)=$($_.Value)" } |
    Set-Content "$out\msi-properties-precheck.txt"

MsiQuery 'SELECT `UpgradeCode`, `VersionMin`, `VersionMax`, `Attributes`, `ActionProperty` FROM `Upgrade`' |
    Set-Content "$out\msi-upgrade-precheck.txt"

MsiQuery 'SELECT `Condition`, `Description` FROM `LaunchCondition`' |
    Set-Content "$out\msi-conditions-precheck.txt"

Write-Host '=== ACTUAL MSI PROPERTIES ==='
Get-Content "$out\msi-properties-precheck.txt"

Write-Host '=== GENERATED OEM CONFIGURATION ==='
Get-Content "$work\OEM.wxi"


foreach ($pair in @(@('ProductName','OKFlex Sync'),@('Manufacturer','Okflex'),@('UpgradeCode','{CE96678F-599A-567C-8686-854F9E31D903}'),@('SKIPAUTOUPDATE','1'))) {
    if ($properties[$pair[0]] -ne $pair[1]) { throw "MSI identity mismatch: $($pair[0])" }
}
$upgradeRows = @(MsiQuery 'SELECT `UpgradeCode`, `VersionMin`, `VersionMax`, `Attributes`, `ActionProperty` FROM `Upgrade`')
foreach ($prop in @('LEGACYPRODUCTFOUND','LEGACYNEWERFOUND','OKFLEXNEWERFOUND','WIX_UPGRADE_DETECTED')) {
    if (!($upgradeRows | Where-Object { $_ -like "*|$prop" })) { throw "Missing Upgrade table action property: $prop" }
}
$conditions = @(MsiQuery 'SELECT `Condition`, `Description` FROM `LaunchCondition`')
if (!($conditions | Where-Object { $_ -match 'ALLOWDOWNGRADE' })) { throw 'Missing downgrade launch condition' }
$properties.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.Value)" } | Set-Content "$out\msi-properties.txt"
$upgradeRows | Set-Content "$out\msi-upgrade-table.txt"
$conditions | Set-Content "$out\msi-launch-conditions.txt"
# Inventory exact packaged dependencies for subsequent license audit (inventory is not proof of compliance).
Get-ChildItem $harvest -File -Recurse | ForEach-Object {
    $rel = $_.FullName.Substring($harvest.Length + 1)
    "$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash)  $rel"
} | Set-Content "$out\payload-inventory.txt"
[void][Runtime.InteropServices.Marshal]::ReleaseComObject($db)
[void][Runtime.InteropServices.Marshal]::ReleaseComObject($installer)
Write-Host 'MSI_READONLY_AUDIT=PASS'

Copy-Item "$env:GITHUB_WORKSPACE\packages\*" $out -Exclude '*.exe','SHA256SUMS.txt'
'UNSIGNED TEST CANDIDATE. NOT APPROVED FOR DISTRIBUTION.' | Set-Content "$out\CANDIDATE.txt"
Get-ChildItem $out -File | Get-FileHash -Algorithm SHA256 | ForEach-Object { "$($_.Hash)  $([IO.Path]::GetFileName($_.Path))" } | Set-Content "$out\SHA256SUMS.txt"
