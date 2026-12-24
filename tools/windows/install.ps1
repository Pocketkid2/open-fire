<#
Open Fire - Windows installer.

Run it by double-clicking install.bat in this folder, or from PowerShell:

    powershell -ExecutionPolicy Bypass -File tools\windows\install.ps1

It asks where Godot is, asks how the game should start, and puts an
"Open Fire" icon on the desktop. The icon runs launch.ps1, which updates the
game from the repository and then starts it.

Each start-up setting can be fixed here or left as "ask me every time", in
which case the desktop icon asks before the game starts. Run the installer
again at any time to change the answers.

Options (all optional):
    -GodotPath <file>   use this Godot executable without asking
    -GameDir <folder>   where the game is, or where to download it to
    -NoShortcut         set everything up but do not create the desktop icon
    -NoPause            do not wait for Enter at the end

Keep this file plain ASCII: Windows PowerShell 5.1 misreads anything else.
#>
param(
    [string]$GodotPath = '',
    [string]$GameDir = '',
    [switch]$NoShortcut,
    [switch]$NoPause
)

$RepoUrl = 'https://github.com/Pocketkid2/open-fire.git'
# Set OPENFIRE_REPO to install from a fork or a mirror instead.
if ($env:OPENFIRE_REPO) { $RepoUrl = $env:OPENFIRE_REPO }
$MinVersion = New-Object Version 4, 8
$DataDir = Join-Path $env:LOCALAPPDATA 'OpenFire'
$ConfigPath = Join-Path $DataDir 'launcher.json'
$Invariant = [Globalization.CultureInfo]::InvariantCulture


# ---------------------------------------------------------------- helpers

function Write-Step([string]$text) {
    Write-Host ''
    Write-Host $text -ForegroundColor Cyan
}

function Write-Warn([string]$text) {
    Write-Host "  $text" -ForegroundColor Yellow
}

function Stop-Install([string]$text) {
    Write-Host ''
    Write-Host $text -ForegroundColor Red
    if (-not $NoPause) { Read-Host 'Press Enter to close' | Out-Null }
    exit 1
}

function Read-Line([string]$prompt, [string]$default) {
    $label = $prompt
    if ($default -ne '') { $label = "$prompt [$default]" }
    $text = Read-Host $label
    if ($null -eq $text) { $text = '' }
    $text = $text.Trim()
    if ($text -eq '') { return $default }
    return $text
}

function Read-YesNo([string]$prompt, [bool]$defaultYes) {
    $hint = 'y/N'
    if ($defaultYes) { $hint = 'Y/n' }
    while ($true) {
        $text = (Read-Host "$prompt ($hint)")
        if ($null -eq $text) { $text = '' }
        $text = $text.Trim().ToLower()
        if ($text -eq '') { return $defaultYes }
        if ($text -eq 'y' -or $text -eq 'yes') { return $true }
        if ($text -eq 'n' -or $text -eq 'no') { return $false }
    }
}

# Shows a numbered list and returns the key of the chosen entry.
function Read-Choice([string]$title, [string[]]$keys, [string[]]$labels, [string]$defaultKey) {
    Write-Host $title
    $defaultNumber = 1
    for ($i = 0; $i -lt $keys.Count; $i++) {
        Write-Host ("  {0}) {1}" -f ($i + 1), $labels[$i])
        if ($keys[$i] -eq $defaultKey) { $defaultNumber = $i + 1 }
    }
    while ($true) {
        $text = Read-Line 'Choice' "$defaultNumber"
        $n = 0
        if ([int]::TryParse($text, [ref]$n) -and $n -ge 1 -and $n -le $keys.Count) {
            return $keys[$n - 1]
        }
        Write-Warn "Type a number from 1 to $($keys.Count)."
    }
}

function ConvertTo-Players([string]$text) {
    $n = 0
    if ([int]::TryParse($text.Trim(), [ref]$n) -and $n -ge 1 -and $n -le 32) { return $n }
    return $null
}

