#!/usr/bin/env bash
# version: 1.0.0
#
# SessionStart hook script for the ARS Claude Code plugin (v3.7.0+).
#
# Reads the SessionStart event JSON on stdin and emits a hookSpecificOutput
# JSON with `additionalContext` describing what ARS provides in this session.
# The plugin loader injects that context into the LLM's first turn so the
# user (and Claude) can see, on session start, that ARS is loaded and which
# slash commands and plugin agents are available.
#
# Allowed invokers: Claude Code's plugin loader (SessionStart event).
# This script is safe to run from any context; it does not invoke codex,
# does not write outside its own stdout, and produces no side effects on
# the working tree.
#
# Exit codes:
#   0    Always — even on parse failure, fall back to the long-form announce.
#   2    Reserved (not used; SessionStart cannot block).

set -euo pipefail

# ---------------------------------------------------------------------------
# This script intentionally avoids Bash 4+ features (no associative arrays,
# no indirect expansion via `${!var}`, no `<<<` here-strings on the hot
# path). It runs cleanly on macOS stock /bin/bash 3.2 so plugin users
# don't have to `brew install bash` just to see the SessionStart announce.
# `run_codex_audit.sh` does need Bash 4+ — that wrapper guards itself.
# ---------------------------------------------------------------------------
# Read SessionStart event JSON from stdin and pull `source` (one of
# startup / resume / clear / compact) without taking a hard dependency on
# jq — many ARS users won't have it installed and we want this hook to
# work out of the box.
# ---------------------------------------------------------------------------
INPUT=""
if [[ ! -t 0 ]]; then
  INPUT=$(cat)
fi

SOURCE="startup"
if [[ -n "${INPUT}" ]]; then
  # Match `"source": "<value>"` with optional whitespace; tolerate single-line
  # or multi-line JSON. Falls through to default `startup` on any parse miss.
  if [[ "${INPUT}" =~ \"source\"[[:space:]]*:[[:space:]]*\"([a-z]+)\" ]]; then
    SOURCE="${BASH_REMATCH[1]}"
  fi
fi

# ---------------------------------------------------------------------------
# For `compact` and `resume` we keep the announce minimal: the LLM already
# has prior ARS context from the resumed transcript or carried-over summary,
# and re-injecting the full slash-command list every resume burns context.
# `startup` and `clear` get the full version.
# ---------------------------------------------------------------------------
case "${SOURCE}" in
  compact|resume)
    ANNOUNCE="ARS v3.7.0 (Qwen Edition) plugin still loaded after ${SOURCE}. Slash commands: /ars-full /ars-plan /ars-outline /ars-revision /ars-revision-coach /ars-abstract /ars-lit-review /ars-format-convert /ars-citation-check /ars-disclosure /ars-qwen-setup. Plugin agents: synthesis_agent, research_architect_agent, report_compiler_agent."
    ;;
  startup|clear|*)
    # Check whether the user has run /ars-qwen-setup yet
    CONFIG_WARNING=""
    CONFIG_PATH="${HOME}/.ars-qwen-config.json"
    if [[ ! -f "${CONFIG_PATH}" ]]; then
      CONFIG_WARNING="
  ⚠  First run detected — local model endpoints not yet configured.
     Run /ars-qwen-setup to set up Qwen3-Coder and (optionally) MedGemma."
    fi

    # Detect clinical model env var
    CLINICAL_LINE=""
    if [[ -n "${ARS_CLINICAL_MODEL:-}" ]]; then
      CLINICAL_LINE="
Clinical agents     ${ARS_CLINICAL_MODEL}   ethics_review, risk_of_bias, meta_analysis, CONSORT/STROBE, claim_audit"
    fi

    ANNOUNCE="ARS v3.7.0 (academic-research-qwen — Qwen Edition) plugin loaded.${CONFIG_WARNING}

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
  report_compiler_agent       APA 7.0 report drafting (Phase 4 + Phase 6)${CLINICAL_LINE}

Other ARS agents (bibliography_agent, literature_strategist_agent, field_analyst_agent, etc.) remain in-skill prompt templates loaded via SKILL.md, not plugin agents.

Token budget reference: docs/PERFORMANCE.md (local Ollama/llama.cpp — zero API cost)."
    ;;
esac

# ---------------------------------------------------------------------------
# Emit the JSON. We assemble it with a here-doc and a sentinel substitution
# rather than printf/jq to keep the output stable across Bash patch versions.
# additionalContext must be a JSON string — escape backslashes, double quotes,
# newlines.
# ---------------------------------------------------------------------------
escape_json() {
  local raw="$1"
  raw="${raw//\\/\\\\}"
  raw="${raw//\"/\\\"}"
  raw="${raw//$'\n'/\\n}"
  printf '%s' "${raw}"
}

ESCAPED=$(escape_json "${ANNOUNCE}")

cat <<JSON
{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"${ESCAPED}"}}
JSON

exit 0
