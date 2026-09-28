# Oil.nvim & Bufferline Integration Guide

This document explains all settings, modifications, and fixes applied to [`oil.lua`](file:///home/alex/.config/nvim/lua/plugins/oil.lua) and [`init.lua`](file:///home/alex/.config/nvim/init.lua) to make `oil.nvim` work seamlessly alongside `bufferline.nvim` and `transparent.nvim`.

---

## 1. Overview of Problems Solved

1. **Tabs not showing in Bufferline**:
   - *Default Oil behavior*: Oil buffers are unlisted (`buflisted = false`) and garbage-collected 2 seconds after leaving them (`cleanup_delay_ms = 2000`).
   - *Goal*: Keep directory buffers listed as persistent tabs in Bufferline.

2. **Closing Neovim with dirty Oil buffers**:
   - *Conflict*: If Oil buffers are listed and edited, closing Neovim (`:q`, `:qa`) normally halts with `E37: No write since last change`.
   - *Goal*: Allow quitting cleanly without blocking, while still allowing intentional `:w` / `:wq` to save changes.

3. **"MOVE" text appearing and saving failing**:
   - *Root cause*: By default, Oil shows a modal confirmation window before executing filesystem operations. Because `transparent.nvim` cleared `NormalFloat`, this window had no solid background and floated directly over buffer text, looking like an inline annotation. Focus shifted into the confirmation window, making a second `:w` error out with `E382: Cannot write, 'buftype' option is set`, and exiting cancelled the rename.
   - *Goal*: Save simple renames immediately without prompting, style any necessary confirmation popups with an opaque background, and allow `<CR>` (Enter) to confirm.

---

## 2. Changes in [`lua/plugins/oil.lua`](file:///home/alex/.config/nvim/lua/plugins/oil.lua)

```lua
return {
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    lazy = false,
    opts = {
        float = false,
        skip_confirm_for_simple_edits = true,
        cleanup_delay_ms = false,
        buf_options = {
            buflisted = true,
        },
        confirmation = {
            border = "rounded",
            win_options = {
                winhighlight = "Normal:OilConfirmationNormal,FloatBorder:FloatBorder",
            },
        },
    },
    config = function(_, opts)
        vim.api.nvim_set_hl(0, "OilConfirmationNormal", { bg = "#1e2030", fg = "#c0caf5" })

        vim.api.nvim_create_autocmd("FileType", {
            pattern = "oil_preview",
            callback = function(args)
                vim.keymap.set("n", "<CR>", "y", { buffer = args.buf, remap = true, desc = "Confirm oil actions" })
            end,
        })

        require("oil").setup(opts)
    end,
}
```

### Explanation of Settings:

* **`lazy = false`**:
  Ensures Oil loads immediately upon startup so that directory navigation, startup arguments (e.g. `nvim .`), and buffer tracking work reliably without race conditions.

* **`buf_options = { buflisted = true }`**:
  Sets the `buflisted` option to `true` for Oil buffers. Bufferline only displays listed buffers, so this makes Oil directory tabs visible in the tab bar.

* **`cleanup_delay_ms = false`**:
  By default, Oil automatically unloads and deletes hidden Oil buffers after 2 seconds. Disabling cleanup ensures that switching between file tabs does not kill the Oil tab from Bufferline, preserving buffer navigation history and `<C-o>` jumplists.

* **`skip_confirm_for_simple_edits = true`**:
  Bypasses the confirmation popup for simple operations (such as single file renames or creates). When you type `:w` or `:wq`, changes write to the filesystem immediately without requiring an extra `[Y]es` confirmation.

* **`confirmation.border = "rounded"` & `confirmation.win_options`**:
  Configures the confirmation window that appears during complex actions (like deletions or batch renames) to use a rounded border and bind to a dedicated highlight group (`OilConfirmationNormal`).

* **`vim.api.nvim_set_hl(0, "OilConfirmationNormal", { bg = "#1e2030", fg = "#c0caf5" })`**:
  Provides a solid dark background for Oil's confirmation popup. This prevents `transparent.nvim` (which clears `NormalFloat`) from rendering the confirmation text directly on top of the underlying editor text.

* **`FileType oil_preview` mapping (`<CR>` -> `y`)**:
  Maps the <kbd>Enter</kbd> key to confirm actions in the Oil confirmation dialog. You can confirm changes with either <kbd>Enter</kbd> or <kbd>y</kbd>, or cancel with <kbd>n</kbd>, <kbd>q</kbd>, or <kbd>Esc</kbd>.

---

## 3. Changes in [`init.lua`](file:///home/alex/.config/nvim/init.lua)

Lines 51–75:

```lua
-- Allow closing Neovim or Oil windows gracefully without blocking on unsaved Oil buffers
local oil_group = vim.api.nvim_create_augroup("OilGracefulQuit", { clear = true })

-- When quitting Neovim, mark all oil buffers as unmodified so Neovim exits cleanly without error
vim.api.nvim_create_autocmd("ExitPre", {
  group = oil_group,
  callback = function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "oil" then
        vim.bo[buf].modified = false
      end
    end
  end,
})

-- When closing an oil window with :q, mark it unmodified so it closes without error
vim.api.nvim_create_autocmd("QuitPre", {
  group = oil_group,
  callback = function()
    local buf = vim.api.nvim_get_current_buf()
    if vim.bo[buf].filetype == "oil" then
      vim.bo[buf].modified = false
    end
  end,
})
```

### Explanation of Quit Handling:

* **Why this is needed**:
  Because Oil buffers are now listed in Bufferline (`buflisted = true`), any unsaved modification in an Oil buffer would normally cause Neovim to block exit attempts (`:q`, `:qa`) with `E37: No write since last change`.
* **How it works**:
  Instead of stripping `modified` on every keystroke (which broke `:w`), these autocommands only clear the `modified` flag right when an exit or quit command is issued (`QuitPre` and `ExitPre`).
* **Interaction with `:w` and `:wq`**:
  When saving with `:w` or `:wq`, Oil's `BufWriteCmd` fires before quit checks, writing and renaming files to disk. If you instead exit with `:q` or `:qa` without saving, the uncommitted changes in Oil are discarded and Neovim exits gracefully without error.
