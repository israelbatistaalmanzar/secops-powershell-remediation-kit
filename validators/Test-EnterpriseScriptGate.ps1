<#
.SYNOPSIS
    Pre-flight AST syntax, secret-leak, and enterprise quality gate for PowerShell scripts.

.DESCRIPTION
    Validates one or more PowerShell files or directories against four mandatory security and
    quality checks before production deployment or CI merge:
      1. PowerShell AST Parser validation (zero syntax or token-concatenation errors).
      2. Hardcoded secret, token, and insecure cmdlet detection (ISO 27001 / SOC 2 guardrails).
      3. Enterprise structure checks ([CmdletBinding] and Comment-Based Help .SYNOPSIS).
      4. Optional PSScriptAnalyzer static analysis when the module is available.

.PARAMETER Path
    One or more file or directory paths containing .ps1 scripts to validate.

.PARAMETER SkipStructureCheck
    Skips the [CmdletBinding] / .SYNOPSIS requirement (useful when scanning Pester .Tests.ps1 files).

.PARAMETER FailOnGateError
    Throws a terminating error (exit code 1 in CI/CD) if any scanned file fails a gate check.

.EXAMPLE
    .\validators\Test-EnterpriseScriptGate.ps1 -Path .\src -FailOnGateError

.NOTES
    Author: Israel Batista Almanzar (@israelbatistaalmanzar)
    Runtime: Windows PowerShell 5.1 and PowerShell 7.4+
