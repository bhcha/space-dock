#!/bin/bash
set -euo pipefail

SPACE="${1:-}"
CURRENT_LABEL="${2:-}"
CONFIG_DIR="${HOME}/.config/sketchybar"
CONFIG_FILE="${CONFIG_DIR}/space_labels.lua"
SOURCE_FILE="${CONFIG_DIR}/.space_dock_source"

if [ -z "$SPACE" ]; then
  exit 1
fi

NEW_LABEL="$(
  osascript - "$SPACE" "$CURRENT_LABEL" <<'APPLESCRIPT' 2>/dev/null || true
on run argv
  set spaceNumber to item 1 of argv
  set currentLabel to item 2 of argv
  tell application "System Events"
    activate
    try
      text returned of (display dialog "Space " & spaceNumber & " 라벨을 입력하세요." default answer currentLabel with title "Space Label" buttons {"취소", "저장"} default button "저장")
    on error number -128
      return "__CANCEL__"
    end try
  end tell
end run
APPLESCRIPT
)"
if [ "$NEW_LABEL" = "__CANCEL__" ]; then
  exit 0
fi

update_file() {
  local target="$1"
  [ -n "$target" ] || return 0

  ruby - "$target" "$SPACE" "$NEW_LABEL" <<'RUBY'
target, space_str, label = ARGV
space = space_str.to_i

content =
  if File.exist?(target)
    File.read(target)
  else
    "return {\n}\n"
  end

lines = content.lines
entry_re = /^(\s*)\[(\d+)\]\s*=\s*"(.*)",\s*$/
updated = false
result = []

lines.each do |line|
  match = line.match(entry_re)
  if match && match[2].to_i == space
    if !label.empty?
      indent = match[1]
      escaped = label.gsub("\\", "\\\\\\").gsub('"', '\"')
      result << %(#{indent}[#{space}] = "#{escaped}",\n)
    end
    updated = true
  else
    result << line
  end
end

if !updated && !label.empty?
  insert_at = result.rindex { |line| line.strip == "}" } || result.length
  escaped = label.gsub("\\", "\\\\\\").gsub('"', '\"')
  result.insert(insert_at, %(  [#{space}] = "#{escaped}",\n))
end

File.write(target, result.join)
RUBY
}

update_file "$CONFIG_FILE"

if [ -f "$SOURCE_FILE" ]; then
  SOURCE_DIR="$(cat "$SOURCE_FILE" 2>/dev/null || true)"
  if [ -n "$SOURCE_DIR" ] && [ -f "$SOURCE_DIR/config/space_labels.lua" ]; then
    update_file "$SOURCE_DIR/config/space_labels.lua"
  fi
fi

sketchybar --reload
