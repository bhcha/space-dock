local colors = require("colors")
local app_icons = require("helpers.app_icons")
local ignored_apps = require("ignored_apps")
local space_labels = require("space_labels")
local MAX_DOCK_ITEMS = 30
local STATE_FILE = (os.getenv("HOME") or "") .. "/.config/sketchybar/.space_dock_state.json"
local pool = {}
local sep_item = nil
local dock_app_names = {}
local dock_app_counts = {}
local focused_app = ""
local current_space = nil
local space_apps = {}
local space_app_totals = {}
local space_versions = {}
local popup_modes = {}
local pending_window_counts = {}
local pending_process_checks = {}
local MENU_WIDTH = 120
local render_dock

local function any_menu_open()
  for i = 0, MAX_DOCK_ITEMS - 1 do
    if popup_modes[i] == "menu" then
      return true
    end
  end
  return false
end

local function shell_escape(s)
  return s:gsub("'", "'\\''")
end

local function json_escape(s)
  return s:gsub("\\", "\\\\")
    :gsub('"', '\\"')
    :gsub("\n", "\\n")
    :gsub("\r", "\\r")
    :gsub("\t", "\\t")
end

local function applescript_escape(s)
  return s:gsub("\\", "\\\\"):gsub('"', '\\"')
end

local function count_windows_command(app_name)
  local script = 'tell application "System Events" to count windows of process "' ..
    applescript_escape(app_name) .. '"'
  return "osascript -e '" .. shell_escape(script) .. "' 2>/dev/null"
end

local function process_exists_command(app_name)
  local script = 'tell application "System Events" to exists process "' ..
    applescript_escape(app_name) .. '"'
  return "osascript -e '" .. shell_escape(script) .. "' 2>/dev/null"
end

local function ensure_space_tables(space)
  if not space then return end
  space_apps[space] = space_apps[space] or {}
  space_app_totals[space] = space_app_totals[space] or {}
  space_versions[space] = space_versions[space] or 0
end

local function cached_window_count(space, app_name, visible_count)
  if not space or not app_name then
    return visible_count or 0
  end
  ensure_space_tables(space)
  local total = math.max(space_app_totals[space][app_name] or 0, visible_count or 0)
  space_app_totals[space][app_name] = total
  return total
end

local function bump_space_version(space)
  ensure_space_tables(space)
  space_versions[space] = (space_versions[space] or 0) + 1
  return space_versions[space]
end

local function current_space_version(space)
  ensure_space_tables(space)
  return space_versions[space]
end

local function icon_color_for_app(app_name)
  local is_focused = (app_name == focused_app)
  local visible_count = current_space and space_apps[current_space] and space_apps[current_space][app_name] or nil

  if is_focused then
    return colors.highlight
  end
  if visible_count and visible_count > 0 then
    return colors.white
  end
  return colors.grey
end

local function write_state_file()
  local file = io.open(STATE_FILE, "w")
  if not file then return end

  local apps = {}
  local current_apps = current_space and space_apps[current_space] or nil
  if current_apps then
    for app_name, _ in pairs(current_apps) do
      if not ignored_apps[app_name] then
        table.insert(apps, app_name)
      end
    end
    table.sort(apps)
  end

  file:write('{"current_space":')
  if current_space then
    file:write(tostring(current_space))
  else
    file:write("null")
  end
  file:write(',"apps":[')
  for i, app_name in ipairs(apps) do
    if i > 1 then
      file:write(",")
    end
    file:write('"' .. json_escape(app_name) .. '"')
  end
  file:write("]}\n")
  file:close()
end

local function remove_app_from_current_space(app_name)
  if not current_space or not app_name then return end
  local apps = space_apps[current_space]
  if not apps or apps[app_name] == nil then return end

  apps[app_name] = nil
  if space_app_totals[current_space] then
    space_app_totals[current_space][app_name] = nil
  end
  if focused_app == app_name then
    focused_app = ""
  end
  write_state_file()
  render_dock()
end

local function refresh_process_window_count(space, app_name, fallback_count)
  if not space or not app_name or ignored_apps[app_name] then return end

  ensure_space_tables(space)
  local version = current_space_version(space)

  local key = tostring(space) .. ":" .. app_name
  if pending_window_counts[key] then return end
  pending_window_counts[key] = true

  sbar.exec(count_windows_command(app_name), function(result, exit_code)
    pending_window_counts[key] = nil
    if exit_code ~= 0 then return end
    if current_space_version(space) ~= version then return end

    local count = tonumber((result or ""):gsub("%s+", "")) or 0
    local total = math.max(count, fallback_count or 0)
    local previous = space_app_totals[space] and space_app_totals[space][app_name] or 0

    ensure_space_tables(space)
    if total > 0 then
      space_app_totals[space][app_name] = total
    elseif not (space_apps[space] and space_apps[space][app_name] ~= nil) then
      space_app_totals[space][app_name] = nil
    end

    if total ~= previous and space == current_space and render_dock then
      render_dock()
    end
  end)
