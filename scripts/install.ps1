param(
    [ValidateSet("global", "project")]
    [string]$Scope = "global",
    [string]$Target = "",
    [switch]$Force
)

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
$Skill = Join-Path $Root "skills\launchdeck\SKILL.md"
$ClaudeCommand = Join-Path $Root "commands\publish.md"
$OpencodeCommand = Join-Path $Root ".opencode\command\publish.md"

$Comparison = [System.StringComparison]::Ordinal
if ([System.Environment]::OSVersion.Platform -eq "Win32NT") {
    $Comparison = [System.StringComparison]::OrdinalIgnoreCase
}

foreach ($File in @($Skill, $ClaudeCommand, $OpencodeCommand)) {
    if (-not (Test-Path -LiteralPath $File)) {
        throw "Missing package file: $File"
    }
}

if ($Scope -eq "global") {
    $AgentsSkills = Join-Path $HOME ".agents\skills"
    $ClaudeSkills = Join-Path $HOME ".claude\skills"
    $ClaudeCommands = Join-Path $HOME ".claude\commands"
    $OpencodeSkills = Join-Path $HOME ".config\opencode\skills"
    $OpencodeCommands = Join-Path $HOME ".config\opencode\command"
} else {
    if (-not $Target) {
        $Target = (Get-Location).Path
    }
    if (-not (Test-Path -LiteralPath $Target -PathType Container)) {
        throw "Target directory does not exist: $Target"
    }
    $Target = (Resolve-Path -LiteralPath $Target).Path
    if ([string]::Equals($Target, $Root, $Comparison)) {
        Write-Warning "Installing into the LaunchDeck repository itself. Pass -Target <your-project> to install into a project."
    }
    $AgentsSkills = Join-Path $Target ".agents\skills"
    $ClaudeSkills = Join-Path $Target ".claude\skills"
    $ClaudeCommands = Join-Path $Target ".claude\commands"
    $OpencodeSkills = Join-Path $Target ".opencode\skills"
    $OpencodeCommands = Join-Path $Target ".opencode\command"
}

$script:CreatedFiles = @()

function Remove-CreatedFiles {
    foreach ($File in @($script:CreatedFiles)) {
        if (Test-Path -LiteralPath $File) {
            Remove-Item -LiteralPath $File -Force -ErrorAction SilentlyContinue
        }
    }
}

function Assert-InstallDestination {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        throw "Refusing install: destination exists and is not a directory: $Path"
    }
}
function Test-SameFile {
    param([string]$First, [string]$Second)
    if (-not (Test-Path -LiteralPath $First) -or -not (Test-Path -LiteralPath $Second)) {
        return $false
    }
    $FirstPath = (Resolve-Path -LiteralPath $First).Path
    $SecondPath = (Resolve-Path -LiteralPath $Second).Path
    return [string]::Equals($FirstPath, $SecondPath, $Comparison)
}

function Test-SameContent {
    param([string]$First, [string]$Second)
    if (-not (Test-Path -LiteralPath $First -PathType Leaf) -or -not (Test-Path -LiteralPath $Second -PathType Leaf)) {
        return $false
    }
    $FirstHash = (Get-FileHash -LiteralPath $First -Algorithm SHA256).Hash
    $SecondHash = (Get-FileHash -LiteralPath $Second -Algorithm SHA256).Hash
    return $FirstHash -eq $SecondHash
}

$CommandPairs = @(
    [pscustomobject]@{ Source = $ClaudeCommand; Destination = (Join-Path $ClaudeCommands "publish.md") },
    [pscustomobject]@{ Source = $OpencodeCommand; Destination = (Join-Path $OpencodeCommands "publish.md") }
)

$Conflicts = @()
foreach ($Pair in $CommandPairs) {
    if (Test-SameFile -First $Pair.Source -Second $Pair.Destination) {
        continue
    }
    if ((Test-Path -LiteralPath $Pair.Destination) -and -not (Test-SameContent -First $Pair.Source -Second $Pair.Destination)) {
        $Conflicts += $Pair.Destination
    }
}

if ($Conflicts.Count -gt 0 -and -not $Force) {
    $List = ($Conflicts | ForEach-Object { "  $_" }) -join [Environment]::NewLine
    throw "Refusing to overwrite existing command files:$([Environment]::NewLine)$List$([Environment]::NewLine)Re-run with -Force to replace them, or choose another target."
}

$InstallRoots = @()
if ($Scope -eq "global") {
    $InstallRoots += @("$HOME/.agents", "$HOME/.claude", "$HOME/.config/opencode")
} else {
    $InstallRoots += @("$Target/.agents", "$Target/.claude", "$Target/.opencode")
}
foreach ($InstallRoot in $InstallRoots) {
    Assert-InstallDestination -Path $InstallRoot
}
function Install-Skill([string]$SkillsRoot) {
    $Destination = Join-Path $SkillsRoot "launchdeck\SKILL.md"
    if (Test-SameFile -First $Skill -Second $Destination) {
        Write-Output "  up to date: $Destination"
        return
    }
    $Directory = Join-Path $SkillsRoot "launchdeck"
    New-Item -ItemType Directory -Force -Path $Directory | Out-Null
    Copy-Item -LiteralPath $Skill -Destination $Destination -Force
}

function Install-Command([string]$CommandSource, [string]$CommandDestination) {
    if (Test-SameFile -First $CommandSource -Second $CommandDestination) {
        Write-Output "  up to date: $CommandDestination"
        return
    }
    if (Test-SameContent -First $CommandSource -Second $CommandDestination) {
        Write-Output "  up to date: $CommandDestination"
        return
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $CommandDestination) | Out-Null
    Copy-Item -LiteralPath $CommandSource -Destination $CommandDestination -Force
}

try {
    Install-Command -CommandSource $ClaudeCommand -CommandDestination (Join-Path $ClaudeCommands "publish.md")
    Install-Command -CommandSource $OpencodeCommand -CommandDestination (Join-Path $OpencodeCommands "publish.md")

    Install-Skill $AgentsSkills
    Install-Skill $ClaudeSkills
    Install-Skill $OpencodeSkills
} catch {
    Remove-CreatedFiles
    throw
}

if ($Scope -eq "project") {
    Write-Output "LaunchDeck installed into $Target."
} else {
    Write-Output "LaunchDeck installed."
}
Write-Output "  shared:   $AgentsSkills\launchdeck"
Write-Output "  claude:   $ClaudeSkills\launchdeck (+ /publish)"
Write-Output "  opencode: $OpencodeSkills\launchdeck (+ /publish)"
