#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_DIR="$ROOT_DIR/myproject"
SOURCE_PROMPTS_DIR="$PROJECT_DIR/.github/prompts"
SOURCE_SKILLS_DIR="$PROJECT_DIR/.agents/skills"
TARGET_PROMPTS_DIR="$ROOT_DIR/.github/prompts"
TARGET_SKILLS_DIR="$ROOT_DIR/.github/skills"

if [[ ! -d "$PROJECT_DIR/openspec" ]]; then
  echo "OpenSpec project not found at $PROJECT_DIR/openspec" >&2
  exit 1
fi

mkdir -p "$HOME/.config/openspec"
cat > "$HOME/.config/openspec/config.json" <<'JSON'
{"featureFlags":{},"profile":"custom","delivery":"both","workflows":["propose","explore","new","continue","apply","ff","sync","archive","bulk-archive","verify","onboard"]}
JSON

cd "$PROJECT_DIR"

if command -v openspec >/dev/null 2>&1; then
  openspec update .
else
  echo "openspec not found on PATH; skipping openspec update and syncing existing prompt files" >&2
fi

shopt -s nullglob
prompts=("$SOURCE_PROMPTS_DIR"/opsx-*.prompt.md)
skills=("$SOURCE_SKILLS_DIR"/openspec-*/SKILL.md)

if (( ${#prompts[@]} == 0 )); then
  echo "No OpenSpec prompts found in $SOURCE_PROMPTS_DIR" >&2
  exit 1
fi

if (( ${#skills[@]} == 0 )); then
  echo "No OpenSpec skills found in $SOURCE_SKILLS_DIR" >&2
  exit 1
fi

for f in "${prompts[@]}"; do
  n="$(basename "$f" .prompt.md)"
  a="$n"
  if grep -q '^name:' "$f"; then
    sed -i "s|^name:.*$|name: \"$a\"|" "$f"
  else
    sed -i "/^description:/a name: \"$a\"" "$f"
  fi
done

mkdir -p "$TARGET_PROMPTS_DIR" "$TARGET_SKILLS_DIR"
cp "${prompts[@]}" "$TARGET_PROMPTS_DIR/"
for skill in "${skills[@]}"; do
  cp -R "$(dirname "$skill")" "$TARGET_SKILLS_DIR/"
done

source_count=$(find "$SOURCE_PROMPTS_DIR" -maxdepth 1 -name 'opsx-*.prompt.md' | wc -l | tr -d ' ')
target_count=$(find "$TARGET_PROMPTS_DIR" -maxdepth 1 -name 'opsx-*.prompt.md' | wc -l | tr -d ' ')

echo "Synced OpenSpec prompts and skills to $ROOT_DIR/.github"
echo "opsx prompt count: source=$source_count target=$target_count"
