<#
Open Fire - Windows launcher. The desktop icon made by install.ps1 runs this.

    1. Updates the game from the repository (git pull).
    2. Lets Godot re-read the project if anything changed.
    3. Asks for any start-up setting that was left as "ask me every time".
    4. Starts the game.

Options:
    -NoUpdate            skip the update check
    -DryRun              show the command that would start the game, then stop
    -ExtraArgs "<text>"  more game options for this run, e.g. "--net-lag=40"

Settings live in %LOCALAPPDATA%\OpenFire\launcher.json and are written by
install.ps1. Run the installer again to change them.

Keep this file plain ASCII: Windows PowerShell 5.1 misreads anything else.
#>
param(
    [switch]$NoUpdate,
    [switch]$DryRun,
    [string]$ExtraArgs = ''
)

$GameDir = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$DataDir = Join-Path $env:LOCALAPPDATA 'OpenFire'
$ConfigPath = Join-Path $DataDir 'launcher.json'
$LastPath = Join-Path $DataDir 'last.json'
$ImportedPath = Join-Path $DataDir 'imported.txt'
$Invariant = [Globalization.CultureInfo]::InvariantCulture


# ---------------------------------------------------------------- helpers

function Write-Warn([string]$text) {
    Write-Host "  $text" -ForegroundColor Yellow
}

