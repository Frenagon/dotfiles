local function get_hostname()
	local file = io.open("/etc/hostname", "r")
	if not file then
		return "unknown"
	end
	local hostname = file:read("*l")
	file:close()
	return hostname
end

local hostname = get_hostname()

-- Omarchy sets xwayland:force_zero_scaling, so XWayland apps render at raw
-- pixels and must scale themselves. Steam (and other X11 toolkits) take that
-- scale from Xft.dpi, which nothing sets here (xrdb isn't installed), so they
-- fall back to 1x; STEAM_FORCE_DESKTOPUI_SCALING / -forcedesktopscaling are
-- ignored by the current client. Write Xft.dpi (96 * scale) straight onto the
-- XWayland root window, retrying until XWayland is up.
local function set_xwayland_dpi(dpi)
	hl.on("hyprland.start", function()
		hl.exec_cmd(
			"sh -c 'for i in $(seq 30); do xprop -root -f RESOURCE_MANAGER 8s"
				.. " -set RESOURCE_MANAGER \"$(printf \"Xft.dpi:\\t"
				.. dpi
				.. "\\n\")\" && exit; sleep 1; done'"
		)
	end)
end

if hostname == "AdaLaptop" then
	local builtInMonitorOptions = {
		output = "eDP-1",
		disabled = false,
		mode = "preferred",
		position = "auto",
		scale = "2",
	}

	hl.monitor(builtInMonitorOptions)

	-- XWayland can't scale per monitor. Steam at eDP-1's full 2x (192) was
	-- too large, and every step down still looked big, so keep 1x.
	set_xwayland_dpi(96)

	local function merge_dictionaries(base, additions)
		local new_dict = {}

		-- Copy base entries
		for k, v in pairs(base) do
			new_dict[k] = v
		end

		-- Overwrite or add entries from additions
		for k, v in pairs(additions) do
			new_dict[k] = v
		end

		return new_dict
	end

	local externalMonitorOptions = {
		disabled = false,
		mode = "3440x1440@120",
		position = "auto",
		scale = "1.25",
	}

	hl.monitor(merge_dictionaries({ output = "DP-1" }, externalMonitorOptions))
	hl.monitor(merge_dictionaries({ output = "DP-3" }, externalMonitorOptions))

	-- switch:on/off:Lid Switch handling removed: Omarchy's own default binding
	-- (omarchy-hyprland-monitor-clamshell) already covers the lid-switch
	-- transition, and both were firing on every lid event.

	-- Testing Omarchy's default clamshell handling before re-enabling this.
	-- It only reacts to the lid switch itself, not monitor hotplug while the
	-- lid stays closed -- these hooks covered that gap.
	--
	-- -- Helper function to read the lid state
	-- local function get_lid_state()
	-- 	local file = io.open("/proc/acpi/button/lid/LID0/state", "r")
	-- 	if not file then
	-- 		-- Try alternate LID node if LID0 doesn't exist
	-- 		file = io.open("/proc/acpi/button/lid/LID/state", "r")
	-- 	end
	--
	-- 	if file then
	-- 		local content = file:read("*all")
	-- 		file:close()
	-- 		-- Content typically looks like "state: open" or "state: closed"
	-- 		if content:match("closed") then
	-- 			return "closed"
	-- 		else
	-- 			return "open"
	-- 		end
	-- 	end
	-- 	return "unknown"
	-- end
	--
	-- hl.on("monitor.added", function()
	-- 	if get_lid_state() == "closed" and #hl.get_monitors() > 1 then
	-- 		hl.monitor({ output = "eDP-1", disabled = true })
	-- 	end
	-- end)
	--
	-- hl.on("monitor.removed", function()
	-- 	local externalCount = 0
	--
	-- 	for _, m in ipairs(hl.get_monitors()) do
	-- 		if m.name ~= "eDP-1" then
	-- 			externalCount = externalCount + 1
	-- 		end
	-- 	end
	--
	-- 	if externalCount == 0 then
	-- 		hl.monitor(builtInMonitorOptions)
	-- 	end
	-- end)
	--
	-- hl.on("config.reloaded", function()
	-- 	if get_lid_state() == "closed" and #hl.get_monitors() > 1 then
	-- 		hl.monitor({ output = "eDP-1", disabled = true })
	-- 	end
	-- end)
elseif hostname == "Ada" then
	set_xwayland_dpi(120) -- matches DP-2's 1.25
	-- Steam multiplies Xft.dpi by GDK_SCALE, and Omarchy defaults that to 2,
	-- which made it 2.5x here.
	hl.env("GDK_SCALE", "1")

	-- DP-2 logical size is 3440/1.25 x 1440/1.25 = 2752x1152.
	-- 10-bit framebuffer so HDR passthrough (cm_auto_hdr below) doesn't
	-- get tone-mapped down to 8-bit and band.
	hl.monitor({
		output = "DP-2",
		disabled = false,
		mode = "3440x1440@180",
		position = "0x0",
		scale = "1.25",
		bitdepth = 10,
	})

	-- Placed to the right of DP-2, vertically centered against its
	-- 1152px logical height: (1152 - 2160) / 2 = -504.
	hl.monitor({
		output = "HDMI-A-1",
		disabled = true,
		mode = "3840x2160@120",
		position = "2752x-504",
		scale = "1",
		bitdepth = 10,
	})
end

-- https://wiki.hypr.land/Configuring/Basics/Variables/#render
-- Enables fullscreen HDR passthrough for capable displays/content without
-- needing a per-monitor `cm = "hdr"` override.
hl.config({
	render = {
		cm_auto_hdr = true,
	},
})
