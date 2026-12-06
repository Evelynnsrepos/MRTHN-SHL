#!/usr/bin/env sh
# Security rule (docs/PLAN.md section 7): every piece of text goes through MText (plain text).
# Fails if a raw Text element or a rich-text format appears anywhere else.
set -eu
dir=${1:-shell}
bad=$(grep -rnE '(^|[^A-Za-z.])Text[[:space:]]*\{' "$dir" --include='*.qml' | grep -v 'Components/MText.qml' || true)
rich=$(grep -rnE 'textFormat:[[:space:]]*Text\.(RichText|StyledText|MarkdownText|AutoText)' "$dir" --include='*.qml' || true)
if [ -n "$bad$rich" ]; then
  echo "Use MText instead of Text, and never rich text:" >&2
  printf '%s\n%s\n' "$bad" "$rich" >&2
  exit 1
fi
echo "text check ok"
