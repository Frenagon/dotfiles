return {
	-- Apps
	-- Window class of whatever terminal xdg-terminal-exec resolves to
	-- (ghostty's GTK app-id is "com.mitchellh.ghostty", not the binary name).
	terminalClass = "com.mitchellh.ghostty",
	browser       = "zen-browser",
	-- Window class for `run_if_closed --class`. zen-browser-bin ships
	-- StartupWMClass=zen; confirm against `hyprctl clients` if SUPER+1 keeps
	-- spawning new windows instead of focusing the existing one.
	browserClass  = "zen",
	-- Omarchy web app, so it opens in Chrome even though Zen is the default.
	music         = "omarchy-launch-webapp https://music.youtube.com",
	-- From `omarchy-webapp-window-class https://music.youtube.com`. Matching the
	-- class, not the title, leaves YouTube Music tabs in a normal browser alone.
	musicClass    = "chrome-music.youtube.com__-Default",

	-- Full paths: Hyprland's compositor environment doesn't have
	-- ~/.local/scripts on PATH (only .bashrc adds it), so a bare name here
	-- would resolve to the wrong binary.
	run_if_closed = os.getenv("HOME") .. "/.local/scripts/run_if_closed",
	obsidian_vault = os.getenv("HOME") .. "/.local/scripts/obsidian-vault",
	terminalTmux = os.getenv("HOME") .. "/.local/scripts/omarchy-launch-terminal-tmux",

	-- Modifier
	mainMod       = "SUPER",
}