function Stop-Launch([string]$text) {
    Write-Host ''
    Write-Host $text -ForegroundColor Red
    Read-Host 'Press Enter to close' | Out-Null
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

function Get-Prop($object, [string]$name, $default) {
    if ($null -ne $object -and $null -ne $object.PSObject.Properties[$name]) {
        $value = $object.$name
        if ($null -ne $value) { return $value }
    }
    return $default
}

# Keeps asking until the answer parses.
function Read-Value([string]$prompt, $default, [scriptblock]$parse, [string]$hint) {
    while ($true) {
        $text = Read-Line $prompt (Format-Value $default)
        $value = & $parse $text
        if ($null -ne $value) { return $value }
        Write-Warn $hint
    }
}

# Wraps one command-line argument in quotes when it needs them.
function Format-Arg([string]$text) {
    if ($text -eq '' -or $text -match '[\s"]') {
        $escaped = $text -replace '"', ''
        if ($escaped.EndsWith('\')) { $escaped = $escaped + '\' }
        return '"' + $escaped + '"'
    }
    return $text
}

# Runs git in the game folder. Returns the exit code and the text it printed.
function Invoke-Git([string[]]$gitArgs) {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $text = ''
    try {
        $all = @('-C', $GameDir) + $gitArgs
        $text = (& git @all 2>&1 | ForEach-Object { "$_" } | Out-String).Trim()
    } catch {
        $text = "$($_.Exception.Message)"
        $global:LASTEXITCODE = 1
    }
    $ErrorActionPreference = $previous
    return New-Object PSObject -Property @{ Code = $LASTEXITCODE; Text = $text }
}

function Get-Revision {
    if (-not $script:HasGit) { return 'no-git' }
    $r = Invoke-Git @('rev-parse', 'HEAD')
    if ($r.Code -eq 0 -and $r.Text) { return $r.Text }
    return 'unknown'
}

function Invoke-Import([string]$godot) {
    # The console build next to the program waits properly and prints errors.
    $runner = $godot
    foreach ($suffix in @('_console.exe', '.console.exe')) {
        $candidate = $godot -replace '\.exe$', $suffix
        if ($candidate -ne $godot -and (Test-Path -LiteralPath $candidate -PathType Leaf)) { $runner = $candidate }
    }
    $log = Join-Path $DataDir 'import.log'
    $dir = $GameDir.TrimEnd('\')
    Start-Process -FilePath $runner -ArgumentList "--headless --path `"$dir`" --import" `
        -Wait -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError "$log.err" | Out-Null
    return (Test-Path -LiteralPath $script:CachePath)
}


# ---------------------------------------------------------------- settings

try { $Host.UI.RawUI.WindowTitle = 'Open Fire' } catch { }
Write-Host 'Open Fire' -ForegroundColor White

if (-not $env:LOCALAPPDATA) { Stop-Launch 'LOCALAPPDATA is not set. This script is meant for Windows.' }
if (-not (Test-Path -LiteralPath (Join-Path $GameDir 'project.godot'))) {
    Stop-Launch "The game was not found in $GameDir. Run tools\windows\install.bat again."
}
if (-not (Test-Path -LiteralPath $ConfigPath)) {
    Stop-Launch 'Open Fire has not been set up on this account yet. Run tools\windows\install.bat first.'
}
$config = $null
try { $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json } catch { }
if ($null -eq $config) { Stop-Launch "The settings file is damaged: $ConfigPath. Run tools\windows\install.bat again." }

$godot = Get-Prop $config 'godot' ''
if ($godot -eq '' -or -not (Test-Path -LiteralPath $godot -PathType Leaf)) {
    Stop-Launch "Godot is no longer at $godot. Run tools\windows\install.bat again to point to it."
}

$last = $null
if (Test-Path -LiteralPath $LastPath) {
    try { $last = Get-Content -LiteralPath $LastPath -Raw | ConvertFrom-Json } catch { $last = $null }
}


# ---------------------------------------------------------------- update

$script:HasGit = (Test-Path -LiteralPath (Join-Path $GameDir '.git')) -and ($null -ne (Get-Command git -ErrorAction SilentlyContinue))
$script:CachePath = Join-Path (Join-Path $GameDir '.godot') 'global_script_class_cache.cfg'

if ($NoUpdate -or $DryRun) {
    Write-Host '  Update check skipped.'
} elseif (-not $script:HasGit) {
    Write-Warn 'Cannot check for updates: Git is missing, or this copy was not made with git clone.'
} else {
    Write-Host '  Checking for updates...'
    $env:GIT_TERMINAL_PROMPT = '0'
    $before = Get-Revision
    $pull = Invoke-Git @('-c', 'http.lowSpeedLimit=1000', '-c', 'http.lowSpeedTime=15', 'pull', '--ff-only', '--quiet')
    $after = Get-Revision
    if ($pull.Code -ne 0) {
        $reason = @($pull.Text -split "`n")[0].Trim()
        Write-Warn "Could not update ($reason)."
        Write-Warn 'Starting the version you already have.'
    } elseif ($before -ne $after) {
        $count = (Invoke-Git @('rev-list', '--count', "$before..$after")).Text
        $subject = (Invoke-Git @('log', '-1', '--format=%s')).Text
        Write-Host "  Updated ($count new change(s)). Latest: $subject" -ForegroundColor Green
    } else {
        Write-Host '  Already up to date.' -ForegroundColor Green
    }
}


# ---------------------------------------------------------------- import

$stamp = "$GameDir|$(Get-Revision)|$godot"
$imported = ''
if (Test-Path -LiteralPath $ImportedPath) {
    $imported = (Get-Content -LiteralPath $ImportedPath -Raw)
    if ($null -eq $imported) { $imported = '' }
    $imported = $imported.Trim()
}
if ($imported -ne $stamp -or -not (Test-Path -LiteralPath $script:CachePath)) {
    if ($DryRun) {
        Write-Host '  Would prepare the project first (godot --headless --import).'
    } else {
        Write-Host '  Preparing the game...'
        if (Invoke-Import $godot) {
            Set-Content -LiteralPath $ImportedPath -Value $stamp -Encoding UTF8
        } else {
            Stop-Launch "Godot could not prepare the project. Details are in $(Join-Path $DataDir 'import.log')."
        }
    }
}


# ---------------------------------------------------------------- questions

$asked = $false
function Start-Questions {
    if (-not $script:asked) {
        $script:asked = $true
        Write-Host ''
        Write-Host 'Press Enter to accept the answer shown in [brackets].'
    }
}

$mode = Get-Prop $config 'mode' 'quickplay'
if ($mode -eq 'ask') {
    Start-Questions
    $mode = Read-Choice 'How do you want to play?' @('quickplay', 'join', 'menu') `
        @('A match against bots', 'Join a server', 'Main menu') (Get-Prop $last 'mode' 'quickplay')
}

$players = Get-Prop $config 'players' 16
$skill = Get-Prop $config 'skill' 0.5
$address = Get-Prop $config 'address' 'ask'
if ($mode -eq 'quickplay') {
    if ("$players" -eq 'ask') {
        Start-Questions
        $players = Read-Value 'Players in the match, 1 to 32' (Get-Prop $last 'players' 16) `
            { param($t) ConvertTo-Players $t } 'Type a whole number from 1 to 32.'
    }
    if ("$skill" -eq 'ask') {
        Start-Questions
        $skill = Read-Value 'Bot skill, 0 easy to 1 hard' (Get-Prop $last 'skill' 0.5) `
            { param($t) ConvertTo-Skill $t } 'Type a number from 0 to 1, such as 0.5.'
    }
} elseif ($mode -eq 'join') {
    if ("$address" -eq 'ask') {
        Start-Questions
        $address = Read-Value 'Server address, host or host:port' (Get-Prop $last 'address' '127.0.0.1') `
            { param($t) ConvertTo-Address $t } 'Type an address such as 192.168.1.20 or play.example.org:27565.'
    }
}

$name = Get-Prop $config 'name' ''
if ($name -eq 'ask') {
    Start-Questions
    $lastName = Get-Prop $last 'name' ''
    $prompt = 'Player name (empty = the name saved in the game)'
    if ($lastName -ne '') { $prompt = 'Player name (- = the name saved in the game)' }
    $name = Read-Line $prompt $lastName
    if ($name -eq '-') { $name = '' }
    $name = ConvertTo-Name $name
}

$window = Get-Prop $config 'window' 'windowed'
if ($window -eq 'ask') {
    Start-Questions
    $window = Read-Choice 'Window:' @('windowed', 'fullscreen') @('Windowed', 'Fullscreen') (Get-Prop $last 'window' 'windowed')
}

if ($script:asked -and -not $DryRun) {
    $remember = [ordered]@{ mode = $mode; players = $players; skill = $skill; address = $address; name = $name; window = $window }
    foreach ($key in @($remember.Keys)) { if ("$($remember[$key])" -eq 'ask') { $remember.Remove($key) } }
    try { ($remember | ConvertTo-Json) | Set-Content -LiteralPath $LastPath -Encoding UTF8 } catch { }
}


# ---------------------------------------------------------------- start

$engineArgs = @('--path', (Format-Arg $GameDir.TrimEnd('\')))
if ($window -eq 'fullscreen') { $engineArgs += '--fullscreen' }

$gameArgs = @()
if ($mode -eq 'quickplay') {
    $gameArgs += '--quickplay'
    $gameArgs += "--bots=$([int]$players)"
    $gameArgs += '--skill=' + ([double]$skill).ToString('0.00', $Invariant)
} elseif ($mode -eq 'join') {
    $gameArgs += "--connect=$address"
}
if ($name -ne '') { $gameArgs += (Format-Arg "--name=$name") }
$extra = ((Get-Prop $config 'extra' '') + ' ' + $ExtraArgs).Trim()
if ($extra -ne '') { $gameArgs += $extra }

$argLine = $engineArgs -join ' '
if ($gameArgs.Count -gt 0) { $argLine = $argLine + ' -- ' + ($gameArgs -join ' ') }

if ($DryRun) {
    Write-Host ''
    Write-Host 'Would run:'
    Write-Host "  `"$godot`" $argLine"
    exit 0
}

Write-Host ''
Write-Host '  Starting...'
try {
    Start-Process -FilePath $godot -ArgumentList $argLine -WorkingDirectory $GameDir
} catch {
    Stop-Launch "Godot could not be started: $($_.Exception.Message)"
}
exit 0
