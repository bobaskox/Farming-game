param([Parameter(Mandatory)][string]$Installer)

$ErrorActionPreference = 'Stop'
$Installer = (Resolve-Path $Installer).Path
$scratch = Join-Path $env:RUNNER_TEMP "greenhill-install-$PID"
$installDir = Join-Path $scratch 'Greenhill Farm'
$saveDir = Join-Path $env:APPDATA 'Godot\app_userdata\Farming Game'
$saveMarker = Join-Path $saveDir "installer-test-$PID.save"
$game = Join-Path $installDir 'GreenhillFarm.exe'
$uninstaller = Join-Path $installDir 'unins000.exe'
$shortcut = Join-Path ([Environment]::GetFolderPath('Programs')) 'Greenhill Farm.lnk'

function Invoke-CheckedProcess([string]$File, [string]$Arguments) {
    $process = Start-Process -FilePath $File -ArgumentList $Arguments -Wait -PassThru
    if ($process.ExitCode -ne 0) {
        throw "$File exited with code $($process.ExitCode)."
    }
}

# Guard against modifying an existing desktop installation when running locally.
if (-not $env:GITHUB_ACTIONS -or (Test-Path $shortcut)) {
    throw 'The installer test requires a clean GitHub Actions runner.'
}

try {
    New-Item -ItemType Directory -Force $scratch, $saveDir | Out-Null
    $InstallOptions = "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DIR=`"$installDir`" /TASKS= /LOG=`"$scratch\install.log`""
    Invoke-CheckedProcess $Installer $InstallOptions
    foreach ($path in @($game, (Join-Path $installDir 'GreenhillFarm.pck'), $uninstaller, $shortcut)) {
        if (-not (Test-Path $path -PathType Leaf)) { throw "Missing installed file $path." }
    }

    $gameLog = Join-Path $scratch 'game.log'
    Invoke-CheckedProcess $game "--headless --quit-after 60 --log-file `"$gameLog`""
    $log = Get-Content $gameLog -Raw
    if ($log -notmatch 'FARM_READY' -or $log -notmatch 'KENNEY_VISUALS' -or $log -match 'SCRIPT ERROR|Parse Error|Failed to load script') {
        throw "Installed farm did not load cleanly.`n$log"
    }

    Set-Content -Encoding ascii $saveMarker 'preserve player data'
    $before = (Get-FileHash $saveMarker).Hash
    # Installing a second time must retain data and use the same uninstall entry.
    Invoke-CheckedProcess $Installer $InstallOptions
    if ((Get-FileHash $saveMarker).Hash -ne $before) { throw 'Reinstallation altered saved data.' }
    Invoke-CheckedProcess $uninstaller '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
    if ((Test-Path $game) -or (Test-Path $shortcut)) { throw 'Uninstall left the game or Start Menu shortcut installed.' }
    if ((Get-FileHash $saveMarker).Hash -ne $before) { throw 'Uninstall altered saved data.' }
    Write-Output 'WINDOWS_INSTALLER PASS'
}
finally {
    if (Test-Path $saveMarker) { Remove-Item -LiteralPath $saveMarker }
    if (Test-Path "$scratch\install.log") { Get-Content "$scratch\install.log" -Tail 18 }
}
