local colors = require("colors")
local app_icons = require("helpers.app_icons")

local MAX_DOCK_ITEMS = 30
local pool = {}
local sep_item = nil
local dock_app_names = {}
local dock_app_counts = {}
local focused_app = ""
local current_space = nil
local space_apps = {}
local popup_modes = {}
local MENU_WIDTH = 90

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
      click_script = "echo noop",
      background = {
        drawing = true,
        color = colors.transparent,
        corner_radius = 6,
        height = 26,
      },
    })

    local menu_idx = i
    item:subscribe("mouse.entered", function()
      item:set({ background = { color = colors.bg2 } })
    end)
    item:subscribe("mouse.exited", function()
      item:set({ background = { color = colors.transparent } })
    end)
    item:subscribe("mouse.clicked", function()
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
      sbar.exec("~/.config/sketchybar/helpers/activate.sh '" .. app_name .. "'")
      return
    end

    if env.BUTTON == "right" then
      -- 다른 팝업 먼저 모두 닫기
      close_all_popups()
      popup_modes[idx] = "menu"
      sbar.set("dock." .. idx .. ".tooltip", { label = { string = app_name } })
      sbar.set("dock." .. idx .. ".new", {
        drawing = true,
        click_script = "~/.config/sketchybar/helpers/activate.sh '__new__" .. app_name .. "'",
      })
      sbar.set("dock." .. idx .. ".hide", {
        drawing = true,
        click_script = "~/.config/sketchybar/helpers/activate.sh '__hide__" .. app_name .. "'",
      })
      sbar.set("dock." .. idx .. ".quit", {
        drawing = true,
        click_script = "~/.config/sketchybar/helpers/activate.sh '__quit__" .. app_name .. "'",
      })
      pool[idx]:set({ popup = { drawing = true } })
    end
  end)

  -- 외부 클릭으로 닫기
  pool[i]:subscribe("mouse.exited.global", function()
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

local function render_dock()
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
    if win_count > 0 then
      table.insert(active, { name = app_name, count = win_count })
    else
      table.insert(minimized, app_name)
    end
  end

  local index = 0

  -- 활성 앱
  for _, app in ipairs(active) do
    local app_name = app.name
    local icon = app_icons[app_name]
    local is_focused = (app_name == focused_app)

    local show_count = app.count > 1

    pool[index]:set({
      drawing = true,
      icon = {
        string = icon,
        font = { family = "sketchybar-app-font", style = "Regular", size = 32.0 },
        color = is_focused and colors.highlight or colors.white,
        padding_left = 8,
        padding_right = 8,
      },
      label = {
        drawing = show_count,
        string = show_count and tostring(app.count) or "",
        font = { family = "SF Pro", style = "Heavy", size = 9.0 },
        color = colors.white,
        width = show_count and 14 or 0,
        align = "center",
        padding_left = -20,
        padding_right = 0,
        y_offset = 14,
        background = {
          drawing = show_count,
          color = 0xffff3b30,
          corner_radius = 7,
          height = 14,
        },
      },
      background = {
        color = is_focused and colors.bg2 or colors.transparent,
      },
    })
    dock_app_names[index] = app_name
    dock_app_counts[index] = app.count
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
      label = { drawing = false },
      background = {
        color = is_focused and colors.bg2 or colors.transparent,
      },
    })
    dock_app_names[index] = app_name
    dock_app_counts[index] = 0
    index = index + 1
  end

  -- 나머지 풀 아이템 숨기기
  for i = index, MAX_DOCK_ITEMS - 1 do
    pool[i]:set({ drawing = false })
  end

  sbar.end_config()
end

-- 앱이 실행 중이지만 보이는 윈도우가 없는지 확인 (최소화 판별)
local function is_running_no_visible(app_name)
  local cmd = "/opt/homebrew/bin/hs -c \"local app = hs.application.get('" .. app_name .. "'); if not app then return 'quit' end; if #app:visibleWindows() == 0 then return 'hidden' end; return 'visible'\""
  local handle = io.popen(cmd)
  if not handle then return "quit" end
  local result = handle:read("*a"):gsub("%s+", "")
  handle:close()
  return result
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
  -- 기존 앱 중 사라진 것: 실행 중이지만 보이는 윈도우 없으면 최소화 (유지)
  for app_name, _ in pairs(space_apps[space]) do
    if not merged[app_name] then
      local state = is_running_no_visible(app_name)
      if state == "hidden" then
        merged[app_name] = 0  -- 최소화 상태
      end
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
    local f = io.open("/tmp/sketchybar_click.log", "a")
    if f then
      f:write(os.date("%H:%M:%S") .. " space_change: " .. tostring(current_space) .. " -> " .. tostring(new_space) .. "\n")
      f:close()
    end
    current_space = new_space
    render_dock()
  end
end

local function on_front_app_switched(env)
  focused_app = env.INFO or ""
  local f = io.open("/tmp/sketchybar_click.log", "a")
  if f then
    f:write(os.date("%H:%M:%S") .. " front_app: " .. focused_app .. "\n")
    f:close()
  end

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

-- Space 번호 표시
local space_num = sbar.add("item", "space_num", {
  position = "left",
  icon = {
    string = "?",
    font = { family = "SF Pro", style = "Bold", size = 14.0 },
    color = colors.white,
    padding_left = 10,
    padding_right = 10,
  },
  label = { drawing = false },
  background = {
    drawing = true,
    color = colors.bg1,
    corner_radius = 8,
    height = 28,
  },
})

local space_watcher = sbar.add("item", "space_watcher", {
  drawing = false,
})

space_watcher:subscribe("space_windows_change", on_space_windows_change)
space_watcher:subscribe("space_change", function(env)
  on_space_change(env)
  if current_space then
    space_num:set({ icon = { string = tostring(current_space) } })
  end
end)
space_watcher:subscribe("front_app_switched", on_front_app_switched)
