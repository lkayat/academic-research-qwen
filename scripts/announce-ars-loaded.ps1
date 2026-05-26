# version: 1.0.0
# Windows PowerShell equivalent of announce-ars-loaded.sh
# SessionStart hook script for the ARS-Qwen Claude Code plugin.
#
# Reads the SessionStart event JSON from stdin and emits a hookSpecificOutput
# JSON with `additionalContext` describing what ARS provides in this session.

param()

$ErrorActionPreference = 'SilentlyContinue'

# Read stdin (non-interactive)
$inputJson = $null
if (-not [Console]::IsInputRedirected -eq $false) {
    try { $inputJson = [Console]::In.ReadToEnd() } catch {}
}

# Parse `source` field from JSON (without requiring ConvertFrom-Json for compat)
$source = "startup"
if ($inputJson -match '"source"\s*:\s*"([a-z]+)"') {
    $source = $Matches[1]
}

# Config file check
$configPath = Join-Path $env:USERPROFILE ".ars-qwen-config.json"
$configWarning = ""
if (-not (Test-Path $configPath)) {
    $configWarning = "`n  ⚠  First run detected — local model endpoints not yet configured.`n     Run /ars-qwen-setup to set up Qwen3-Coder and (optionally) MedGemma."
}

# Clinical model
$clinicalLine = ""
if ($env:ARS_CLINICAL_MODEL) {
    $clinicalLine = "`nClinical agents     $($env:ARS_CLINICAL_MODEL)   ethics_review, risk_of_bias, meta_analysis, CONSORT/STROBE, claim_audit"
}

switch ($source) {
    { $_ -in 'compact','resume' } {
        $announce = "ARS v3.7.0 (Qwen Edition) plugin still loaded after $source. Slash commands: /ars-full /ars-plan /ars-outline /ars-revision /ars-revision-coach /ars-abstract /ars-lit-review /ars-format-convert /ars-citation-check /ars-disclosure /ars-qwen-setup. Plugin agents: synthesis_agent, research_architect_agent, report_compiler_agent."
    }
    default {
        $announce = @"
ARS v3.7.0 (academic-research-qwen — Qwen Edition) plugin loaded.$configWarning

Slash commands (11) — model: qwen3-coder for all:
  /ars-full              qwen3-coder  Full pipeline (research → write → review → revise → finalize)
  /ars-revision-coach    qwen3-coder  Parse reviewer comments → Revision Roadmap + Response Letter skeleton
  /ars-plan              qwen3-coder  Socratic chapter-by-chapter planning
  /ars-outline           qwen3-coder  Detailed outline + evidence map (no full draft)
  /ars-revision          qwen3-coder  Revised draft + R&R responses
  /ars-abstract          qwen3-coder  Bilingual abstract + keywords
  /ars-lit-review        qwen3-coder  Annotated bibliography in paper format
  /ars-format-convert    qwen3-coder  Convert paper between LaTeX / DOCX / PDF / Markdown
  /ars-citation-check    qwen3-coder  Citation error report
  /ars-disclosure        qwen3-coder  Venue-specific AI-usage disclosure statement
  /ars-qwen-setup        qwen3-coder  Configure local model endpoints (first-run setup)

Plugin agents (3, v3.6.7-hardened, model: inherit) — dispatched by ARS pipeline:
  synthesis_agent             Cross-source integration, contradiction resolution, gap analysis
  research_architect_agent    Methodology blueprint (paradigm, method, data strategy)
  report_compiler_agent       APA 7.0 report drafting (Phase 4 + Phase 6)$clinicalLine

Other ARS agents (bibliography_agent, literature_strategist_agent, field_analyst_agent, etc.) remain in-skill prompt templates loaded via SKILL.md, not plugin agents.

Token budget reference: docs/PERFORMANCE.md (local Ollama/llama.cpp — zero API cost).
"@
    }
}

# Escape for JSON string
$escaped = $announce `
    -replace '\\', '\\\\' `
    -replace '"', '\"' `
    -replace "`r`n", '\n' `
    -replace "`n", '\n'

Write-Output "{`"hookSpecificOutput`":{`"hookEventName`":`"SessionStart`",`"additionalContext`":`"$escaped`"}}"
exit 0