#>
[CmdletBinding()]
param (
    [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
    [ValidateNotNullOrEmpty()]
    [string[]]$Path,

    [Parameter()]
    [switch]$SkipStructureCheck,

    [Parameter()]
    [switch]$FailOnGateError
)

begin {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'

    $AllResults = New-Object System.Collections.Generic.List[object]
    $HasScriptAnalyzer = $null -ne (Get-Module -ListAvailable -Name 'PSScriptAnalyzer' | Select-Object -First 1)

    $DeprecatedWmiCommands = @('Get-WmiObject', 'Set-WmiInstance', 'Invoke-WmiMethod', 'Remove-WmiObject')
    $UnsafeEvalCommands    = @('Invoke-Expression', 'iex')
    $SecretVarRegex        = '(?i)^\$(script:|global:|local:|private:)?[a-z0-9_]*(password|passwd|secret|apikey|api_key|token|clientsecret)$'
}

process {
    foreach ($ItemPath in $Path) {
        if (-not (Test-Path -LiteralPath $ItemPath)) {
            throw "Target path does not exist: '$ItemPath'."
        }

        $TargetFiles = if ((Get-Item -LiteralPath $ItemPath).PSIsContainer) {
            Get-ChildItem -LiteralPath $ItemPath -Filter '*.ps1' -Recurse -File |
                Where-Object { $_.Name -notlike '*.Tests.ps1' }
        } else {
            Get-Item -LiteralPath $ItemPath
        }

        foreach ($File in $TargetFiles) {
            $Issues = New-Object System.Collections.Generic.List[string]
            $Tokens = $null
            $ParseErrors = $null

            $Ast = [System.Management.Automation.Language.Parser]::ParseFile(
                $File.FullName,
                [ref]$Tokens,
                [ref]$ParseErrors
            )

            $AstPassed = ($null -eq $ParseErrors -or $ParseErrors.Count -eq 0)
            if (-not $AstPassed) {
                foreach ($Err in $ParseErrors) {
                    $Issues.Add("ASTLine $($Err.Extent.StartLineNumber): $($Err.Message)")
                }
            }

            $RawContent = Get-Content -LiteralPath $File.FullName -Raw -Encoding UTF8
            $SecurityPassed = $true

            if ($null -ne $Ast) {
                # 1. AST Assignment scan for hardcoded string literal secrets
                $Assignments = $Ast.FindAll({
                    param ($Node)
                    $Node -is [System.Management.Automation.Language.AssignmentStatementAst]
                }, $true)

                foreach ($Assign in $Assignments) {
                    $LeftText = $Assign.Left.Extent.Text.Trim()
                    if ($LeftText -match $SecretVarRegex) {
                        $StringLiterals = $Assign.Right.FindAll({
                            param ($Node)
                            $Node -is [System.Management.Automation.Language.StringConstantExpressionAst]
                        }, $true)
                        foreach ($Lit in $StringLiterals) {
                            if ($Lit.Value.Length -ge 3) {
                                $SecurityPassed = $false
                                $Issues.Add("SecurityRule[HardcodedSecretAssignment] L$($Assign.Extent.StartLineNumber): Hardcoded secret assigned to '$LeftText'.")
                            }
                        }
                    }
                }

                # 2. AST Command scan for unsafe/deprecated cmdlets and -AsPlainText
                $Commands = $Ast.FindAll({
                    param ($Node)
                    $Node -is [System.Management.Automation.Language.CommandAst]
                }, $true)

                foreach ($Cmd in $Commands) {
                    $CmdName = $Cmd.GetCommandName()
                    if ([string]::IsNullOrWhiteSpace($CmdName)) { continue }

                    if ($DeprecatedWmiCommands -contains $CmdName) {
                        $SecurityPassed = $false
                        $Issues.Add("SecurityRule[DeprecatedWmiCmdlet] L$($Cmd.Extent.StartLineNumber): '$CmdName' is prohibited; use CIM cmdlets.")
                    }
                    if ($UnsafeEvalCommands -contains $CmdName) {
                        $SecurityPassed = $false
                        $Issues.Add("SecurityRule[UnsafeInvokeExpression] L$($Cmd.Extent.StartLineNumber): '$CmdName' is prohibited.")
                    }
                    if ($CmdName -ieq 'ConvertTo-SecureString' -and $Cmd.Extent.Text -match '(?i)-AsPlainText') {
                        $SecurityPassed = $false
                        $Issues.Add("SecurityRule[PlainTextSecureString] L$($Cmd.Extent.StartLineNumber): ConvertTo-SecureString -AsPlainText is prohibited.")
                    }
                }
            }

            $StructurePassed = $true
            $IsTestFile = $File.Name -like '*.Tests.ps1'
            if (-not $SkipStructureCheck -and -not $IsTestFile) {
                if ($RawContent -notmatch '\[CmdletBinding\s*\(') {
                    $StructurePassed = $false
                    $Issues.Add('Structure: Missing [CmdletBinding()] attribute.')
                }
                if ($RawContent -notmatch '(?i)\.SYNOPSIS') {
                    $StructurePassed = $false
                    $Issues.Add('Structure: Missing Comment-Based Help (.SYNOPSIS).')
                }
            }

            $AnalyzerPassed = $true
            if ($HasScriptAnalyzer -and $AstPassed) {
                $Findings = Invoke-ScriptAnalyzer -Path $File.FullName -Severity @('Error', 'Warning')
                if ($Findings) {
                    foreach ($Finding in $Findings) {
                        $AnalyzerPassed = $false
                        $Issues.Add("PSScriptAnalyzer[$($Finding.RuleName)] L$($Finding.Line): $($Finding.Message)")
                    }
                }
            }

            $GatePassed = ($AstPassed -and $SecurityPassed -and $StructurePassed -and $AnalyzerPassed)
            $Record = [PSCustomObject]@{
                FileName        = $File.Name
                FullPath        = $File.FullName
                AstPassed       = $AstPassed
                SecurityPassed  = $SecurityPassed
                StructurePassed = $StructurePassed
                AnalyzerChecked = $HasScriptAnalyzer
                AnalyzerPassed  = $AnalyzerPassed
                GatePassed      = $GatePassed
                IssueCount      = $Issues.Count
                Issues          = ($Issues -join ' | ')
            }

            $AllResults.Add($Record)
            Write-Output $Record
        }
    }
}

end {
    $Failed = @($AllResults | Where-Object { -not $_.GatePassed })
    if ($FailOnGateError -and $Failed.Count -gt 0) {
        $Summary = ($Failed | ForEach-Object { "$($_.FileName): $($_.Issues)" }) -join '; '
        throw "Enterprise Script Gate failed on $($Failed.Count) file(s): $Summary"
    }
}
