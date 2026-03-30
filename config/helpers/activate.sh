#!/bin/bash
APP_NAME="$1"
/opt/homebrew/bin/hs -c "
local app = hs.application.get('$APP_NAME')
if app then
  local wins = app:allWindows()
  if #wins == 0 then
    -- 윈도우 없음 (닫기 버튼으로 닫은 경우): 번들ID로 새 윈도우 열기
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
