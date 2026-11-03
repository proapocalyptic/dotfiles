-- Greeter compositor config for greetd (Hyprland 0.57+, Lua only).
-- This is NOT the desktop session config: it runs the ReGreet login screen
-- inside a minimal Hyprland instance as the _greetd user, then exits that
-- instance as soon as ReGreet quits (after a successful login).
--
-- Replaces /etc/greetd/hyprland.conf, which no longer parses after the
-- hyprlang -> Lua switch.

hl.config({
    misc = {
        disable_hyprland_logo = true,           -- no wallpaper/logo behind the greeter
        disable_splash_rendering = true,        -- no splash text on startup
        disable_hyprland_guiutils_check = true, -- skip the hyprland-guiutils version check
    },
})

-- exec-once equivalent: hl.exec_cmd() at top level would run on every reload,
-- so hook the start event instead.
--
-- "regreet; hyprctl dispatch ..." quits this compositor when ReGreet ends.
-- NOTE: since 0.57 `hyprctl dispatch` evaluates a Lua expression, so it must
-- be 'hl.dsp.exit()'. A bare `exit` is an undefined name, fails silently, and
-- leaves greetd waiting several seconds for the greeter to go away.
hl.on("hyprland.start", function()
    hl.exec_cmd("regreet; hyprctl dispatch 'hl.dsp.exit()'")
end)
