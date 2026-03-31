#!/bin/bash
INPUT="$1"

# hs 바이너리 경로 탐색
HS_BIN="$(command -v hs 2>/dev/null)" || HS_BIN=""
if [ -z "$HS_BIN" ]; then
  for p in /opt/homebrew/bin/hs /usr/local/bin/hs; do
    [ -x "$p" ] && HS_BIN="$p" && break
  done
fi
if [ -z "$HS_BIN" ]; then
  echo "hs not found" >&2
  exit 1
fi

# __quit__ 접두사: 앱 종료
if [[ "$INPUT" == __quit__* ]]; then
  APP_NAME="${INPUT#__quit__}"
  "$HS_BIN" -c "
    local app = hs.application.get('$APP_NAME')
    if app then app:kill() end
  "
  exit 0
fi

# __new__ 접두사: 새 윈도우 열기
if [[ "$INPUT" == __new__* ]]; then
  APP_NAME="${INPUT#__new__}"
  "$HS_BIN" -c "
    local app = hs.application.get('$APP_NAME')
    if app then
      app:activate()
      -- Cmd+N으로 새 윈도우 열기 (대부분의 앱에서 동작)
      hs.eventtap.keyStroke({'cmd'}, 'n')
    end
  "
  exit 0
fi

# __hide__ 접두사: 앱 숨기기
if [[ "$INPUT" == __hide__* ]]; then
  APP_NAME="${INPUT#__hide__}"
  "$HS_BIN" -c "
    local app = hs.application.get('$APP_NAME')
    if app then app:hide() end
  "
  exit 0
fi

# 기본: 앱 활성화 (현재 Space의 윈도우만)
APP_NAME="$INPUT"
"$HS_BIN" -c "
local app = hs.application.get('$APP_NAME')
if app then
  local allWins = app:allWindows()
  if #allWins == 0 then
    local bid = app:bundleID()
    if bid then hs.execute('open -b ' .. bid) end
  else
    -- 현재 화면의 윈도우만 찾아서 활성화
    local currentScreen = hs.screen.mainScreen()
    local focused = false
    for _, w in ipairs(allWins) do
      if w:isMinimized() then
        w:unminimize()
        focused = true
      elseif w:screen() == currentScreen then
        w:focus()
        focused = true
      end
    end
    if not focused then
      app:activate()
    end
  end
end
"
