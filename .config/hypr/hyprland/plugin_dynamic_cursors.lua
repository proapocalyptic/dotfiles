-- plugin_dynamic_cursors.lua
-- Apply config after plugin is loaded, then reload to trigger cache update.

hl.on("hyprland.start", function()
    hl.timer(function()
        if hl.plugin["dynamic-cursors"] ~= nil then
            hl.config({
                plugin = {
                    ["dynamic-cursors"] = {
                        enabled = true,
                        mode = "stretch",
                    },
                },
            })
            hl.exec_cmd("hyprctl reload")
        end
    end, { timeout = 2000, type = "oneshot" })
end)