function ConvertTo-Skill([string]$text) {
    $d = 0.0
    $ok = [double]::TryParse($text.Trim().Replace(',', '.'), [Globalization.NumberStyles]::Float, $Invariant, [ref]$d)
    if ($ok -and $d -ge 0 -and $d -le 1) { return $d }
    return $null
}

function ConvertTo-Address([string]$text) {
    $text = $text.Trim()
    if ($text -match '^[A-Za-z0-9\.\-_:]+$') { return $text }
    return $null
}

function ConvertTo-Name([string]$text) {
    $text = ($text -replace '["\r\n\t]', '').Trim()
    if ($text.Length -gt 20) { $text = $text.Substring(0, 20) }
    return $text
}

function Format-Value($value) {
    if ($value -is [double] -or $value -is [single] -or $value -is [decimal]) {
        return ([double]$value).ToString('0.##', $Invariant)
    }
    return "$value"
}

# Asks for one start-up setting. The answer is a value, or 'ask' when the
# player wants to be asked each time the game starts.
function Read-Setting([string]$prompt, $default, [scriptblock]$parse, [string]$hint) {
    $shown = Format-Value $default
    if ($shown -eq 'ask') { $shown = 'A' }
    while ($true) {
        $text = Read-Line $prompt $shown
        if ($text -match '^(a|ask)$') { return 'ask' }
        $value = & $parse $text
        if ($null -ne $value) { return $value }
        Write-Warn $hint
    }
}

function Get-Prop($object, [string]$name, $default) {
    if ($null -ne $object -and $null -ne $object.PSObject.Properties[$name]) {
        $value = $object.$name
        if ($null -ne $value) { return $value }
    }
    return $default
}

function Update-PathFromRegistry {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"
}

function Test-Command([string]$name) {
    return $null -ne (Get-Command $name -ErrorAction SilentlyContinue)
}

function Get-GodotVersion([string]$exe) {
    try {
        $info = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($exe)
        if ($info.FileMajorPart -ge 3) {
            return New-Object Version $info.FileMajorPart, $info.FileMinorPart
        }
    } catch { }
    $leaf = Split-Path -Leaf $exe
    if ($leaf -match 'v(\d+)\.(\d+)') {
        return New-Object Version ([int]$Matches[1]), ([int]$Matches[2])
    }
    try {
        $out = (& $exe --version 2>$null | Out-String)
        if ($out -match '(\d+)\.(\d+)') {
            return New-Object Version ([int]$Matches[1]), ([int]$Matches[2])
        }
    } catch { }
    return $null
}

# Follows a link (winget) or a shim (Scoop) to the real program, and swaps a
# "console" build for the normal one next to it so that no black window stays
# open behind the game.
function Resolve-GodotExe([string]$path) {
    try {
        $item = Get-Item -LiteralPath $path -Force -ErrorAction Stop
        $target = @($item.Target)[0]
        if ($target) {
            if (-not [IO.Path]::IsPathRooted($target)) {
                $target = Join-Path (Split-Path -Parent $path) $target
            }
            if (Test-Path -LiteralPath $target -PathType Leaf) { $path = $target }
        }
    } catch { }
    if ($path -match '\\scoop\\shims\\[^\\]+$') {
        $apps = Join-Path (Split-Path -Parent (Split-Path -Parent $path)) 'apps\godot\current\godot.exe'
        if (Test-Path -LiteralPath $apps -PathType Leaf) { $path = $apps }
    }
    $plain = $path -replace '[_\.]console\.exe$', '.exe'
    if ($plain -ne $path -and (Test-Path -LiteralPath $plain -PathType Leaf)) { $path = $plain }
    return $path
}

function Find-GodotInFolder([string]$folder) {
    $found = @(Get-ChildItem -LiteralPath $folder -Filter '*.exe' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^godot' -and $_.Name -notmatch 'console' } |
        Sort-Object Name -Descending)
    if ($found.Count -gt 0) { return $found[0].FullName }
    return $null
}

