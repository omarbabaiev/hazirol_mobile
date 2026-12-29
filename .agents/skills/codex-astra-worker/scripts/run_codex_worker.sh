#!/usr/bin/env bash
set -euo pipefail

MODE="write"
MODEL="gpt-6.3-astra"
REASONING=""
WORK_DIR="${PWD}"
OUT_FILE=""
RESUME_LAST=0
SESSION_ID=""
EPHEMERAL=0
WORKTREE=0
UNCOMMITTED=0
BASE_BRANCH=""
DRY_RUN=0
PROMPT=""
PROMPT_FILE=""

usage() {
  cat <<'EOF'
Usage: run_codex_worker.sh [OPTIONS]

Run local Codex CLI non-interactively with gpt-6.3-astra as a worker.
Reads the task brief from --prompt, --prompt-file, or stdin.

Options:
  --mode <write|read-only|review>  Execution mode (default: write)
  --model <slug>                   Codex model slug (default: gpt-6.3-astra)
  --reasoning <low|medium|high|xhigh>
                                   Override model_reasoning_effort
  --cd <dir>                       Working directory (default: current directory)
  --out <file>                     Write Codex final message to <file> (-o)
  --resume-last                    Resume most recent Codex session in --cd
  --session <id>                   Resume specific Codex session ID or name
  --ephemeral                      Do not persist session files to disk
  --worktree                       Run in a new managed Git worktree
  --uncommitted                    Review uncommitted changes (--mode review)
  --base <branch>                  Review against base branch (--mode review)
  --prompt <text>                  Task brief text (otherwise read from stdin)
  --prompt-file <file>             Read task brief from <file>
  --dry-run                        Print resolved command without executing
  -h, --help                       Show this help
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

resolve_codex_bin() {
  if command -v codex >/dev/null 2>&1; then
    command -v codex
    return 0
  fi
  if [ -x "${HOME}/.local/bin/codex" ]; then
    echo "${HOME}/.local/bin/codex"
    return 0
  fi
  return 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --mode)
      [ $# -ge 2 ] || die "--mode requires a value"
      MODE="$2"
      shift 2
      ;;
    --model)
      [ $# -ge 2 ] || die "--model requires a value"
      MODEL="$2"
      shift 2
      ;;
    --reasoning)
      [ $# -ge 2 ] || die "--reasoning requires a value"
      REASONING="$2"
      shift 2
      ;;
    --cd)
      [ $# -ge 2 ] || die "--cd requires a value"
      WORK_DIR="$2"
      shift 2
      ;;
    --out)
      [ $# -ge 2 ] || die "--out requires a value"
      OUT_FILE="$2"
      shift 2
      ;;
    --resume-last)
      RESUME_LAST=1
      shift
      ;;
    --session)
      [ $# -ge 2 ] || die "--session requires a value"
      SESSION_ID="$2"
      shift 2
      ;;
    --ephemeral)
      EPHEMERAL=1
      shift
      ;;
    --worktree)
      WORKTREE=1
      shift
      ;;
    --uncommitted)
      UNCOMMITTED=1
      shift
      ;;
    --base)
      [ $# -ge 2 ] || die "--base requires a value"
      BASE_BRANCH="$2"
      shift 2
      ;;
    --prompt)
      [ $# -ge 2 ] || die "--prompt requires a value"
      PROMPT="$2"
      shift 2
      ;;
    --prompt-file)
      [ $# -ge 2 ] || die "--prompt-file requires a value"
      PROMPT_FILE="$2"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "unknown option: $1 (see --help)"
      ;;
  esac
done

case "${MODE}" in
  write|read-only|review) ;;
  *) die "invalid --mode '${MODE}'; expected write, read-only, or review" ;;
esac

if [ -n "${REASONING}" ]; then
  case "${REASONING}" in
    low|medium|high|xhigh) ;;
    *) die "invalid --reasoning '${REASONING}'; expected low, medium, high, or xhigh" ;;
  esac
fi

[ -d "${WORK_DIR}" ] || die "working directory not found: ${WORK_DIR}"

if [ "${RESUME_LAST}" -eq 1 ] && [ -n "${SESSION_ID}" ]; then
  die "cannot combine --resume-last and --session"