end

local function verify_process_still_running(space, app_name)
  if not space or not app_name or ignored_apps[app_name] then return end

  ensure_space_tables(space)
  local version = current_space_version(space)
  local key = tostring(space) .. ":" .. app_name
  if pending_process_checks[key] then return end
  pending_process_checks[key] = true

  sbar.exec(process_exists_command(app_name), function(result, exit_code)
    pending_process_checks[key] = nil
    if current_space_version(space) ~= version then return end

    local running = exit_code == 0 and (result or ""):gsub("%s+", "") == "true"
    local apps = space_apps[space]
    if not apps then return end

    if running then
      if apps[app_name] == nil then
        apps[app_name] = 0
        if space == current_space and render_dock then
          write_state_file()
          render_dock()
        end
      end
      return
    end

    apps[app_name] = nil
    if space_app_totals[space] then
      space_app_totals[space][app_name] = nil
    end
    if space == current_space and render_dock then
      write_state_file()
      render_dock()
    end
  end)
end

-- 모든 팝업 닫기 + 아이콘 크기 복원
local function close_all_popups()
  sbar.begin_config()
  for i = 0, MAX_DOCK_ITEMS - 1 do
    if pool[i] then
      pool[i]:set({
        popup = { drawing = false },
        icon = { font = { size = 32.0 } },
      })
      popup_modes[i] = "tooltip"
    end
  end
  sbar.end_config()
