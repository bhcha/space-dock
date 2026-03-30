local colors = require("colors")
local app_icons = require("helpers.app_icons")

local dock_items = {}
local focused_app = ""
local current_space = nil
local space_apps = {}

local function render_dock()
  for _, item in pairs(dock_items) do
    sbar.remove(item)
  end
  dock_items = {}

  local apps = current_space and space_apps[current_space]
  if not apps then return end

  local index = 0
  for app_name, _ in pairs(apps) do
    local icon = app_icons[app_name]
    local is_focused = (app_name == focused_app)

    local item = sbar.add("item", "dock." .. index, {
      position = "center",
      padding_left = 4,
      padding_right = 4,
      icon = {
        string = icon,
        font = { family = "sketchybar-app-font", style = "Regular", size = 32.0 },
        color = is_focused and colors.highlight or colors.white,
        padding_left = 8,
        padding_right = 8,
      },
      label = { drawing = false },
      background = {
        drawing = true,
        color = is_focused and colors.bg2 or colors.transparent,
        corner_radius = 8,
        height = 40,
      },
      click_script = "~/.config/sketchybar/helpers/activate.sh '" .. app_name .. "'",
    })

    dock_items[app_name] = item
    index = index + 1
  end
end

local function on_space_windows_change(env)
  if not (env.INFO and env.INFO.space and env.INFO.apps) then return end

  local space = env.INFO.space
  space_apps[space] = env.INFO.apps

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

  for app_name, item in pairs(dock_items) do
    local is_focused = (app_name == focused_app)
    item:set({
      icon = { color = is_focused and colors.highlight or colors.white },
      background = { color = is_focused and colors.bg2 or colors.transparent },
    })
  end
end

local space_watcher = sbar.add("item", "space_watcher", {
  drawing = false,
})

space_watcher:subscribe("space_windows_change", on_space_windows_change)
space_watcher:subscribe("space_change", on_space_change)
space_watcher:subscribe("front_app_switched", on_front_app_switched)