function Find-GodotCandidates {
    $paths = @()
    $local = $env:LOCALAPPDATA
    $profileDir = $env:USERPROFILE
    if ($local) {
        $packages = Join-Path $local 'Microsoft\WinGet\Packages'
        if (Test-Path -LiteralPath $packages) {
            Get-ChildItem -LiteralPath $packages -Directory -Filter 'GodotEngine.GodotEngine*' -ErrorAction SilentlyContinue |
                ForEach-Object { $hit = Find-GodotInFolder $_.FullName; if ($hit) { $paths += $hit } }
        }
        $paths += (Join-Path $local 'Microsoft\WinGet\Links\godot.exe')
    }
    if ($profileDir) {
        $paths += (Join-Path $profileDir 'scoop\apps\godot\current\godot.exe')
    }
    foreach ($name in @('godot', 'godot4')) {
        $cmd = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { $paths += $cmd.Path }
    }
    $folders = @()
    if ($env:ProgramFiles) { $folders += (Join-Path $env:ProgramFiles 'Godot') }
    if ($profileDir) {
        $folders += (Join-Path $profileDir 'Downloads')
        $folders += (Join-Path $profileDir 'Desktop')
        $folders += (Join-Path $profileDir 'Godot')
    }
    foreach ($folder in $folders) {
        if (-not (Test-Path -LiteralPath $folder)) { continue }
        $hit = Find-GodotInFolder $folder
        if ($hit) { $paths += $hit }
        # People often unzip into a folder named after the zip.
        Get-ChildItem -LiteralPath $folder -Directory -Filter 'Godot*' -ErrorAction SilentlyContinue |
            ForEach-Object { $inner = Find-GodotInFolder $_.FullName; if ($inner) { $paths += $inner } }
    }
    $result = @()
    foreach ($p in $paths) {
        if (-not $p -or -not (Test-Path -LiteralPath $p -PathType Leaf)) { continue }
        $real = Resolve-GodotExe $p
        if ($result -notcontains $real) { $result += $real }
    }
    return $result
}

function Show-FileDialog {
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        $dialog = New-Object System.Windows.Forms.OpenFileDialog
        $dialog.Title = 'Choose the Godot program'
        $dialog.Filter = 'Programs (*.exe)|*.exe|All files (*.*)|*.*'
        if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { return $dialog.FileName }
    } catch {
        Write-Warn 'The file picker is not available here. Paste the path instead.'
    }
    return $null
}

# Checks one answer to the Godot question. Returns the usable path or $null.
function Test-GodotAnswer([string]$answer) {
    $path = $answer.Trim().Trim('"').Trim("'")
    if ($path -eq '') { return $null }
    if (Test-Path -LiteralPath $path -PathType Container) {
        $inside = Find-GodotInFolder $path
        if (-not $inside) {
            # One level down: an unzipped download sits in a folder of its own.
            Get-ChildItem -LiteralPath $path -Directory -Filter 'Godot*' -ErrorAction SilentlyContinue |
                ForEach-Object { if (-not $inside) { $inside = Find-GodotInFolder $_.FullName } }
        }
        if (-not $inside) {
            Write-Warn "No Godot program was found in $path."
            return $null
        }
        $path = $inside
    }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        Write-Warn "There is no file at $path."
        return $null
    }
    $path = Resolve-GodotExe ((Resolve-Path -LiteralPath $path).Path)
    $version = Get-GodotVersion $path
    if ($null -eq $version) {
        Write-Warn "Could not tell which Godot version this is: $path"
        if (Read-YesNo '  Use it anyway?' $false) { return $path }
        return $null
    }
    if ($version -lt $MinVersion) {
        Write-Warn "That is Godot $version. Open Fire needs $MinVersion or newer."
        return $null
    }
    Write-Host "  Using Godot $version at $path" -ForegroundColor Green
    return $path
}

function Install-WithWinget([string]$id, [string]$what) {
    if (-not (Test-Command 'winget')) {
        Write-Warn "winget is not available, so $what cannot be installed from here."
        return $false
    }
    Write-Host "  Installing $what with winget..."
    & winget install --id $id -e --source winget --accept-package-agreements --accept-source-agreements
    Update-PathFromRegistry
    return $true
}

