local colors = require("colors")
local app_icons = require("helpers.app_icons")

local MAX_DOCK_ITEMS = 30
local pool = {}
local sep_item = nil
local dock_app_names = {}
local focused_app = ""
local current_space = nil
local space_apps = {}

-- 아이템 풀 초기화 (한번만 생성, 이후 drawing on/off로 제어)
for i = 0, MAX_DOCK_ITEMS - 1 do
  pool[i] = sbar.add("item", "dock." .. i, {
    position = "center",
    drawing = false,
    padding_left = 4,
    padding_right = 4,
    icon = {
      font = { family = "sketchybar-app-font", style = "Regular", size = 32.0 },
      padding_left = 8,
      padding_right = 8,
    },
    label = { drawing = false },
    background = {
      drawing = true,
      corner_radius = 8,
      height = 40,
    },
  })
end

sep_item = sbar.add("item", "dock.sep", {
  position = "center",
  drawing = false,
  padding_left = 4,
  padding_right = 4,
  icon = {
    string = "│",
    font = { family = "Helvetica", style = "Regular", size = 24.0 },
    color = colors.grey,
    padding_left = 2,
    padding_right = 2,
  },
  label = { drawing = false },
})

local function render_dock()
  sbar.begin_config()

  local apps = current_space and space_apps[current_space]
  dock_app_names = {}

  if not apps then
    -- 모든 풀 아이템 숨기기
    for i = 0, MAX_DOCK_ITEMS - 1 do
      pool[i]:set({ drawing = false })
    end
    sep_item:set({ drawing = false })
    sbar.end_config()
    return
  end

  local active = {}
  local minimized = {}
  for app_name, win_count in pairs(apps) do
    if win_count > 0 then
      table.insert(active, app_name)
    else
      table.insert(minimized, app_name)
    end
  end

  local index = 0

  -- 활성 앱
  for _, app_name in ipairs(active) do
    local icon = app_icons[app_name]
    local is_focused = (app_name == focused_app)

    pool[index]:set({
      drawing = true,
      icon = {
        string = icon,
        color = is_focused and colors.highlight or colors.white,
      },
      background = {
        color = is_focused and colors.bg2 or colors.transparent,
      },
      click_script = "~/.config/sketchybar/helpers/activate.sh '" .. app_name .. "'",
    })
    dock_app_names[index] = app_name
    index = index + 1
  end

  -- 구분선
  if #minimized > 0 and #active > 0 then
    sep_item:set({ drawing = true })
  else
    sep_item:set({ drawing = false })
  end

  -- 최소화 앱
  for _, app_name in ipairs(minimized) do
    local icon = app_icons[app_name]
    local is_focused = (app_name == focused_app)

    pool[index]:set({
      drawing = true,
      icon = {
        string = icon,
        color = is_focused and colors.highlight or colors.grey,
      },
      background = {
        color = is_focused and colors.bg2 or colors.transparent,
      },
      click_script = "~/.config/sketchybar/helpers/activate.sh '" .. app_name .. "'",
    })
    dock_app_names[index] = app_name
    index = index + 1
  end

  -- 나머지 풀 아이템 숨기기
  for i = index, MAX_DOCK_ITEMS - 1 do
    pool[i]:set({ drawing = false })
  end

  sbar.end_config()
end

local function is_app_running(app_name)
  local cmd = '/opt/homebrew/bin/hs -c "return hs.application.get(\'' .. app_name .. '\') ~= nil and \'yes\' or \'no\'"'
  local handle = io.popen(cmd)
  if not handle then return false end
  local result = handle:read("*a"):gsub("%s+", "")
  handle:close()
  return result == "yes"
end

local function on_space_windows_change(env)
  if not (env.INFO and env.INFO.space and env.INFO.apps) then return end

  local space = env.INFO.space
  local new_apps = env.INFO.apps

  if not space_apps[space] then
    space_apps[space] = {}
  end

  local merged = {}
  for app_name, count in pairs(new_apps) do
    merged[app_name] = count
  end
  for app_name, _ in pairs(space_apps[space]) do
    if not merged[app_name] and is_app_running(app_name) then
      merged[app_name] = 0
    end
  end

  space_apps[space] = merged

  if space == current_space then
    render_dock()
  end
end

-- space_change INFO: { "display-1" = 3, "display-2" = 4 }
local function on_space_change(env)
  if not env.INFO then return end

  local new_space = env.INFO["display-1"]
  if new_space then
    current_space = new_space
    render_dock()
  end
end

local function on_front_app_switched(env)
  focused_app = env.INFO or ""

  sbar.begin_config()
  for i, app_name in pairs(dock_app_names) do
    local is_focused = (app_name == focused_app)
    pool[i]:set({
      icon = { color = is_focused and colors.highlight or colors.white },
      background = { color = is_focused and colors.bg2 or colors.transparent },
    })
  end
  sbar.end_config()
end

local space_watcher = sbar.add("item", "space_watcher", {
  drawing = false,
})

space_watcher:subscribe("space_windows_change", on_space_windows_change)
space_watcher:subscribe("space_change", on_space_change)
space_watcher:subscribe("front_app_switched", on_front_app_switched)
