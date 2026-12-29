local vars = require("hypr.variables")
local obsidian = require("hypr.programs.obsidian")

local musicTitle = vars.musicTitle

-- Hyprland matches class/title with a full-string regex (RE2::FullMatch), so
-- patterns need their own leading/trailing ".*" to match a substring. Obsidian's
-- actual window class is "md.obsidian.Obsidian", which "obsidian|electron"
-- (unwrapped) never fully matches.
hl.window_rule({
	name = "obsidian-notes-workspace",
	match = {
		class = ".*(obsidian|electron).*",
		title = "negative:.*(Campaign Notes|D&D 5E)" .. obsidian.title,
	},
	workspace = "3 silent",
	focus_on_activate = false,
})

hl.window_rule({
	name = "obsidian-games-workspace",
	match = {
		class = ".*(obsidian|electron).*",
		title = ".*(Campaign Notes|D&D 5E)" .. obsidian.title,
	},
	workspace = "4 silent",
	focus_on_activate = false,
})

-- Since Obsidian 1.15 the window maps with the bare title "obsidian" and only
-- later switches to "<note> - <vault> - Obsidian <version>". Workspace rules
-- are evaluated only at map time, so the rules above see "obsidian" and send
-- every vault to workspace 3. Re-place the window the first time its title
-- names a vault; the tag makes this one-shot so manual moves stick.
local obsidianVaultWorkspaces = {
	{ pattern = "Campaign Notes", workspace = "4" },
	{ pattern = "D&D 5E", workspace = "4" },
	{ pattern = obsidian.defaultVault, workspace = "3" },
}
local OBSIDIAN_PLACED_TAG = "obsidian-placed"

local function hasTag(window, tag)
	for _, t in ipairs(window.tags or {}) do
		if t == tag then
			return true
		end
	end
	return false
end

hl.on("window.title", function(window)
	if not (window and window.class and window.title) then
		return
	end
	if not window.class:lower():find("obsidian", 1, true) then
		return
	end
	if hasTag(window, OBSIDIAN_PLACED_TAG) then
		return
	end

	for _, vault in ipairs(obsidianVaultWorkspaces) do
		if window.title:find(vault.pattern .. " - Obsidian", 1, true) then
			local target = "address:" .. window.address
			hl.dispatch(hl.dsp.window.tag({ tag = "+" .. OBSIDIAN_PLACED_TAG, window = target }))
			if not (window.workspace and tostring(window.workspace.id) == vault.workspace) then
				hl.dispatch(hl.dsp.window.move({ workspace = vault.workspace, follow = false, window = target }))
			end
			return
		end
	end
end)

hl.window_rule({
	name = "music-workspace",
	match = {
		title = musicTitle,
	},
	workspace = "5 silent",
	focus_on_activate = false,
})

hl.window_rule({
	name = "godot-workspace",
	match = {
		class = "Godot|org\\.godotengine\\..*",
	},
	workspace = "6",
})

-- Godot draws its boot splash inside the same window that later becomes the
-- Project Manager/editor, titled just "Godot" until loading finishes. Tiled on
-- the ultrawide, the splash gets stretched, so float that window small and
-- centered while it splashes, then tile it again once the title changes.
-- Godot renders the splash into a fixed 1152x800 buffer that the compositor
-- scales to the window, so the size must keep that 1.44 aspect: 922x640 is
-- 1152x800 at this monitor's 1.25 scale, i.e. pixel-exact.
hl.window_rule({
	name = "godot-splash",
	match = {
		class = "Godot|org\\.godotengine\\..*",
		title = "Godot",
	},
	float = true,
	center = true,
	size = { 922, 640 },
})

local godotSplashes = {}

hl.on("window.open", function(window)
	if window and (window.class == "Godot" or (window.class or ""):find("^org%.godotengine%.")) and window.title == "Godot" then
		godotSplashes[window.address] = true
	end
end)

hl.on("window.destroy", function(window)
	if window then
		godotSplashes[window.address] = nil
	end
end)

hl.on("window.title", function(window)
	if not (window and godotSplashes[window.address]) or window.title == "Godot" then
		return
	end

	godotSplashes[window.address] = nil
	if window.floating then
		hl.dispatch(hl.dsp.window.float({ action = "off", window = "address:" .. window.address }))
	end
end)

hl.window_rule({
	name = "gaming-workspace",
	match = {
		class = "net.lutris.Lutris|steam",
	},
	workspace = "10",
})

-- Exiled Exchange 2 and Awakened PoE Trade overlays are transparent windows
-- covering the whole game, so blur (and any decoration) would apply to the game itself.
hl.window_rule({
	name = "poe-trade-overlays",
	match = {
		class = "exiled-exchange-2|[Aa]wakened-poe-trade",
	},
	float = true,
	no_blur = true,
	no_shadow = true,
	no_anim = true,
	border_size = 0,
	rounding = 0,
})

-- The overlay opens before the game goes fullscreen, and Hyprland hides floating
-- windows that were already there, so raise it back over the game. Pinning would
-- also do that, but the overlay would then follow and keep focus on every workspace.
hl.on("window.fullscreen", function(window)
	if not (window and window.workspace and (window.class or ""):find("^steam_app_")) then
		return
	end

	local workspace = window.workspace.id
	hl.timer(function()
		for _, overlay in ipairs(hl.get_windows()) do
			local class = (overlay.class or ""):lower()
			if
				(class == "exiled-exchange-2" or class == "awakened-poe-trade")
				and overlay.workspace
				and overlay.workspace.id == workspace
			then
				hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = "address:" .. overlay.address }))
			end
		end
	end, { timeout = 50, type = "oneshot" })
end)
