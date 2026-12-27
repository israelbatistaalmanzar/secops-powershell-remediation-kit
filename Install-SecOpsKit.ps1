<#
.SYNOPSIS
    Installs the ps-secops-architect AI engineering skill into local coding agent directories.

.DESCRIPTION
    Copies the audited ps-secops-architect SKILL.md specification into supported AI coding
    agent skill discovery paths (Antigravity, Claude Code, or a custom destination directory)
    with full -WhatIf / -Confirm simulation support.

.PARAMETER TargetAgent
    Target AI agent environment: 'Antigravity', 'ClaudeCode', 'All', or 'Custom'. Defaults to 'Antigravity'.

.PARAMETER DestinationPath
    Explicit folder path used when TargetAgent is set to 'Custom'.

.EXAMPLE
    .\Install-SecOpsKit.ps1 -WhatIf
    Simulates installing the ps-secops-architect skill into the Antigravity global skills folder.

.EXAMPLE
    .\Install-SecOpsKit.ps1 -TargetAgent All
    Installs the skill for both Antigravity and Claude Code.

.NOTES
    Author: Israel Batista Almanzar (@israelbatistaalmanzar)
    Runtime: Windows PowerShell 5.1 and PowerShell 7.4+
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Low')]
param (
    [Parameter()]
    [ValidateSet('Antigravity', 'ClaudeCode', 'All', 'Custom')]
    [string]$TargetAgent = 'Antigravity',

    [Parameter()]
    [string]$DestinationPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$SourceSkillFile = Join-Path -Path $PSScriptRoot -ChildPath 'skills/ps-secops-architect/SKILL.md'
if (-not (Test-Path -LiteralPath $SourceSkillFile)) {
    throw "Source skill file not found at '$SourceSkillFile'."
}

$HomeDir = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
$Targets = New-Object System.Collections.Generic.List[string]

switch ($TargetAgent) {
    'Antigravity' {
        $Targets.Add((Join-Path -Path $HomeDir -ChildPath '.gemini/config/skills/ps-secops-architect'))
    }
    'ClaudeCode' {
        $Targets.Add((Join-Path -Path $HomeDir -ChildPath '.claude/skills/ps-secops-architect'))
    }
    'All' {
        $Targets.Add((Join-Path -Path $HomeDir -ChildPath '.gemini/config/skills/ps-secops-architect'))
        $Targets.Add((Join-Path -Path $HomeDir -ChildPath '.claude/skills/ps-secops-architect'))
    }
    'Custom' {
        if ([string]::IsNullOrWhiteSpace($DestinationPath)) {
            throw "DestinationPath is required when TargetAgent is 'Custom'."
        }
        $Targets.Add($DestinationPath)
    }
}

foreach ($TargetDir in $Targets) {
    $TargetFile = Join-Path -Path $TargetDir -ChildPath 'SKILL.md'
    $ActionStatus = 'SkippedWhatIf'

    if ($PSCmdlet.ShouldProcess($TargetFile, 'Install ps-secops-architect SKILL.md')) {
        if (-not (Test-Path -LiteralPath $TargetDir)) {
            New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
        }
        Copy-Item -LiteralPath $SourceSkillFile -Destination $TargetFile -Force
        $ActionStatus = 'Installed'
    }

    [PSCustomObject]@{
        TimestampUtc = (Get-Date).ToUniversalTime().ToString('o')
        SkillName    = 'ps-secops-architect'
        TargetAgent  = $TargetAgent
        InstalledTo  = $TargetFile
        Status       = $ActionStatus
    }
}
