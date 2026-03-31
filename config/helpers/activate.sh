#!/bin/bash
set -euo pipefail
INPUT="$1"

# __quit__ 접두사: 앱 종료
if [[ "$INPUT" == __quit__* ]]; then
  APP_NAME="${INPUT#__quit__}"
  osascript -e "
    tell application \"System Events\"
      if exists process \"$APP_NAME\" then
        set bundleID to bundle identifier of process \"$APP_NAME\"
        tell application id bundleID to quit
      end if
    end tell
  " 2>/dev/null
  exit 0
fi

# __new__ 접두사: 새 윈도우 열기
if [[ "$INPUT" == __new__* ]]; then
  APP_NAME="${INPUT#__new__}"
  hs -c "
    local app_name = ...
    local app = hs.application.get(app_name)
    if app then
      app:activate()
      hs.eventtap.keyStroke({'cmd'}, 'n')
    end
  " -- "$APP_NAME" 2>/dev/null
  exit 0
fi

# __hide__ 접두사: 앱 숨기기
if [[ "$INPUT" == __hide__* ]]; then
  APP_NAME="${INPUT#__hide__}"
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