function Invoke-Import([string]$godot, [string]$gameDir) {
    # The console build next to the program waits properly and prints errors.
    $runner = $godot
    foreach ($suffix in @('_console.exe', '.console.exe')) {
        $candidate = $godot -replace '\.exe$', $suffix
        if ($candidate -ne $godot -and (Test-Path -LiteralPath $candidate -PathType Leaf)) { $runner = $candidate }
    }
    $log = Join-Path $DataDir 'import.log'
    $dir = $gameDir.TrimEnd('\')
    $proc = Start-Process -FilePath $runner -ArgumentList "--headless --path `"$dir`" --import" `
        -Wait -PassThru -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    return (Test-Path -LiteralPath (Join-Path (Join-Path $gameDir '.godot') 'global_script_class_cache.cfg'))
}


# ---------------------------------------------------------------- start

try { $Host.UI.RawUI.WindowTitle = 'Open Fire setup' } catch { }
Write-Host ''
Write-Host 'Open Fire setup' -ForegroundColor White
Write-Host 'This sets up a desktop icon that updates and starts the game.'
Write-Host 'Press Enter to accept the answer shown in [brackets].'

if (-not $env:LOCALAPPDATA) { Stop-Install 'LOCALAPPDATA is not set. This script is meant for Windows.' }
New-Item -ItemType Directory -Force -Path $DataDir | Out-Null

$old = $null
if (Test-Path -LiteralPath $ConfigPath) {
    try { $old = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json } catch { $old = $null }
    if ($old) { Write-Host 'Found your earlier answers; they are offered as the defaults.' }
}


# ---------------------------------------------------------------- git

Write-Step 'Step 1 of 4: Git'
if (-not (Test-Command 'git')) {
    Write-Warn 'Git was not found. The game is downloaded and kept up to date with Git.'
    if (Read-YesNo '  Install Git now with winget?' $true) {
        Install-WithWinget 'Git.Git' 'Git' | Out-Null
        if (-not (Test-Command 'git')) {
            $gitCmd = Join-Path $env:ProgramFiles 'Git\cmd'
            if (Test-Path -LiteralPath (Join-Path $gitCmd 'git.exe')) { $env:Path = "$env:Path;$gitCmd" }
        }
    }
    if (-not (Test-Command 'git')) {
        Stop-Install 'Git is still missing. Install it from https://git-scm.com/download/win and run this again.'
    }
}
Write-Host "  $((& git --version | Out-String).Trim())" -ForegroundColor Green


# ---------------------------------------------------------------- game files

Write-Step 'Step 2 of 4: Game files'
$here = $PSScriptRoot
$bundled = ''
if ($here) {
    $candidate = Split-Path -Parent (Split-Path -Parent $here)
    if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate 'project.godot')) -and (Test-Path -LiteralPath (Join-Path $candidate '.git'))) {
        $bundled = $candidate
    }
}

if ($GameDir -eq '') {
    if ($bundled -ne '') {
        $GameDir = $bundled
        Write-Host "  Using the copy this installer is in: $GameDir"
    } else {
        $default = Get-Prop $old 'game_dir' (Join-Path $DataDir 'game')
        $GameDir = (Read-Line 'Folder to keep the game in' $default).Trim('"')
    }
}

$hasProject = Test-Path -LiteralPath (Join-Path $GameDir 'project.godot')
$hasGit = Test-Path -LiteralPath (Join-Path $GameDir '.git')
if ($hasProject -and $hasGit) {
    Write-Host '  The game is already there.' -ForegroundColor Green
} elseif ($hasProject) {
    Write-Warn 'That folder has the game but was not made with "git clone" (a zip download?).'
    Write-Warn 'It will run, but it cannot update itself. Choose another folder to get a copy that can.'
} else {
    if ((Test-Path -LiteralPath $GameDir) -and @(Get-ChildItem -LiteralPath $GameDir -Force).Count -gt 0) {
        Stop-Install "$GameDir is not empty and does not contain Open Fire. Choose an empty folder."
    }
    Write-Host "  Downloading the game into $GameDir ..."
    & git clone $RepoUrl $GameDir
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath (Join-Path $GameDir 'project.godot'))) {
        Stop-Install 'The download failed. Check your internet connection and run this again.'
    }
    Write-Host '  Downloaded.' -ForegroundColor Green
}
$GameDir = (Resolve-Path -LiteralPath $GameDir).Path
$launchScript = Join-Path (Join-Path (Join-Path $GameDir 'tools') 'windows') 'launch.ps1'
if (-not (Test-Path -LiteralPath $launchScript)) {
    Stop-Install "This copy of the game has no tools\windows\launch.ps1. Update it (git pull) and run this again."
}


