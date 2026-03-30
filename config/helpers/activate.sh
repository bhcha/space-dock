#!/bin/bash
APP_NAME="$1"
/opt/homebrew/bin/hs -c "
local app = hs.application.get('$APP_NAME')
if app then
  for _, w in ipairs(app:allWindows()) do
    if w:isMinimized() then w:unminimize() end
  end
  app:activate()
end
"
