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
    popup = {
      align = "center",
      height = 24,
    },
  })

  -- popup 자식: 툴팁 + 우클릭 메뉴 항목
  sbar.add("item", "dock." .. i .. ".tooltip", {
    position = "popup.dock." .. i,
    icon = { drawing = false },
    label = {
      string = "",
      font = { family = "SF Pro", style = "Regular", size = 12.0 },
      color = colors.white,
      padding_left = 8,
      padding_right = 8,
    },
    background = {
      drawing = true,
      color = colors.bg1,
      corner_radius = 6,
      height = 24,
    },
  })

  local quit_item = sbar.add("item", "dock." .. i .. ".quit", {
    position = "popup.dock." .. i,
    drawing = false,
    icon = { drawing = false },
    label = {
      string = "종료",
      font = { family = "SF Pro", style = "Regular", size = 12.0 },
      color = colors.white,
      padding_left = 8,
      padding_right = 8,
    },
    background = {
      drawing = true,
      color = 0xffcc6666,
      corner_radius = 6,
      height = 24,
    },
  })

  sbar.add("item", "dock." .. i .. ".new", {
    position = "popup.dock." .. i,
    drawing = false,
    icon = { drawing = false },
    label = {
      string = "새 윈도우",
      font = { family = "SF Pro", style = "Regular", size = 12.0 },
      color = colors.white,
      padding_left = 8,
      padding_right = 8,
    },
    background = {
      drawing = true,
      color = colors.bg2,
      corner_radius = 6,
      height = 24,
    },
  })

  local hide_item = sbar.add("item", "dock." .. i .. ".hide", {
    position = "popup.dock." .. i,
    drawing = false,
    icon = { drawing = false },
    label = {
      string = "숨기기",
      font = { family = "SF Pro", style = "Regular", size = 12.0 },
      color = colors.white,
      padding_left = 8,
      padding_right = 8,
    },
    background = {
      drawing = true,
      color = colors.bg2,
      corner_radius = 6,
      height = 24,
    },
  })

  local idx = i
  local popup_mode = "tooltip" -- "tooltip" or "menu"

  -- 호버 이벤트: 툴팁 표시 + 아이콘 확대
  pool[i]:subscribe("mouse.entered", function()
    local app_name = dock_app_names[idx]
    if not app_name then return end
    if popup_mode == "menu" then return end
    popup_mode = "tooltip"
    sbar.set("dock." .. idx .. ".tooltip", { label = { string = app_name } })
    sbar.set("dock." .. idx .. ".new", { drawing = false })
    sbar.set("dock." .. idx .. ".quit", { drawing = false })
    sbar.set("dock." .. idx .. ".hide", { drawing = false })
    pool[idx]:set({ popup = { drawing = true } })
    sbar.animate("tanh", 10, function()
      pool[idx]:set({ icon = { font = { size = 42.0 } } })
    end)
  end)

  pool[i]:subscribe("mouse.exited", function()
    if popup_mode == "menu" then return end
    pool[idx]:set({ popup = { drawing = false } })
    sbar.animate("tanh", 10, function()
      pool[idx]:set({ icon = { font = { size = 32.0 } } })
    end)
  end)

  -- 우클릭: 메뉴 표시
  pool[i]:subscribe("mouse.clicked", function(env)
    if env.BUTTON == "right" then
      local app_name = dock_app_names[idx]
      if not app_name then return end
      popup_mode = "menu"
      sbar.set("dock." .. idx .. ".tooltip", { label = { string = app_name } })
      sbar.set("dock." .. idx .. ".new", {
        drawing = true,
        click_script = "~/.config/sketchybar/helpers/activate.sh '__new__" .. app_name .. "'",
      })
      sbar.set("dock." .. idx .. ".quit", {
        drawing = true,
        click_script = "~/.config/sketchybar/helpers/activate.sh '__quit__" .. app_name .. "'",
      })
      sbar.set("dock." .. idx .. ".hide", {
        drawing = true,
        click_script = "~/.config/sketchybar/helpers/activate.sh '__hide__" .. app_name .. "'",
      })
      pool[idx]:set({ popup = { drawing = true } })
    end
  end)

  -- popup 외부 클릭으로 닫기
  pool[i]:subscribe("mouse.exited.global", function()
    popup_mode = "tooltip"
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

    pool[index]:set({
      drawing = true,
      icon = {
        string = icon,
        color = is_focused and colors.highlight or colors.white,
      },
      label = {
        drawing = app.count > 1,
        string = app.count > 1 and tostring(app.count) or "",
        font = { family = "SF Pro", style = "Bold", size = 10.0 },
        color = colors.white,
        padding_left = 0,
        padding_right = 4,
        y_offset = 10,
        background = {
          drawing = app.count > 1,
          color = colors.grey,
          corner_radius = 6,
          height = 16,
          padding_left = 4,
          padding_right = 4,
        },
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
      label = { drawing = false },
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