fi

if [ -n "${PROMPT}" ] && [ -n "${PROMPT_FILE}" ]; then
  die "cannot combine --prompt and --prompt-file"
fi

if [ -n "${PROMPT_FILE}" ]; then
  [ -f "${PROMPT_FILE}" ] || die "prompt file not found: ${PROMPT_FILE}"
  PROMPT="$(cat "${PROMPT_FILE}")"
elif [ -z "${PROMPT}" ] && [ ! -t 0 ]; then
  PROMPT="$(cat)"
fi

if [ "${MODE}" != "review" ] && [ -z "${PROMPT}" ]; then
  die "task brief required via --prompt, --prompt-file, or stdin"
fi

CODEX_BIN="$(resolve_codex_bin)" || die "codex CLI not found in PATH or \$HOME/.local/bin/codex"

CMD=("${CODEX_BIN}" "exec")

if [ "${RESUME_LAST}" -eq 1 ] || [ -n "${SESSION_ID}" ]; then
  [ "${MODE}" != "review" ] || die "cannot combine resume flags with --mode review"
  CMD+=("resume")
  if [ "${RESUME_LAST}" -eq 1 ]; then
    CMD+=("--last")
  fi
  CMD+=("-m" "${MODEL}")
  [ -z "${REASONING}" ] || CMD+=("-c" "model_reasoning_effort=\"${REASONING}\"")
  [ -z "${OUT_FILE}" ] || CMD+=("-o" "${OUT_FILE}")
  [ "${EPHEMERAL}" -eq 0 ] || CMD+=("--ephemeral")
  [ "${WORKTREE}" -eq 0 ] || CMD+=("--worktree")
  if [ -n "${SESSION_ID}" ]; then
    # Positional order in codex exec resume is [SESSION_ID] [PROMPT];
    # '-' unambiguously reads prompt from stdin only when SESSION_ID is supplied.
    CMD+=("${SESSION_ID}" "-")
  fi
elif [ "${MODE}" = "review" ]; then
  if [ "${UNCOMMITTED}" -eq 0 ] && [ -z "${BASE_BRANCH}" ] && [ -z "${PROMPT}" ]; then
    UNCOMMITTED=1
  fi
  CMD+=("review" "-m" "${MODEL}")
  [ -z "${REASONING}" ] || CMD+=("-c" "model_reasoning_effort=\"${REASONING}\"")
  [ "${UNCOMMITTED}" -eq 0 ] || CMD+=("--uncommitted")
  [ -z "${BASE_BRANCH}" ] || CMD+=("--base" "${BASE_BRANCH}")
  [ -z "${OUT_FILE}" ] || CMD+=("-o" "${OUT_FILE}")
  [ "${EPHEMERAL}" -eq 0 ] || CMD+=("--ephemeral")
  if [ -n "${PROMPT}" ]; then
    CMD+=("-")
  fi
else
  SANDBOX="workspace-write"
  [ "${MODE}" = "write" ] || SANDBOX="read-only"
  CMD+=("-m" "${MODEL}" "-s" "${SANDBOX}" "-C" "${WORK_DIR}")
  [ -z "${REASONING}" ] || CMD+=("-c" "model_reasoning_effort=\"${REASONING}\"")
  [ -z "${OUT_FILE}" ] || CMD+=("-o" "${OUT_FILE}")
  [ "${EPHEMERAL}" -eq 0 ] || CMD+=("--ephemeral")
  [ "${WORKTREE}" -eq 0 ] || CMD+=("--worktree")
  CMD+=("-")
fi

if [ "${DRY_RUN}" -eq 1 ]; then
  echo "WORK_DIR=${WORK_DIR}"
  printf 'CMD='
  printf '%q ' "${CMD[@]}"
  echo
  echo "HAS_STDIN_PROMPT=$([ -n "${PROMPT}" ] && echo yes || echo no)"
  exit 0
fi

cd "${WORK_DIR}"
if [ -n "${PROMPT}" ]; then
  printf '%s' "${PROMPT}" | "${CMD[@]}"
else
  "${CMD[@]}"
fi
