local wezterm = require("wezterm")
local config = wezterm.config_builder()
local action = wezterm.action

local function normalize_path(path)
  if not path or path == "" then
    return path or ""
  end

  -- normalize to forward slashes
  local p = path:gsub("\\", "/")

  -- normalize drive letters to "/D" or "/d"
  p = p:gsub("^/?([a-zA-Z]):", "/%1")

  -- collapse multiple slashes
  p = p:gsub("/+", "/")

  -- strip trailing slash (but keep root "/")
  if #p > 1 then
    p = p:gsub("/$", "")
  end

  return p
end

local normalized_home = normalize_path(wezterm.home_dir)

local function shorten_path(path)
  local p = normalize_path(path)

  if p == normalized_home then
    return "~"
  end

  -- split
  local parts = {}
  for part in p:gmatch("[^/]+") do
    table.insert(parts, part)
  end

  if #parts == 0 then
    return p
  end

  -- shorten all but last to first letter
  for i = 1, #parts - 1 do
    parts[i] = parts[i]:sub(1, 1)
  end

  return "/" .. table.concat(parts, "/")
end

wezterm.on('format-tab-title', function(tab, _, _, _, _, max_width)
  local cwd_uri = tab.active_pane.current_working_dir
  local cwd = ''

  if cwd_uri then
    -- Convert file:// URI to a readable path by stripping the 'file://' prefix
    cwd = cwd_uri.file_path or cwd_uri:sub(8)
  end

  -- Show only the last part of the path for brevity
  local short_path = shorten_path(cwd)

  -- Account for padding. I assume I'll never have more than 9 tabs
  local max = max_width - 2
  local index = tab.tab_index + 1
  local prefix = " " .. index .. ":"

  if string.len(short_path) > max then
    -- Truncate the path accounting for the prefix and ellipsis
    local truncated = wezterm.truncate_left(short_path, max - 5)

    return {
      { Text = prefix .. "..." .. truncated .. " " },
    }
  end

  return {
    { Text = prefix .. short_path .. " "},
  }
end)

-- https://github.com/wez/wezterm/discussions/4728
local is_windows = wezterm.target_triple:find("windows") ~= nil
local is_mac = wezterm.target_triple:find("darwin") ~= nil

config.force_reverse_video_cursor = true
config.enable_kitty_keyboard = true
config.font = wezterm.font("Fira Code")
config.term = "xterm-256color"
config.initial_cols = 100
config.initial_rows = 40
config.mouse_wheel_scrolls_tabs = false

config.audible_bell = "Disabled"
config.visual_bell = {
  fade_in_duration_ms = 0,
  fade_out_duration_ms = 0,
}

if is_mac == true then
  config.send_composed_key_when_right_alt_is_pressed = false
  config.send_composed_key_when_left_alt_is_pressed = true
  config.window_decorations = "INTEGRATED_BUTTONS|RESIZE"
  config.quit_when_all_windows_are_closed = false
  config.window_frame = {
    inactive_titlebar_bg = "#000000",
    active_titlebar_bg = "#000000",
    font_size = 15
  }
  config.font_size = 15
else
  config.window_decorations = "INTEGRATED_BUTTONS|RESIZE"
  config.tab_bar_at_bottom = false
  config.use_fancy_tab_bar = true
  config.window_frame = {
    active_titlebar_bg = "#3a3a3a",
    active_titlebar_fg = "#909090",
  }
end

config.color_scheme = "MaterialDarker"
config.colors = {
  tab_bar = {
    background = is_mac and "#000000" or "#3a3a3a",

    active_tab = {
      bg_color = is_mac and "#000000" or "#000000",
      fg_color = is_mac and "#ffffff" or "#909090",
      strikethrough = false,
      italic = false,

      -- "Half", "Normal" or "Bold"
      intensity = "Bold",

      -- "None", "Single" or "Double"
      underline = "None",
    },

    inactive_tab = {
      bg_color = is_mac and "#000000" or "#3a3a3a",
      fg_color = "#808080",
    },

    inactive_tab_hover = {
      bg_color = "#2a2a2a",
      fg_color = "#808080",
    },

    new_tab = {
      bg_color = is_mac and "#000000" or "#3a3a3a",
      fg_color = "#808080",
    },

    new_tab_hover = {
      bg_color = "#2a2a2a",
      fg_color = "#808080",
    },
  },
}

config.window_padding = {
  left = 4,
  right = 4,
  top = 4,
  bottom = 4,
}

