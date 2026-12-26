local wezterm = require("wezterm")
local act = wezterm.action
local nf = wezterm.nerdfonts
local config = wezterm.config_builder()

-- Palette (Tokyo Night) — also used by ghostty/.config/ghostty/config
local c = {
	bg = "#1a1b26",
	bg_dark = "#16161e",
	bg_hl = "#24283b",
	sel = "#292e42",
	fg = "#c0caf5",
	fg_dim = "#a9b1d6",
	muted = "#565f89",
	black = "#414868",
	red = "#f7768e",
	green = "#9ece6a",
	yellow = "#e0af68",
	blue = "#7aa2f7",
	magenta = "#bb9af7",
	cyan = "#7dcfff",
}

-- Font
-- Plain OpenMono ships every weight (OpenMono Nerd is only Regular/Bold), so use
-- Light for body text and Medium for bold; icons come from Symbols Nerd Font.
config.font = wezterm.font_with_fallback({
	{ family = "OpenMono", weight = "Light" },
	"Symbols Nerd Font Mono",
})
config.font_rules = {
	{
		intensity = "Bold",
		italic = false,
		font = wezterm.font_with_fallback({ { family = "OpenMono", weight = "Medium" }, "Symbols Nerd Font Mono" }),
	},
	{
		intensity = "Bold",
		italic = true,
		font = wezterm.font_with_fallback({
			{ family = "OpenMono", weight = "Medium", style = "Italic" },
			"Symbols Nerd Font Mono",
		}),
	},
}
config.font_size = 14.0
-- OpenMono defaults ambiguous-width symbols (⌘ ⇧ ⌥ ⌃, Powerline seps, …) to its
-- double-width .WWID glyphs (2 cells), which overflow the 1-cell grid. The font
-- ships 1-cell .NWID variants for exactly this; enable them (mirrors ghostty's
-- `font-feature = NWID`). Keep the default kern/liga/clig so ligatures survive.
config.harfbuzz_features = { "kern", "liga", "clig", "NWID" }
config.custom_block_glyphs = true
config.anti_alias_custom_block_glyphs = true
-- Lift only text that's too faint to read (comments, dim UI); 4.5 = WCAG AA would
-- also brighten zsh autosuggestions, so stay a bit softer.
config.text_min_contrast_ratio = 3.0

-- Window: tabs live in the titlebar next to the traffic lights
config.window_decorations = "INTEGRATED_BUTTONS|RESIZE"
config.window_background_opacity = 0.95
config.macos_window_background_blur = 20
config.window_padding = {
	left = 8,
	right = 8,
	top = 4,
	bottom = 4,
}

-- Panes: fade the ones you're not typing in
config.inactive_pane_hsb = { saturation = 0.9, brightness = 0.7 }

-- Cursor
config.default_cursor_style = "BlinkingBlock"
config.cursor_blink_rate = 500

-- Scrollback
config.scrollback_lines = 10000

-- Bell: soft flash instead of a sound
config.audible_bell = "Disabled"
config.visual_bell = {
	fade_in_function = "EaseIn",
	fade_in_duration_ms = 75,
	fade_out_function = "EaseOut",
	fade_out_duration_ms = 150,
}

-- Notifications (OSC 9 / OSC 777, e.g. Claude Code): skip them only when
-- you're already looking at the pane that sent them.
config.notification_handling = "SuppressFromFocusedPane"

-- Tab bar (retro style so tabs can be drawn as pills; always shown because
-- it doubles as the titlebar)
config.enable_tab_bar = true
config.use_fancy_tab_bar = false
config.hide_tab_bar_if_only_one_tab = false
config.tab_bar_at_bottom = false
config.show_new_tab_button_in_tab_bar = false
config.tab_max_width = 32
config.status_update_interval = 1000

