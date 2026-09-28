function move_active_window(workspace)
    hl.dispatch(hl.dsp.window.move({
        workspace = workspace,
        follow = true
    }))
end

function move_window(workspace, window)
    hl.dispatch(hl.dsp.window.move({
        workspace = workspace,
        window = window,
        follow = true
    }))
end

function toggle_osk()
    local layers = hl.get_layers({ namespace = "wvkbd" })
    if #layers > 0 then
        hl.exec_cmd("pkill wvkbd-deskintl")
    else
        hl.exec_cmd("wvkbd-deskintl")
    end
end


