#!/bin/bash
set -euo pipefail
INPUT="$1"
LOG_FILE="/tmp/space_dock_helper.log"
CONFIG_DIR="${HOME}/.config/sketchybar"
APP_ACTIONS_FILE="${CONFIG_DIR}/app_actions.json"

log() {
  printf '%s %s\n' "$(date '+%H:%M:%S')" "$*" >>"$LOG_FILE"
}

get_bundle_id() {
  local app_name="$1"
  osascript <<APPLESCRIPT 2>/dev/null
tell application "System Events"
  if not (exists process "$app_name") then return ""
  return bundle identifier of process "$app_name"
end tell
APPLESCRIPT
}

get_app_action() {
  local action_type="$1"
  local bundle_id="$2"
  ruby -rjson - "$APP_ACTIONS_FILE" "$action_type" "$bundle_id" <<'RUBY' 2>/dev/null
# encoding: UTF-8
path, action_type, bundle_id = ARGV
exit 0 unless File.exist?(path)

data = JSON.parse(File.read(path, encoding: "UTF-8"))
value = data.fetch(action_type, {})[bundle_id]
puts value if value
RUBY
}

run_new_window_action() {
  local bundle_id="$1"
  local strategy="$2"

  case "$strategy" in
    iterm2_new_window)
      osascript <<APPLESCRIPT >>"$LOG_FILE" 2>&1
tell application id "$bundle_id"
  create window with default profile
end tell
APPLESCRIPT
      ;;
    chrome_new_window)
      osascript <<APPLESCRIPT >>"$LOG_FILE" 2>&1
tell application id "$bundle_id"
  activate
  make new window
end tell
APPLESCRIPT
      ;;
    finder_new_window)
      osascript <<APPLESCRIPT >>"$LOG_FILE" 2>&1
tell application id "$bundle_id"
  activate
  make new Finder window
end tell
APPLESCRIPT
      ;;
    *)
      osascript <<APPLESCRIPT >>"$LOG_FILE" 2>&1
tell application id "$bundle_id"
  activate
end tell

delay 0.2

try
  tell application id "$bundle_id"
    reopen
  end tell
on error
  try
    tell application id "$bundle_id"
      make new window
    end tell
  on error
    tell application "System Events"
      keystroke "n" using command down
    end tell
  end try
end try
APPLESCRIPT
      ;;
  esac
}

log "input=$INPUT"

# __quit__ 접두사: 앱 종료
if [[ "$INPUT" == __quit__* ]]; then
  APP_NAME="${INPUT#__quit__}"
  BUNDLE_ID="$(get_bundle_id "$APP_NAME")"
  STRATEGY="$(get_app_action quit "$BUNDLE_ID")"
  log "quit app=$APP_NAME bundle=$BUNDLE_ID strategy=${STRATEGY:-default}"
  [ -n "$BUNDLE_ID" ] || exit 0
  osascript <<APPLESCRIPT >>"$LOG_FILE" 2>&1
tell application id "$BUNDLE_ID"
  quit
end tell
APPLESCRIPT
  exit 0
fi

# __new__ 접두사: 새 윈도우 열기
if [[ "$INPUT" == __new__* ]]; then
  APP_NAME="${INPUT#__new__}"
  BUNDLE_ID="$(get_bundle_id "$APP_NAME")"
  STRATEGY="$(get_app_action new "$BUNDLE_ID")"
  log "new app=$APP_NAME bundle=$BUNDLE_ID strategy=${STRATEGY:-default}"
  [ -n "$BUNDLE_ID" ] || exit 0
  run_new_window_action "$BUNDLE_ID" "${STRATEGY:-default}"
  exit 0
fi

# __hide__ 접두사: 앱 숨기기
if [[ "$INPUT" == __hide__* ]]; then
  APP_NAME="${INPUT#__hide__}"
  log "hide app=$APP_NAME"
  osascript -e "
    tell application \"System Events\"
      if exists process \"$APP_NAME\" then
        set visible of process \"$APP_NAME\" to false
      end if
    end tell
  " 2>/dev/null
  exit 0
fi

# 기본: 앱 활성화 (최소화 복원 + 윈도우 없으면 새 창)
APP_NAME="$INPUT"
log "activate app=$APP_NAME"
osascript -e "
  tell application \"System Events\"
    if not (exists process \"$APP_NAME\") then return
    set bundleID to bundle identifier of process \"$APP_NAME\"
    set winCount to count of windows of process \"$APP_NAME\"
  end tell

  if winCount is 0 then
    do shell script \"open -b \" & quoted form of bundleID
  else
    tell application id bundleID to activate
    tell application \"System Events\"
      tell process \"$APP_NAME\"
        repeat with w in windows
          try
            if value of attribute \"AXMinimized\" of w is true then
              set value of attribute \"AXMinimized\" of w to false
            end if
          end try
        end repeat
      end tell
    end tell
  end if
" 2>/dev/null