-- Keys (mirrors ghostty config)
config.keys = {
	-- Shift+Enter sends ESC+CR so Claude Code & co. insert a newline instead of submitting
	{ key = "Enter", mods = "SHIFT", action = act.SendString("\x1b\r") },
	{ key = "Enter", mods = "CMD|SHIFT", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
	{ key = "-", mods = "CMD|SHIFT", action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },
	{ key = "_", mods = "CMD|SHIFT", action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },
}

-- Colors
config.colors = {
	foreground = c.fg,
	background = c.bg,
	cursor_bg = c.fg,
	cursor_fg = c.bg,
	cursor_border = c.fg,
	selection_fg = c.fg,
	selection_bg = c.sel,
	split = c.black,
	visual_bell = c.bg_hl,

	ansi = { c.black, c.red, c.green, c.yellow, c.blue, c.magenta, c.cyan, c.fg_dim },
	brights = { c.black, c.red, c.green, c.yellow, c.blue, c.magenta, c.cyan, c.fg },

	tab_bar = {
		background = c.bg_dark,
	},
}

---------------------------------------------------------------------------
-- Tab titles:  ( 1  nvim · dotfiles )  with an icon per program, a dot for
-- unseen output in background tabs, and progress from OSC 9;4.
---------------------------------------------------------------------------

local function basename(s)
	return (s or ""):gsub("[/\\]+$", ""):match("([^/\\]+)$") or ""
end

local SHELLS = { zsh = true, bash = true, fish = true, sh = true, login = true }

local ICONS = {
	nvim = nf.custom_neovim,
	vim = nf.custom_vim,
	claude = nf.md_robot_happy,
	codex = nf.cod_sparkle,
	amp = nf.cod_sparkle,
	node = nf.md_nodejs,
	npm = nf.md_nodejs,
	bun = nf.md_nodejs,
	deno = nf.md_language_typescript,
	python = nf.dev_python,
	python3 = nf.dev_python,
	ipython = nf.dev_python,
	cargo = nf.dev_rust,
	rustc = nf.dev_rust,
	go = nf.md_language_go,
	ruby = nf.dev_ruby,
	iex = nf.custom_elixir,
	mix = nf.custom_elixir,
	elixir = nf.custom_elixir,
	lua = nf.dev_lua,
	git = nf.dev_git,
	lazygit = nf.dev_git,
	tig = nf.dev_git,
	docker = nf.md_docker,
	ssh = nf.md_server,
	htop = nf.md_chart_areaspline,
	btop = nf.md_chart_areaspline,
	brew = nf.md_beer,
	ollama = nf.md_robot,
}

local PCT = {
	nf.md_circle_slice_1, nf.md_circle_slice_2, nf.md_circle_slice_3, nf.md_circle_slice_4,
	nf.md_circle_slice_5, nf.md_circle_slice_6, nf.md_circle_slice_7, nf.md_circle_slice_8,
}

local function progress_glyph(p)
	if type(p) == "table" then
		if p.Percentage then
			return PCT[math.min(8, math.floor(p.Percentage / 12.5) + 1)], c.blue
		elseif p.Error then
			return nf.md_alert_circle, c.red
		end
	elseif p == "Indeterminate" then
		return nf.md_progress_clock, c.yellow
	end
	return nil
end

local function cwd_name(pane)
	local cwd = pane.current_working_dir
	if not cwd then
		return ""
	end
	if type(cwd) == "userdata" or type(cwd) == "table" then
		cwd = cwd.file_path or tostring(cwd)
	end
	local home = os.getenv("HOME") or ""
	if cwd:gsub("/$", "") == home then
		return "~"
	end
	return basename(cwd)
end

local function tab_label(tab)
	local pane = tab.active_pane
	local proc = basename(pane.foreground_process_name)
	-- Claude Code runs under node in some installs; its pane title gives it away
	if (pane.title or ""):find("Claude") then
		proc = "claude"
	end
	local dir = cwd_name(pane)

	local icon, text
	if tab.tab_title and #tab.tab_title > 0 then
		icon, text = nf.dev_terminal, tab.tab_title
	elseif proc == "" or SHELLS[proc] then
		icon, text = nf.md_folder, dir
	else
		icon = ICONS[proc] or nf.dev_terminal
		text = (dir ~= "" and dir ~= proc) and (proc .. " · " .. dir) or proc
	end
	return icon, text
end

wezterm.on("format-tab-title", function(tab, _, _, _, hover, max_width)
	local pane = tab.active_pane
	local icon, text = tab_label(tab)

	local unseen = false
	for _, p in ipairs(tab.panes or { pane }) do
		if p.has_unseen_output then
			unseen = true
		end
	end

	local prog, prog_color = progress_glyph(pane.progress)

	local pill_bg, pill_fg = c.bg_hl, c.muted
	if tab.is_active then
		pill_bg, pill_fg = c.blue, c.bg
	elseif hover then
		pill_bg, pill_fg = c.sel, c.fg
	end

	-- room for: pills (2) + index & spaces (~5) + icon (2) + markers (2)
	local budget = math.max(4, max_width - 11)
	text = wezterm.truncate_right(text, budget)

	local out = {
		{ Background = { Color = c.bg_dark } },
		{ Foreground = { Color = pill_bg } },
		{ Text = nf.ple_left_half_circle_thick },
		{ Background = { Color = pill_bg } },
		{ Foreground = { Color = pill_fg } },
		{ Attribute = { Intensity = tab.is_active and "Bold" or "Normal" } },
		{ Text = (tab.tab_index + 1) .. " " .. icon .. " " .. text },
	}
	if pane.is_zoomed then
		table.insert(out, { Text = " " .. nf.md_magnify_plus })
	end
	if prog then
		table.insert(out, { Foreground = { Color = tab.is_active and c.bg or prog_color } })
		table.insert(out, { Text = " " .. prog })
	elseif unseen and not tab.is_active then
		table.insert(out, { Foreground = { Color = c.yellow } })
		table.insert(out, { Text = " " .. nf.md_circle_medium })
	end
	table.insert(out, { Background = { Color = c.bg_dark } })
	table.insert(out, { Foreground = { Color = pill_bg } })
	table.insert(out, { Text = nf.ple_right_half_circle_thick .. " " })
	return out
end)

---------------------------------------------------------------------------
-- Right status: [LEADER]  workspace   clock
---------------------------------------------------------------------------
wezterm.on("update-status", function(window, _)
	local items = {}
	if window:leader_is_active() then
		table.insert(items, { Foreground = { Color = c.bg } })
		table.insert(items, { Background = { Color = c.yellow } })
		table.insert(items, { Text = " " .. nf.md_keyboard .. " LEADER " })
		table.insert(items, "ResetAttributes")
		table.insert(items, { Text = "  " })
	end
	table.insert(items, { Foreground = { Color = c.magenta } })
	table.insert(items, { Text = nf.md_view_dashboard .. " " .. window:active_workspace() .. "  " })
	table.insert(items, { Foreground = { Color = c.muted } })
	table.insert(items, { Text = nf.md_clock_outline .. " " .. wezterm.strftime("%H:%M") .. "  " })
	window:set_right_status(wezterm.format(items))
end)

return config
