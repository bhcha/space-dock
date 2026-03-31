#!/bin/bash
INPUT="$1"

# __quit__ 접두사: 앱 종료
if [[ "$INPUT" == __quit__* ]]; then
  APP_NAME="${INPUT#__quit__}"
  /opt/homebrew/bin/hs -c "
    local app = hs.application.get('$APP_NAME')
    if app then app:kill() end
  "
  exit 0
fi

# __new__ 접두사: 새 윈도우 열기
if [[ "$INPUT" == __new__* ]]; then
  APP_NAME="${INPUT#__new__}"
  /opt/homebrew/bin/hs -c "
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
  /opt/homebrew/bin/hs -c "
    local app = hs.application.get('$APP_NAME')
    if app then app:hide() end
  "
  exit 0
fi

# 기본: 앱 활성화 (현재 Space의 윈도우만)
APP_NAME="$INPUT"
/opt/homebrew/bin/hs -c "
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