config.leader = { key = "a", mods = "CTRL", timeout_milliseconds = 2000 }
config.keys = {
  { key = "a", mods = "LEADER", action = action.SendKey { key = "a", mods = "CTRL" } },
  { key = "a", mods = "LEADER|CTRL", action = action.ActivateLastTab },
  { key = "z", mods = "LEADER", action = action.TogglePaneZoomState },
  { key = "LeftArrow", mods = "LEADER", action = action.ActivatePaneDirection("Left") },
  { key = "h", mods = "LEADER", action = action.ActivatePaneDirection("Left") },
  { key = "DownArrow", mods = "LEADER", action = action.ActivatePaneDirection("Down") },
  { key = "j", mods = "LEADER", action = action.ActivatePaneDirection("Down") },
  { key = "UpArrow", mods = "LEADER", action = action.ActivatePaneDirection("Up") },
  { key = "k", mods = "LEADER", action = action.ActivatePaneDirection("Up") },
  { key = "RightArrow", mods = "LEADER", action = action.ActivatePaneDirection("Right") },
  { key = "l", mods = "LEADER", action = action.ActivatePaneDirection("Right") },
  { key = "c", mods = "LEADER", action = action.SpawnTab("DefaultDomain") },
  { key = "v", mods = "LEADER", action = action.SplitHorizontal { domain = "CurrentPaneDomain" } },
  { key = "s", mods = "LEADER", action = action.SplitVertical { domain = "CurrentPaneDomain" } },
  { key = "p", mods = "LEADER", action = action.ActivateTabRelative(-1) },
  { key = "n", mods = "LEADER", action = action.ActivateTabRelative(1) },
  { key = "r", mods = "LEADER", action = action.RotatePanes("Clockwise") },
  { key="Enter", mods="SHIFT", action=wezterm.action.SendString("\n") },
  { key = 'f', mods = 'CTRL|SHIFT', action = wezterm.action.DisableDefaultAssignment },
  { key = 't', mods = 'CTRL|SHIFT', action = wezterm.action.DisableDefaultAssignment },
  { key = 'w', mods = 'CTRL|SHIFT', action = wezterm.action.DisableDefaultAssignment },
  { key = 'x', mods = 'CTRL|SHIFT', action = wezterm.action.DisableDefaultAssignment },
  { key = '|', mods = 'CTRL|SHIFT', action = action.SendString '\x1b[92:124;6u' },
}

for i = 1, 9 do
  table.insert(config.keys, { key = tostring(i), mods = "LEADER", action = action.ActivateTab(i - 1) })
end

if is_windows == false then
  config.default_prog = { "/opt/homebrew/bin/fish", "--login" }
else
  local pwsh = { "%USERPROFILE%\\AppData\\Local\\Microsoft\\WindowsApps\\pwsh.exe" }
  local bash = { "C:\\Program Files\\Git\\bin\\bash.exe", "--login", "-i" }
  local wsl_domain = "WSL:Ubuntu-26.04"

  local domain_schemes = {
    ['local'] = 'MaterialDarker',
    [wsl_domain] = 'Ubuntu',
  }

  -- Create an event handler to update the scheme based on the active pane's domain
  wezterm.on('update-status', function(window, pane)
    local domain_name = pane:get_domain_name() or 'local'
    local target_scheme = domain_schemes[domain_name] or config.color_scheme

    local overrides = window:get_config_overrides() or {}
    local current_scheme = overrides.color_scheme or config.color_scheme

    if current_scheme ~= target_scheme then
      overrides.color_scheme = target_scheme
      window:set_config_overrides(overrides)
    end
  end)

  config.default_domain = "local"
  config.default_prog = bash
  config.launch_menu = {
    {
      domain = { DomainName = wsl_domain },
      label = wsl_domain,
    },
    {
      domain = { DomainName = "local" },
      label = "Git Bash",
      args = bash,
    },
    {
      domain = { DomainName = "local" },
      label = "Powershell",
      args = pwsh,
    },
  }

  table.insert(config.keys, {
    key = "c", mods = "LEADER|SHIFT", action = action.SpawnCommandInNewTab { domain = { DomainName = wsl_domain } }
  })
  table.insert(config.keys, {
    key = "v", mods = "LEADER|SHIFT", action = action.SplitHorizontal { domain = { DomainName = wsl_domain } }
  })
  table.insert(config.keys, {
    key = "s", mods = "LEADER|SHIFT", action = action.SplitVertical { domain = { DomainName = wsl_domain } }
  })

  -- Ctrl+1..9 to switch tabs (matches macOS Cmd+1..9)
  for i = 1, 9 do
    table.insert(config.keys, { key = tostring(i), mods = "CTRL", action = action.ActivateTab(i - 1) })
  end
  table.insert(config.keys, { key = "0", mods = "CTRL", action = action.ActivateTab(9) })

  -- New tab in the current pane's domain (matches macOS Cmd+T)
  table.insert(config.keys, {
    key = "t", mods = "LEADER", action = action.SpawnTab("CurrentPaneDomain"),
  })

  -- Paste with Ctrl+V
  table.insert(config.keys, {
    key = "v", mods = "CTRL", action = action.PasteFrom("Clipboard"),
  })
end

return config
