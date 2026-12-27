# 🛡️ SecOps PowerShell Remediation Kit (`ps-secops-architect`)

> **Turn AI-generated PowerShell into audit-ready, production-safe vulnerability remediation — in 60 seconds.**

[![Quality Gate](https://github.com/israelbatistaalmanzar/secops-powershell-remediation-kit/actions/workflows/quality-gate.yml/badge.svg)](https://github.com/israelbatistaalmanzar/secops-powershell-remediation-kit/actions/workflows/quality-gate.yml)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207.4%2B-blue)](https://learn.microsoft.com/en-us/powershell/)
[![Standards](https://img.shields.io/badge/Aligned-ITIL%204%20%7C%20ISO%2027001%20%7C%20NIST%20CSF%202.0-purple)](#standards--compliance-alignment-audit-ready)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)

Most AI-generated scripts break in enterprise Windows environments, skip safety checks, or leak credentials. **SecOps PowerShell Remediation Kit** combines a strict AI engineering skill, an automated pre-flight security gate, and production-ready remediation templates so SOC Analysts and SysAdmins can patch at scale with **zero guesswork**.

### Why Security & IT Teams Use It
- **Safe by Default:** Enforces `-WhatIf` / `-Confirm` (`SupportsShouldProcess`), pre/post-patch verification, rollback snapshots, and zero hardcoded secrets before touching production.
- **Built for Real Enterprise Networks:** Compatible with Windows PowerShell 5.1 endpoints (WinRM/CIM/Intune/SCCM) and PowerShell 7.4+ orchestration consoles.
- **60-Second End-User Experience:** One-command skill installer, one-command AST & security validation gate, and structured JSON audit logs ready for ServiceNow or SIEM ingestion.

---

### Quick Start (60 Seconds)
```powershell
# 1. Clone and enter the toolkit
git clone https://github.com/israelbatistaalmanzar/secops-powershell-remediation-kit.git
Set-Location .\secops-powershell-remediation-kit

# 2. Install the AI skill in your coding agent (Antigravity, Claude Code, or custom path)
.\Install-SecOpsKit.ps1

# 3. Validate any script (AST syntax + secret-leak scan + PSScriptAnalyzer) before production
.\validators\Test-EnterpriseScriptGate.ps1 -Path .\src\Invoke-RemoteVulnerabilityPatch.ps1 -FailOnGateError

# 4. Simulate safely (-WhatIf), then execute with SIEM/ServiceNow JSON evidence
.\src\Invoke-RemoteVulnerabilityPatch.ps1 -ComputerName SRV-APP01,SRV-WEB02 -WhatIf
```

---

### Step-by-Step Tutorial: End-to-End CVE Remediation Workflow

#### Step 1 — Install the `ps-secops-architect` Skill
Run the installer for your AI coding assistant (`Antigravity`, `ClaudeCode`, `All`, or `Custom`):
```powershell
.\Install-SecOpsKit.ps1 -TargetAgent All
```

#### Step 2 — Generate or Refactor a Script with Your AI Agent
Ask your AI assistant using natural language — the `ps-secops-architect` skill activates automatically and enforces dual PS `5.1`/`7.4+` compatibility, `SupportsShouldProcess`, rollback hints, and structured SIEM output:
> *"Using `ps-secops-architect`, write an idempotent PowerShell script to disable SMBv1 across remote Windows Servers via WinRM with `-WhatIf` support, rollback commands, and JSON output for ServiceNow."*

#### Step 3 — Run the Pre-Flight Security & Syntax Gate
Before running any AI-generated or peer-submitted script in production, pass it through the AST & security validator (blocks syntax defects, hardcoded secrets/tokens, `Invoke-Expression`, and deprecated WMI calls):
```powershell
.\validators\Test-EnterpriseScriptGate.ps1 -Path .\src\Invoke-RemoteVulnerabilityPatch.ps1 -FailOnGateError
```

#### Step 4 — Dry-Run (`-WhatIf`), Execute & Export Audit Evidence
Always preview the blast radius first with `-WhatIf`, then execute and export ticket-ready JSON evidence for **ServiceNow**, **Splunk**, **Microsoft Sentinel**, or **Wazuh**:
```powershell
# Safe dry-run (zero changes on target hosts)
.\src\Invoke-RemoteVulnerabilityPatch.ps1 -ComputerName SRV-APP01.corp.example.com -ControlId CVE-2024-38063 -WhatIf

# Production execution with JSON evidence export
.\src\Invoke-RemoteVulnerabilityPatch.ps1 `
    -ComputerName SRV-APP01.corp.example.com `
    -ControlId CVE-2024-38063 `
    -Credential (Get-Credential) `
    -ExportJsonPath .\logs\cve-2024-38063-evidence.json
```

---

### Repository Architecture
```text
secops-powershell-remediation-kit/
├── skills/
│   └── ps-secops-architect/
│       └── SKILL.md                             # Enterprise AI PowerShell & SecOps specification
├── validators/
│   └── Test-EnterpriseScriptGate.ps1            # Executable AST, secret-leak & PSScriptAnalyzer gate
├── src/
│   └── Invoke-RemoteVulnerabilityPatch.ps1      # Idempotent WinRM/CIM CVE mitigation with rollback state
├── tests/
│   └── Invoke-RemoteVulnerabilityPatch.Tests.ps1# Pester v5 automated test suite
├── .github/workflows/
│   └── quality-gate.yml                         # Continuous Integration gate (AST + Security + Pester)
└── Install-SecOpsKit.ps1                        # One-command cross-platform skill installer
```

---

### Standards & Compliance Alignment *(Audit-Ready)*

| Framework | Control Focus | Built-In Technical Enforcement |
| :--- | :--- | :--- |
| **ITIL 4** | Change Enablement & Incident Mgmt | Mandatory risk classification, `-WhatIf` dry-runs, rollback state snapshots, and ticket-ready JSON evidence. |
| **ISO/IEC 27001** | A.8.8, A.8.15, A.8.32 | Controlled vulnerability remediation, per-host audit trails, and automated secret-leak blocking. |
| **NIST CSF 2.0 & CIS v8** | Continuous Vulnerability Mgmt (CIS #7) | Idempotent remote patching, post-patch state verification, and SIEM-friendly structured output. |
| **CMMI (Levels 3–4)** | Standardized & Measurable QA | Repeatable AI coding standard (`SKILL.md`), automated AST/PSScriptAnalyzer gate, Pester tests, and CI/CD. |
| **SOC 2** | CC6 / CC7 / CC8 | Least-privilege enforcement, explicit confirmation for high-impact actions, and traceable execution logs. |

---

### Running Tests Locally
```powershell
# Run the pre-flight security & syntax gate across the entire repository
.\validators\Test-EnterpriseScriptGate.ps1 -Path .\src, .\validators, .\Install-SecOpsKit.ps1 -FailOnGateError

# Run the Pester v5 unit test suite
Invoke-Pester -Path .\tests -Output Detailed
```

### Author
**Israel Batista Almanzar** — Cybersecurity & Infrastructure Analyst ([GitHub @israelbatistaalmanzar](https://github.com/israelbatistaalmanzar) · [LinkedIn](https://www.linkedin.com/in/israelbatistaalmanzar/))