end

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
    popup = {
      align = "center",
      height = 30,
      background = {
        drawing = true,
        color = colors.bg1,
        corner_radius = 10,
        border_color = colors.bg2,
        border_width = 1,
      },
    },
  })

  -- popup 자식: 툴팁 (항상 첫 번째)
  sbar.add("item", "dock." .. i .. ".tooltip", {
    position = "popup.dock." .. i,
    icon = { drawing = false },
    label = {
      string = "",
      font = { family = "SF Pro", style = "Bold", size = 12.0 },
      color = colors.white,
      padding_left = 12,
      padding_right = 12,
    },
    width = MENU_WIDTH,
    background = { drawing = false },
  })

  -- 메뉴 항목 공통 스타일
  local menu_items = { "new", "hide", "quit" }
  local menu_labels = { new = "새 윈도우", hide = "숨기기", quit = "종료" }
  local menu_label_colors = { new = colors.white, hide = colors.white, quit = 0xffcc6666 }
  local menu_prefixes = { new = "__new__", hide = "__hide__", quit = "__quit__" }

  for _, key in ipairs(menu_items) do
    local item = sbar.add("item", "dock." .. i .. "." .. key, {
      position = "popup.dock." .. i,
      drawing = false,
      icon = { drawing = false },
      label = {
        string = menu_labels[key],
        font = { family = "SF Pro", style = "Regular", size = 12.0 },
        color = menu_label_colors[key],
        padding_left = 12,
        padding_right = 12,
      },
      width = MENU_WIDTH,
      background = {
        drawing = true,
        color = colors.transparent,
        corner_radius = 6,
        height = 26,
      },
    })

    local menu_idx = i
    local prefix = menu_prefixes[key]
    item:subscribe("mouse.entered", function()
      item:set({ background = { color = colors.bg2 } })
    end)
    item:subscribe("mouse.exited", function()
      item:set({ background = { color = colors.transparent } })
    end)
    item:subscribe("mouse.clicked", function()
      local app_name = dock_app_names[menu_idx]
      local f = io.open("/tmp/sketchybar_click.log", "a")
      if f then
        f:write(os.date("%H:%M:%S") .. " menu action=" .. key .. " app=" .. tostring(app_name) .. "\n")
        f:close()
      end
      if app_name then
        if key == "quit" then
          remove_app_from_current_space(app_name)
        end
        sbar.exec("~/.config/sketchybar/helpers/activate.sh '" .. shell_escape(prefix .. app_name) .. "'", function(result, exit_code)
          local log = io.open("/tmp/sketchybar_click.log", "a")
          if log then
            log:write(os.date("%H:%M:%S") .. " menu result action=" .. key .. " app=" .. tostring(app_name) .. " exit=" .. tostring(exit_code) .. " result=" .. tostring(result) .. "\n")
            log:close()
          end
        end)
      end
      close_all_popups()
    end)
  end

  local idx = i
  popup_modes[i] = "tooltip"

  -- 호버: 툴팁 + 확대
  pool[i]:subscribe("mouse.entered", function()
    local app_name = dock_app_names[idx]
    if not app_name then return end
    if popup_modes[idx] == "menu" then return end
    popup_modes[idx] = "tooltip"
    local count = dock_app_counts[idx] or 0
    local tooltip_text = app_name
    if count > 1 then
      tooltip_text = app_name .. " (" .. count .. ")"
    end
    sbar.set("dock." .. idx .. ".tooltip", { label = { string = tooltip_text } })
    sbar.set("dock." .. idx .. ".new", { drawing = false })
    sbar.set("dock." .. idx .. ".hide", { drawing = false })
    sbar.set("dock." .. idx .. ".quit", { drawing = false })
    pool[idx]:set({ popup = { drawing = true } })
    sbar.animate("tanh", 10, function()
      pool[idx]:set({ icon = { font = { size = 42.0 } } })
    end)
  end)

  pool[i]:subscribe("mouse.exited", function()
    if popup_modes[idx] == "menu" then return end
    pool[idx]:set({ popup = { drawing = false } })
    sbar.animate("tanh", 10, function()
      pool[idx]:set({ icon = { font = { size = 32.0 } } })
    end)
  end)

  -- 클릭: 좌=활성화, 우=메뉴
  pool[i]:subscribe("mouse.clicked", function(env)
    local app_name = dock_app_names[idx]
    local f = io.open("/tmp/sketchybar_click.log", "a")
    if f then
      f:write(os.date("%H:%M:%S") .. " clicked idx=" .. idx .. " button=" .. tostring(env.BUTTON) .. " app=" .. tostring(app_name) .. " space=" .. tostring(current_space) .. "\n")
      f:close()
    end
    if not app_name then return end

    if env.BUTTON == "left" then
      close_all_popups()
      sbar.exec("~/.config/sketchybar/helpers/activate.sh '" .. shell_escape(app_name) .. "'")
      return
    end

    if env.BUTTON == "right" then
      -- 다른 팝업 먼저 모두 닫기
      close_all_popups()
      popup_modes[idx] = "menu"
      sbar.set("dock." .. idx .. ".tooltip", { label = { string = app_name } })
      sbar.set("dock." .. idx .. ".new", { drawing = true })
      sbar.set("dock." .. idx .. ".hide", { drawing = true })
      sbar.set("dock." .. idx .. ".quit", { drawing = true })
      pool[idx]:set({ popup = { drawing = true } })
    end
  end)

  -- 외부 클릭으로 닫기 (메뉴 모드일 때는 유지 — 다른 이벤트에서 닫음)
  pool[i]:subscribe("mouse.exited.global", function()
    if popup_modes[idx] == "menu" then return end
    popup_modes[idx] = "tooltip"
    pool[idx]:set({ popup = { drawing = false } })
    sbar.animate("tanh", 10, function()
      pool[idx]:set({ icon = { font = { size = 32.0 } } })
    end)
  end)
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

render_dock = function()
  sbar.begin_config()

  local apps = current_space and space_apps[current_space]
  dock_app_names = {}
  dock_app_counts = {}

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
    if not ignored_apps[app_name] and win_count > 0 then
      table.insert(active, { name = app_name, count = win_count })
    elseif not ignored_apps[app_name] then
      table.insert(minimized, app_name)
    end
  end

  local index = 0

  -- 활성 앱
  for _, app in ipairs(active) do
    local app_name = app.name
    local icon = app_icons[app_name]
    local total_count = cached_window_count(current_space, app_name, app.count)

    pool[index]:set({
      drawing = true,
      icon = {
        string = icon,
        font = { family = "sketchybar-app-font", style = "Regular", size = 32.0 },
        color = icon_color_for_app(app_name),
        padding_left = 8,
        padding_right = 8,
      },
      label = { drawing = false },
      background = {
        color = is_focused and colors.bg2 or colors.transparent,
      },
    })
    dock_app_names[index] = app_name
    dock_app_counts[index] = total_count
    refresh_process_window_count(current_space, app_name, total_count)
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
    local total_count = cached_window_count(current_space, app_name, 0)

    pool[index]:set({
      drawing = true,
      icon = {
        string = icon,
        color = icon_color_for_app(app_name),
      },
      label = { drawing = false },
      background = {
        color = is_focused and colors.bg2 or colors.transparent,
      },
    })
    dock_app_names[index] = app_name
    dock_app_counts[index] = total_count
    refresh_process_window_count(current_space, app_name, total_count)
    index = index + 1
  end

  -- 나머지 풀 아이템 숨기기
  for i = index, MAX_DOCK_ITEMS - 1 do
    pool[i]:set({ drawing = false })
  end

  sbar.end_config()
