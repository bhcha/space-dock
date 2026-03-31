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

# __hide__ 접두사: 앱 숨기기
if [[ "$INPUT" == __hide__* ]]; then
  APP_NAME="${INPUT#__hide__}"
  /opt/homebrew/bin/hs -c "
    local app = hs.application.get('$APP_NAME')
    if app then app:hide() end
  "
  exit 0
fi

# 기본: 앱 활성화
APP_NAME="$INPUT"
/opt/homebrew/bin/hs -c "
local app = hs.application.get('$APP_NAME')
if app then
  local wins = app:allWindows()
  if #wins == 0 then
    local bid = app:bundleID()
    if bid then hs.execute('open -b ' .. bid) end
  else
    for _, w in ipairs(wins) do
      if w:isMinimized() then w:unminimize() end
    end
    app:activate()
  end
end
"
