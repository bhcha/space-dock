-- Space Dock: 하단 SketchyBar 영역을 고려한 윈도우 관리
require("hs.ipc")
hs.window.animationDuration = 0

local BOTTOM_GAP = 48

local function usableFrame()
  local win = hs.window.focusedWindow()
  if not win then return nil, nil end
  local screen = win:screen()
  local f = screen:frame()
  f.h = f.h - BOTTOM_GAP
  return win, f
end

-- ctrl+alt+← : 왼쪽 절반
hs.hotkey.bind({"ctrl", "alt"}, "left", function()
  local win, f = usableFrame()
  if not win then return end
  win:setFrame({ x = f.x, y = f.y, w = f.w / 2, h = f.h })
end)

-- ctrl+alt+→ : 오른쪽 절반
hs.hotkey.bind({"ctrl", "alt"}, "right", function()
  local win, f = usableFrame()
  if not win then return end
  win:setFrame({ x = f.x + f.w / 2, y = f.y, w = f.w / 2, h = f.h })
end)

-- ctrl+alt+↑ : 최대화
hs.hotkey.bind({"ctrl", "alt"}, "up", function()
  local win, f = usableFrame()
  if not win then return end
  win:setFrame(f)
end)