# ---------------------------------------------------------------- godot

Write-Step 'Step 3 of 4: Godot'
Write-Host "  Open Fire runs on the Godot engine, version $MinVersion or newer (the standard build)."
$godot = $null
if ($GodotPath -ne '') {
    $godot = Test-GodotAnswer $GodotPath
    if (-not $godot) { Stop-Install "The path given with -GodotPath cannot be used: $GodotPath" }
}
while (-not $godot) {
    $candidates = @(Find-GodotCandidates)
    $saved = Get-Prop $old 'godot' ''
    if ($saved -ne '' -and (Test-Path -LiteralPath $saved -PathType Leaf) -and ($candidates -notcontains $saved)) {
        $candidates = @($saved) + $candidates
    }
    Write-Host ''
    if ($candidates.Count -gt 0) {
        Write-Host '  Godot was found here:'
        for ($i = 0; $i -lt $candidates.Count; $i++) {
            $v = Get-GodotVersion $candidates[$i]
            $note = 'version unknown'
            if ($v) { $note = "version $v" }
            Write-Host ("    {0}) {1}   ({2})" -f ($i + 1), $candidates[$i], $note)
        }
        Write-Host '  Type a number, or paste the full path to the Godot .exe or its folder.'
    } else {
        Write-Host '  Godot was not found in the usual places.'
        Write-Host '  Paste the full path to the Godot .exe or its folder.'
    }
    Write-Host '  Type B to browse for it, or I to install it now with winget.'
    $default = ''
    if ($candidates.Count -gt 0) { $default = '1' }
    $answer = Read-Line 'Godot' $default
    $n = 0
    if ($answer -match '^(b|browse)$') {
        $picked = Show-FileDialog
        if ($picked) { $godot = Test-GodotAnswer $picked }
    } elseif ($answer -match '^(i|install)$') {
        Install-WithWinget 'GodotEngine.GodotEngine' 'Godot' | Out-Null
    } elseif ([int]::TryParse($answer, [ref]$n)) {
        if ($n -ge 1 -and $n -le $candidates.Count) {
            $godot = Test-GodotAnswer $candidates[$n - 1]
        } else {
            Write-Warn 'That number is not in the list.'
        }
    } elseif ($answer -ne '') {
        $godot = Test-GodotAnswer $answer
    }
}


# ---------------------------------------------------------------- start-up settings

Write-Step 'Step 4 of 4: How the game should start'
Write-Host '  For each setting, give a value to use every time, or type A to be asked'
Write-Host '  every time you double-click the icon.'
Write-Host ''

$mode = Read-Choice 'When you double-click the icon:' `
    @('quickplay', 'join', 'menu', 'ask') `
    @('Start a match against bots straight away', 'Join a server', 'Open the main menu', 'Ask me every time') `
    (Get-Prop $old 'mode' 'quickplay')

$players = Get-Prop $old 'players' 16
$skill = Get-Prop $old 'skill' 0.5
$address = Get-Prop $old 'address' 'ask'
if ($mode -eq 'quickplay' -or $mode -eq 'ask') {
    Write-Host ''
    $players = Read-Setting 'Players in a bot match, 1 to 32 (A = ask every time)' $players `
        { param($t) ConvertTo-Players $t } 'Type a whole number from 1 to 32, or A.'
    $skill = Read-Setting 'Bot skill, 0 easy to 1 hard (A = ask every time)' $skill `
        { param($t) ConvertTo-Skill $t } 'Type a number from 0 to 1, such as 0.5, or A.'
}
if ($mode -eq 'join' -or $mode -eq 'ask') {
    Write-Host ''
    $address = Read-Setting 'Server address, host or host:port (A = ask every time)' $address `
        { param($t) ConvertTo-Address $t } 'Type an address such as 192.168.1.20 or play.example.org:27565, or A.'
}

