#!/usr/bin/env bash
set -euo pipefail

CREATED_FILES=()
cleanup_created() {
  local path
  for path in "${CREATED_FILES[@]}"; do
    rm -f -- "$path"
  done
}
trap cleanup_created ERR

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL="$ROOT/skills/launchdeck/SKILL.md"
CLAUDE_CMD="$ROOT/commands/publish.md"
OPENCODE_CMD="$ROOT/.opencode/command/publish.md"

SCOPE="global"
TARGET=""
FORCE=0

usage() {
  cat <<EOF
Usage: $0 [--scope global|project] [--target DIR] [--force]

  --scope global   install for the current user (default)
  --scope project  install into one project
  --target DIR     project root for --scope project (default: current directory)
  --force          replace an existing /publish command whose content differs

Examples:
  $0
  $0 --scope project --target /path/to/your-project
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --scope)
      SCOPE="${2:-}"
      shift 2
      ;;
    --target)
      TARGET="${2:-}"
      shift 2
      ;;
    --force)
      FORCE=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

for file in "$SKILL" "$CLAUDE_CMD" "$OPENCODE_CMD"; do
  if [[ ! -f "$file" ]]; then
    echo "Missing package file: $file" >&2
    exit 1
  fi
done

if [[ "$SCOPE" == "global" ]]; then
  AGENTS_SKILLS="$HOME/.agents/skills"
  CLAUDE_SKILLS="$HOME/.claude/skills"
  CLAUDE_COMMANDS="$HOME/.claude/commands"
  OPENCODE_SKILLS="$HOME/.config/opencode/skills"
  OPENCODE_COMMANDS="$HOME/.config/opencode/command"
elif [[ "$SCOPE" == "project" ]]; then
  [[ -n "$TARGET" ]] || TARGET="$PWD"
  if [[ ! -d "$TARGET" ]]; then
    echo "Target directory does not exist: $TARGET" >&2
    exit 2
  fi
  TARGET="$(cd "$TARGET" && pwd -P)"
  if [[ "$TARGET" == "$ROOT" ]]; then
    echo "Note: installing into the LaunchDeck repository itself. Pass --target <your-project> to install into a project." >&2
  fi
  AGENTS_SKILLS="$TARGET/.agents/skills"
  CLAUDE_SKILLS="$TARGET/.claude/skills"
  CLAUDE_COMMANDS="$TARGET/.claude/commands"
  OPENCODE_SKILLS="$TARGET/.opencode/skills"
  OPENCODE_COMMANDS="$TARGET/.opencode/command"
else
  echo "scope must be 'global' or 'project'" >&2
  exit 2
fi

preflight() {
  local root
  local -a roots=()
  if [[ "$SCOPE" == "global" ]]; then
    roots=( "$HOME/.agents" "$HOME/.claude" "$HOME/.config/opencode" )
  elif [[ "$SCOPE" == "project" ]]; then
    roots=( "$TARGET/.agents" "$TARGET/.claude" "$TARGET/.opencode" )
  fi
  for root in "${roots[@]}"; do
    if [[ -e "$root" && ! -d "$root" ]]; then
      echo "Refusing install: destination path exists and is not a directory: $root" >&2
      exit 2
    fi
  done
}
preflight

same_file() {
  [[ -e "$1" && -e "$2" && "$1" -ef "$2" ]]
}

same_content() {
  [[ -f "$1" && -f "$2" ]] && cmp -s "$1" "$2"
}

COMMAND_SOURCES=("$CLAUDE_CMD" "$OPENCODE_CMD")
COMMAND_TARGETS=("$CLAUDE_COMMANDS/publish.md" "$OPENCODE_COMMANDS/publish.md")
CONFLICTS=()

for i in "${!COMMAND_SOURCES[@]}"; do
  src="${COMMAND_SOURCES[$i]}"
  dest="${COMMAND_TARGETS[$i]}"
  if same_file "$src" "$dest"; then
    continue
  fi
  if [[ -e "$dest" ]] && ! same_content "$src" "$dest"; then
    CONFLICTS+=("$dest")
  fi
done

if [[ ${#CONFLICTS[@]} -gt 0 && "$FORCE" -eq 0 ]]; then
  echo "Refusing to overwrite existing command files:" >&2
  printf '  %s\n' "${CONFLICTS[@]}" >&2
  echo "Re-run with --force to replace them, or choose another target." >&2
  exit 1
fi

install_skill() {
  local skills_root="$1"
  local destination="$skills_root/launchdeck/SKILL.md"
  if same_file "$SKILL" "$destination"; then
    echo "  up to date: $destination"
    return 0
  fi
  mkdir -p "$skills_root/launchdeck"
  CREATED_FILES+=("$destination")
  cp "$SKILL" "$destination"
}

install_command() {
  local src="$1"
  local dest="$2"
  if same_file "$src" "$dest"; then
    echo "  up to date: $dest"
    return 0
  fi
  if same_content "$src" "$dest"; then
    echo "  up to date: $dest"
    return 0
  fi
  mkdir -p "$(dirname "$dest")"
  CREATED_FILES+=("$dest")
  cp "$src" "$dest"
}

install_command "$CLAUDE_CMD" "$CLAUDE_COMMANDS/publish.md"
install_command "$OPENCODE_CMD" "$OPENCODE_COMMANDS/publish.md"

install_skill "$AGENTS_SKILLS"
install_skill "$CLAUDE_SKILLS"
install_skill "$OPENCODE_SKILLS"

if [[ "$SCOPE" == "project" ]]; then
  echo "LaunchDeck installed into $TARGET."
else
  echo "LaunchDeck installed."
fi
echo "  shared:   $AGENTS_SKILLS/launchdeck"
echo "  claude:   $CLAUDE_SKILLS/launchdeck (+ /publish)"
echo "  opencode: $OPENCODE_SKILLS/launchdeck (+ /publish)"