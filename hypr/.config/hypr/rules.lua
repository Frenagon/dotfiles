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
		class = "Godot",
	},
	workspace = "6",
})

hl.window_rule({
	name = "gaming-workspace",
	match = {
		class = "net.lutris.Lutris|steam",
	},
	workspace = "10",
})
