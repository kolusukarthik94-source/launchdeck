param(
    [ValidateSet("global", "project")]
    [string]$Scope = "global",
    [string]$Target = ""
)

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
$Skill = Join-Path $Root "skills\launchdeck\SKILL.md"
$ClaudeCommand = Join-Path $Root "commands\publish.md"
$OpencodeCommand = Join-Path $Root ".opencode\command\publish.md"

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
    $AgentsSkills = Join-Path $Target ".agents\skills"
    $ClaudeSkills = Join-Path $Target ".claude\skills"
    $ClaudeCommands = Join-Path $Target ".claude\commands"
    $OpencodeSkills = Join-Path $Target ".opencode\skills"
    $OpencodeCommands = Join-Path $Target ".opencode\command"
}

function Install-Skill([string]$SkillsRoot) {
    $Destination = Join-Path $SkillsRoot "launchdeck"
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    Copy-Item -LiteralPath $Skill -Destination (Join-Path $Destination "SKILL.md") -Force
}

Install-Skill $AgentsSkills
Install-Skill $ClaudeSkills
Install-Skill $OpencodeSkills

New-Item -ItemType Directory -Force -Path $ClaudeCommands | Out-Null
New-Item -ItemType Directory -Force -Path $OpencodeCommands | Out-Null
Copy-Item -LiteralPath $ClaudeCommand -Destination (Join-Path $ClaudeCommands "publish.md") -Force
Copy-Item -LiteralPath $OpencodeCommand -Destination (Join-Path $OpencodeCommands "publish.md") -Force

Write-Output "LaunchDeck installed."
Write-Output "  shared:   $AgentsSkills\launchdeck"
Write-Output "  claude:   $ClaudeSkills\launchdeck (+ /publish)"
Write-Output "  opencode: $OpencodeSkills\launchdeck (+ /publish)"
