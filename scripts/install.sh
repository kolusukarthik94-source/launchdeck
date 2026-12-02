#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL="$ROOT/skills/launchdeck/SKILL.md"
CLAUDE_CMD="$ROOT/commands/publish.md"
OPENCODE_CMD="$ROOT/.opencode/command/publish.md"

SCOPE="global"
TARGET=""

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
    -h|--help)
      echo "Usage: $0 [--scope global|project] [--target DIR]"
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if [[ "$SCOPE" == "global" ]]; then
  AGENTS_SKILLS="$HOME/.agents/skills"
  CLAUDE_SKILLS="$HOME/.claude/skills"
  CLAUDE_COMMANDS="$HOME/.claude/commands"
  OPENCODE_SKILLS="$HOME/.config/opencode/skills"
  OPENCODE_COMMANDS="$HOME/.config/opencode/command"
elif [[ "$SCOPE" == "project" ]]; then
  [[ -n "$TARGET" ]] || TARGET="$PWD"
  AGENTS_SKILLS="$TARGET/.agents/skills"
  CLAUDE_SKILLS="$TARGET/.claude/skills"
  CLAUDE_COMMANDS="$TARGET/.claude/commands"
  OPENCODE_SKILLS="$TARGET/.opencode/skills"
  OPENCODE_COMMANDS="$TARGET/.opencode/command"
else
  echo "scope must be 'global' or 'project'" >&2
  exit 2
fi

install_skill() {
  mkdir -p "$1/launchdeck"
  cp "$SKILL" "$1/launchdeck/SKILL.md"
}

install_skill "$AGENTS_SKILLS"
install_skill "$CLAUDE_SKILLS"
install_skill "$OPENCODE_SKILLS"

mkdir -p "$CLAUDE_COMMANDS" "$OPENCODE_COMMANDS"
cp "$CLAUDE_CMD" "$CLAUDE_COMMANDS/publish.md"
cp "$OPENCODE_CMD" "$OPENCODE_COMMANDS/publish.md"

echo "LaunchDeck installed."
echo "  shared:   $AGENTS_SKILLS/launchdeck"
echo "  claude:   $CLAUDE_SKILLS/launchdeck (+ /publish)"
echo "  opencode: $OPENCODE_SKILLS/launchdeck (+ /publish)"