end

local function on_space_windows_change(env)
  if not (env.INFO and env.INFO.space and env.INFO.apps) then return end

  local space = env.INFO.space
  local new_apps = env.INFO.apps

  ensure_space_tables(space)
  bump_space_version(space)

  local merged = {}
  for app_name, count in pairs(new_apps) do
    if not ignored_apps[app_name] then
      merged[app_name] = count
      space_app_totals[space][app_name] = math.max(space_app_totals[space][app_name] or 0, count)
      refresh_process_window_count(space, app_name, count)
    end
  end

  -- 사라진 앱은 우선 숨김/최소화로 간주하고 비동기로 실제 종료 여부만 확인한다.
  for app_name, _ in pairs(space_apps[space]) do
    if not ignored_apps[app_name] and merged[app_name] == nil then
      merged[app_name] = 0
      verify_process_still_running(space, app_name)
      refresh_process_window_count(space, app_name, space_app_totals[space][app_name] or 0)
    end
  end

  space_apps[space] = merged

  if space == current_space then
    write_state_file()
    render_dock()
  end
end

-- space_change INFO: { "display-1" = 3, "display-2" = 4 }
local function on_space_change(env)
  if not env.INFO then return end

  local new_space = env.INFO["display-1"]
  if not new_space or new_space == current_space then return end

  local f = io.open("/tmp/sketchybar_click.log", "a")
  if f then
    f:write(os.date("%H:%M:%S") .. " space_change: " .. tostring(current_space) .. " -> " .. tostring(new_space) .. "\n")
    f:close()
  end

  current_space = new_space
  write_state_file()
  render_dock()
end

local function on_front_app_switched(env)
  focused_app = env.INFO or ""
  if ignored_apps[focused_app] then
    return
  end
  local f = io.open("/tmp/sketchybar_click.log", "a")
  if f then
    f:write(os.date("%H:%M:%S") .. " front_app: " .. focused_app .. "\n")
    f:close()
  end

  close_all_popups()
  sbar.begin_config()
  for i, app_name in pairs(dock_app_names) do
    pool[i]:set({
      icon = { color = icon_color_for_app(app_name) },
      background = { color = (app_name == focused_app) and colors.bg2 or colors.transparent },
    })
  end
  sbar.end_config()
end

local function edit_space_label()
  if not current_space then return end
  local current_label = space_labels[current_space] or ""
  sbar.exec(
    "~/.config/sketchybar/helpers/set_space_label.sh " ..
    tostring(current_space) .. " '" .. shell_escape(current_label) .. "'"
  )
end

-- Space 번호 + 라벨 표시
local space_num = sbar.add("item", "space_num", {
  position = "left",
  padding_left = 4,
  padding_right = 0,
  icon = {
    string = "?",
    font = { family = "SF Pro", style = "Bold", size = 14.0 },
    color = colors.white,
    padding_left = 7,
    padding_right = 7,
    background = {
      drawing = true,
      color = 0xff2f333d,
      corner_radius = 5,
      height = 18,
    },
  },
  label = {
    string = "",
    font = { family = "SF Pro", style = "Medium", size = 12.0 },
    color = colors.white,
    padding_left = 7,
    padding_right = 10,
  },
})

space_num:subscribe("mouse.clicked", edit_space_label)

sbar.exec("sketchybar --add bracket space_badge space_num")
sbar.exec(
  "sketchybar --set space_badge " ..
  "background.color=0xff363944 " ..
  "background.corner_radius=9 " ..
  "background.height=28 " ..
  "background.border_width=0"
)

local space_watcher = sbar.add("item", "space_watcher", {
  drawing = false,
})
local popup_close_event = sbar.add("event", "popup_close")

space_watcher:subscribe("space_windows_change", on_space_windows_change)
space_watcher:subscribe("space_change", function(env)
  on_space_change(env)
  if current_space then
    local current_label = space_labels[current_space] or "Untitled"
    space_num:set({
      drawing = true,
      icon = { string = tostring(current_space) },
      label = { string = current_label },
    })
  else
    space_num:set({
      drawing = false,
      icon = { string = "?" },
      label = { string = "" },
    })
  end
end)
space_watcher:subscribe("front_app_switched", on_front_app_switched)
space_watcher:subscribe("popup_close", function()
  if not any_menu_open() then return end
  close_all_popups()
end)
