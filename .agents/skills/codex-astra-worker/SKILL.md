---
name: codex-astra-worker
description: >-
  Coordinate tasks with Gemini 4 Neon as planner/reviewer and local Codex CLI
  (gpt-6.3-astra) as the execution worker. Use when the user asks for Neon to
  manage/orchestrate while Codex (Astra 6.3 / gpt-6.3-astra) implements code,
  or asks to delegate coding/review tasks to Codex.
---

# Neon Coordinator + Codex (`gpt-6.3-astra`) Worker

Use this workflow when **Gemini 4 Neon** acts as the architect, task manager, and
verifier while local **Codex CLI** running `gpt-6.3-astra` performs bounded code
implementation or analysis.

## 1. Role Split & Ensuring Neon Coordinates

- **Coordinator (Gemini 4 Neon)**: Reads codebase context, defines scope and
  acceptance criteria, writes self-contained briefs for Codex, inspects the
  resulting diff, and independently runs verification commands.
- **Worker (Codex `gpt-6.3-astra`)**: Executes bounded implementation,
  refactoring, or read-only inspection via [run_codex_worker.sh](./scripts/run_codex_worker.sh).

### Model Handling

- If the active chat is already **Gemini 4 Neon**, coordinate directly.
- Note that Antigravity's built-in `Orchestrator (Neon)` pairs Neon with
  built-in Gemini Hydrogen/Helium rather than Codex; use plain **Gemini 4 Neon**
  when orchestrating Codex via this skill.
- If the active chat is on another model (for example, Gemini 4 Hydrogen), either:
  1. Ask the user to switch the chat model to **Gemini 4 Neon**, or
  2. Delegate the coordinator + verification loop to a `self` subagent via
     `invoke_subagent` with `Model: "Gemini Neon (High)"` (or
     `"Gemini Neon (XHigh)"` for complex multi-file work), assuming the user's
     plan includes Neon.

## 2. Execution Loop

### Step 1: Inspect & Prepare Brief (Neon)

1. Read the relevant files and record `git status --short` before delegating so
   Codex's edits are easy to isolate.
2. Write a self-contained brief (Codex starts fresh with no Antigravity chat
   history). Include:
   - Exact objective and non-goals
   - Target files/modules and existing patterns to follow
   - Constraints (for example, do not modify unrelated files or public APIs)
   - Required checks Codex should run (for example, `flutter analyze`, targeted
     `flutter test`)

### Step 2: Run Codex Worker (`gpt-6.3-astra`)

Invoke [run_codex_worker.sh](./scripts/run_codex_worker.sh) by piping the brief
on stdin (recommended to avoid shell-quoting issues):

```bash
./.agents/skills/codex-astra-worker/scripts/run_codex_worker.sh --mode write <<'EOF'
<self-contained task brief>
EOF
```

Common modes:
- **Implement / edit code**: `--mode write` (uses `-s workspace-write`, `-m gpt-6.3-astra`)
- **Read-only audit / investigation**: `--mode read-only` (uses `-s read-only`)
- **Follow-up fix in same Codex session**: `--resume-last` (omit `--ephemeral` on initial run so session state is kept)
- **Diff review by Codex**: `--mode review --uncommitted` (or `--base <branch>`)
- **Capture final response cleanly**: `--out <path>`
- **Isolated parallel edit**: `--worktree`

### Step 3: Independent Verification (Neon)

Never trust a worker's summary alone. After Codex exits:
1. Run `git status --short` and `git diff` to audit every modified line.
2. Independently run relevant project checks (e.g., `flutter analyze`,
   `flutter test <target>`).
3. If defects or missing edge cases remain, send a focused follow-up using
   `--resume-last` with exact failure output, or apply small fixes directly.

## 3. Guardrails

- Never pass `--dangerously-bypass-approvals-and-sandbox`.
- Never run concurrent `--mode write` Codex sessions in the same working tree;
  use `--worktree` or serialize edits.
- For quick single-question lookups or tiny 1-line inspections, handle them
  directly instead of spinning up an external `codex exec` run.
- If `codex exec` fails due to network/sandbox restrictions or auth expiration,
  stop and report the exact error to the user.