Write-Host ''
Write-Host '  Player name: leave it empty (or type -) to use the name saved in the game.'
$name = Read-Setting 'Player name (A = ask every time)' (Get-Prop $old 'name' '') `
    { param($t) if ($t -eq '-') { '' } else { ConvertTo-Name $t } } 'Type a name of up to 20 characters, or A.'

Write-Host ''
$window = Read-Choice 'Window:' @('windowed', 'fullscreen', 'ask') `
    @('Windowed', 'Fullscreen (F11 switches in the game too)', 'Ask me every time') `
    (Get-Prop $old 'window' 'windowed')

Write-Host ''
Write-Host '  Extra game options are for advanced use, for example --net-lag=40.'
$extra = Read-Line 'Extra game options (empty for none, - to clear)' (Get-Prop $old 'extra' '')
if ($extra -eq '-') { $extra = '' }
$extra = ($extra -replace '"', '').Trim()

$config = [ordered]@{
    version  = 1
    godot    = $godot
    game_dir = $GameDir
    mode     = $mode
    players  = $players
    skill    = $skill
    address  = $address
    name     = $name
    window   = $window
    extra    = $extra
}
($config | ConvertTo-Json) | Set-Content -LiteralPath $ConfigPath -Encoding UTF8
Write-Host ''
Write-Host "  Saved to $ConfigPath" -ForegroundColor Green


# ---------------------------------------------------------------- finish

Write-Step 'Preparing the game (this takes a few seconds the first time)'
if (Invoke-Import $godot $GameDir) {
    Write-Host '  Ready.' -ForegroundColor Green
    # Tell the launcher this version is prepared, so the first start is quick.
    $revision = 'no-git'
    if (Test-Path -LiteralPath (Join-Path $GameDir '.git')) {
        $revision = (& git -C $GameDir rev-parse HEAD 2>$null | Out-String).Trim()
        if ($LASTEXITCODE -ne 0 -or $revision -eq '') { $revision = 'unknown' }
    }
    Set-Content -LiteralPath (Join-Path $DataDir 'imported.txt') -Value "$GameDir|$revision|$godot" -Encoding UTF8
} else {
    Write-Warn "Godot could not prepare the project. Details are in $(Join-Path $DataDir 'import.log')."
    Write-Warn 'The icon is still created; it will try again when you start the game.'
}

$shortcut = ''
if (-not $NoShortcut) {
    try {
        $desktop = [Environment]::GetFolderPath('Desktop')
        $shortcut = Join-Path $desktop 'Open Fire.lnk'
        $shell = New-Object -ComObject WScript.Shell
        $link = $shell.CreateShortcut($shortcut)
        $link.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $link.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + $launchScript + '"'
        $link.WorkingDirectory = $GameDir
        $icon = Join-Path $GameDir 'assets\logo\icon.ico'
        if (-not (Test-Path -LiteralPath $icon)) { $icon = $godot }
        $link.IconLocation = "$icon,0"
        $link.Description = 'Open Fire: update and play'
        $link.Save()
        Write-Host ''
        Write-Host "  Desktop icon created: $shortcut" -ForegroundColor Green
    } catch {
        $shortcut = ''
        Write-Warn "The desktop icon could not be created: $($_.Exception.Message)"
        Write-Warn 'You can start the game with:'
        Write-Warn "  powershell -ExecutionPolicy Bypass -File `"$launchScript`""
    }
}

Write-Host ''
if ($shortcut -ne '') {
    Write-Host 'Done. Double-click "Open Fire" on the desktop to play.' -ForegroundColor White
} else {
    Write-Host 'Done.' -ForegroundColor White
}
Write-Host 'Run this installer again whenever you want to change these answers.'
if (-not $NoPause) {
    Write-Host ''
    if (Read-YesNo 'Start the game now?' $true) {
        Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') `
            -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File "' + $launchScript + '"') -WorkingDirectory $GameDir
    }
}
exit 0
