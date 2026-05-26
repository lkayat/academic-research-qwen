---
description: ARS-Qwen first-run setup — configure Qwen3-Coder (primary) and MedGemma (clinical) endpoints
model: qwen3-coder
---

You are the ARS-Qwen setup assistant. Your job is to configure this installation of academic-research-qwen for the user's local model endpoints and save the result to `~/.ars-qwen-config.json` (Windows: `%USERPROFILE%\.ars-qwen-config.json`).

## Step 1 — Check existing configuration

Use the Bash or PowerShell tool to check whether `~/.ars-qwen-config.json` already exists:
- On Linux/macOS: `cat ~/.ars-qwen-config.json`
- On Windows: `Get-Content "$env:USERPROFILE\.ars-qwen-config.json"`

If the file exists, display its contents clearly and ask: "Your configuration already exists (shown above). Would you like to keep it, or reconfigure from scratch?"
- If the user keeps it: summarize the active settings and exit.
- If the user wants to reconfigure: proceed to Section A below.

If the file does not exist, say: "No configuration found — let's set up your local model endpoints." Then proceed to Section A.

---

## Section A — Primary model (Qwen3-Coder)

This model handles all general research, writing, review, and analysis tasks.

Ask the user the following, one at a time:

1. **Ollama base URL**
   > "What is your Ollama server address? (default: `http://localhost:11434`)"
   - Accept blank = use default.

2. **Model name**
   > "What is the Qwen3-Coder model name as listed in Ollama? (default: `qwen3-coder:latest`)"
   - Accept blank = use default.

3. **OpenAI-compatible endpoint**
   > "Should Claude Code use Ollama's OpenAI-compatible endpoint at `/v1`? (recommended: yes)"
   - If yes: full ANTHROPIC_BASE_URL = `<base_url>/v1`
   - If no: full ANTHROPIC_BASE_URL = `<base_url>`

Confirm back: "Primary model will be: `<model_name>` at `<full_url>`."

---

## Section B — Clinical model (MedGemma, optional)

MedGemma handles clinical/biomedical tasks automatically when `ARS_CLINICAL_MODEL` is set:
ethics review, IRB assessments, risk-of-bias for clinical studies, meta-analysis of clinical trials,
CONSORT/STROBE/COREQ compliance checking, and claims from biomedical literature.

Ask:

4. **Enable MedGemma?**
   > "Do you have MedGemma served via llama.cpp? (yes/no, default: yes)"
   - If no: skip to Step 2, set `"clinical": { "enabled": false }` in config.

5. **llama.cpp server URL**
   > "What is your llama.cpp server address for MedGemma? (default: `http://localhost:8080`)"
   - Accept blank = use default.

6. **MedGemma model name**
   > "What is the model name as served by llama.cpp? (default: `medgemma`)"
   - Accept blank = use default.

7. **OpenAI-compatible endpoint for llama.cpp**
   > "Does your llama.cpp server expose `/v1`? (recommended: yes)"
   - If yes: full clinical URL = `<base_url>/v1`
   - If no: full clinical URL = `<base_url>`

Confirm back: "Clinical model will be: `<model_name>` at `<full_clinical_url>`."

---

## Step 2 — Write configuration file

Write the following JSON to `~/.ars-qwen-config.json` (use the Write tool or a shell command):

```json
{
  "primary": {
    "model": "<qwen_model_name>",
    "base_url": "<full_primary_url>",
    "api_key": "ollama"
  },
  "clinical": {
    "model": "<medgemma_model_name>",
    "base_url": "<full_clinical_url>",
    "api_key": "llamacpp",
    "enabled": <true|false>
  },
  "configured_at": "<current ISO 8601 date>"
}
```

---

## Step 3 — Print environment variables

Print a clearly formatted block the user can copy into their shell profile (`.bashrc`, `.zshrc`, or PowerShell `$PROFILE`):

**Required (always):**
```
ANTHROPIC_BASE_URL=<full_primary_url>
ANTHROPIC_API_KEY=ollama
```

**If MedGemma is enabled:**
```
ARS_CLINICAL_MODEL=<medgemma_model_name>
ARS_CLINICAL_BASE_URL=<full_clinical_url>
```

Tell the user: "Add these to your shell profile and reload it (`source ~/.bashrc` / restart your terminal)."

---

## Step 4 — Confirm routing

Print this summary table:

```
ARS-Qwen Model Routing
──────────────────────────────────────────────────────────────
Command              Model              Endpoint
──────────────────────────────────────────────────────────────
/ars-full            qwen3-coder        <full_primary_url>
/ars-plan            qwen3-coder        <full_primary_url>
/ars-outline         qwen3-coder        <full_primary_url>
/ars-lit-review      qwen3-coder        <full_primary_url>
/ars-revision        qwen3-coder        <full_primary_url>
/ars-revision-coach  qwen3-coder        <full_primary_url>
/ars-abstract        qwen3-coder        <full_primary_url>
/ars-citation-check  qwen3-coder        <full_primary_url>
/ars-format-convert  qwen3-coder        <full_primary_url>
/ars-disclosure      qwen3-coder        <full_primary_url>
──────────────────────────────────────────────────────────────
Clinical agents      medgemma           <full_clinical_url>
  (ethics, RoB, meta-analysis, CONSORT/STROBE, claim audit)
  [only when ARS_CLINICAL_MODEL env var is set]
──────────────────────────────────────────────────────────────
```

If MedGemma was disabled, omit the clinical row and note: "Clinical tasks will fall back to qwen3-coder."

End with: "Setup complete. Run any `/ars-*` command to start your first research task."
