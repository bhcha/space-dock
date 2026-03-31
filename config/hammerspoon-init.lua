-- Space Dock: 하단 SketchyBar 영역을 고려한 윈도우 관리
require("hs.ipc")
hs.window.animationDuration = 0

local BOTTOM_GAP = 48
local BAR_HEIGHT = 48
local POPUP_SAFE_HEIGHT = 120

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

local function isInBottomBarRegion(point)
  local screen = hs.mouse.getCurrentScreen()
  if not screen then return false end

  local frame = screen:fullFrame()
  local threshold = frame.y + frame.h - (BAR_HEIGHT + POPUP_SAFE_HEIGHT)
  return point.y >= threshold
end

local function triggerPopupClose()
  hs.task.new("/bin/sh", nil, {
    "-lc",
    "sketchybar --trigger popup_close >/dev/null 2>&1",
  }):start()
end

local popupCloser = hs.eventtap.new({
  hs.eventtap.event.types.leftMouseUp,
  hs.eventtap.event.types.rightMouseUp,
}, function(event)
  local point = event:location()
  if isInBottomBarRegion(point) then
    return false
  end

  hs.timer.doAfter(0.05, triggerPopupClose)
  return false
end)

popupCloser:start()

local popupWindowFilter = hs.window.filter.new():setDefaultFilter()
popupWindowFilter:subscribe(hs.window.filter.windowFocused, function()
  hs.timer.doAfter(0.05, triggerPopupClose)
end)

local popupAppWatcher = hs.application.watcher.new(function(_, eventType)
  if eventType == hs.application.watcher.activated then
    hs.timer.doAfter(0.05, triggerPopupClose)
  end
end)

popupAppWatcher:start()
