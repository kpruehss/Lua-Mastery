# Lesson 11.2: Neovim Plugin Development

**Duration:** 75 minutes  
**Prerequisites:** Lesson 11.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Understand Neovim's Lua API
2. Create commands and keymaps
3. Build floating windows and UI
4. Use autocommands and events

---

## Plugin Structure

```
~/.config/nvim/lua/
└── myplugin/
    ├── init.lua          -- Entry point
    ├── config.lua        -- Configuration
    ├── commands.lua      -- User commands
    └── utils.lua         -- Utility functions
```

### Basic Plugin

```lua
-- lua/myplugin/init.lua
local M = {}

M.config = {
    enabled = true,
    greeting = "Hello",
}

function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
    
    if M.config.enabled then
        M.create_commands()
        M.create_keymaps()
    end
end

function M.create_commands()
    vim.api.nvim_create_user_command("MyPluginGreet", function(args)
        M.greet(args.args)
    end, {nargs = "?"})
end

function M.create_keymaps()
    vim.keymap.set("n", "<leader>mg", function()
        M.greet()
    end, {desc = "MyPlugin: Greet"})
end

function M.greet(name)
    name = name or vim.fn.input("Name: ")
    if name ~= "" then
        vim.notify(M.config.greeting .. ", " .. name .. "!")
    end
end

return M
```

---

## Vim API

### Buffer Operations

```lua
-- Get current buffer
local buf = vim.api.nvim_get_current_buf()

-- Get buffer content
local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)

-- Set buffer content
vim.api.nvim_buf_set_lines(buf, 0, -1, false, {"line 1", "line 2"})

-- Get specific lines
local line = vim.api.nvim_buf_get_lines(buf, 5, 6, false)[1]

-- Insert at cursor
local row, col = unpack(vim.api.nvim_win_get_cursor(0))
vim.api.nvim_buf_set_text(buf, row - 1, col, row - 1, col, {"inserted text"})

-- Buffer options
vim.api.nvim_buf_set_option(buf, "modifiable", false)
vim.api.nvim_buf_set_option(buf, "filetype", "markdown")
```

### Window Operations

```lua
-- Get current window
local win = vim.api.nvim_get_current_win()

-- Get/set cursor position
local pos = vim.api.nvim_win_get_cursor(win)  -- {row, col}
vim.api.nvim_win_set_cursor(win, {10, 0})

-- Window options
vim.api.nvim_win_set_option(win, "wrap", false)
vim.api.nvim_win_set_option(win, "number", true)

-- Split windows
vim.cmd("vsplit")  -- vertical split
vim.cmd("split")   -- horizontal split
```

### Floating Windows

```lua
local function create_floating_window(content)
    -- Create buffer
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, content)
    
    -- Calculate dimensions
    local width = 60
    local height = #content
    local row = math.floor((vim.o.lines - height) / 2)
    local col = math.floor((vim.o.columns - width) / 2)
    
    -- Create window
    local win = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = row,
        col = col,
        style = "minimal",
        border = "rounded",
    })
    
    -- Close on escape
    vim.keymap.set("n", "<Esc>", function()
        vim.api.nvim_win_close(win, true)
    end, {buffer = buf})
    
    return buf, win
end
```

---

## Autocommands

```lua
-- Create autocommand group
local group = vim.api.nvim_create_augroup("MyPlugin", {clear = true})

-- On buffer write
vim.api.nvim_create_autocmd("BufWritePre", {
    group = group,
    pattern = "*.lua",
    callback = function()
        vim.lsp.buf.format()
    end,
})

-- On file type
vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = {"javascript", "typescript"},
    callback = function()
        vim.opt_local.tabstop = 2
        vim.opt_local.shiftwidth = 2
    end,
})

-- On cursor hold
vim.api.nvim_create_autocmd("CursorHold", {
    group = group,
    callback = function()
        vim.diagnostic.open_float(nil, {focus = false})
    end,
})
```

---

## Async Operations

```lua
local uv = vim.loop

-- Timer
local function set_timeout(ms, callback)
    local timer = uv.new_timer()
    timer:start(ms, 0, vim.schedule_wrap(function()
        callback()
        timer:close()
    end))
    return timer
end

-- Interval
local function set_interval(ms, callback)
    local timer = uv.new_timer()
    timer:start(ms, ms, vim.schedule_wrap(callback))
    return timer
end

-- Async job
vim.fn.jobstart({"git", "status"}, {
    on_stdout = function(_, data)
        for _, line in ipairs(data) do
            if line ~= "" then
                print(line)
            end
        end
    end,
    on_exit = function(_, code)
        print("Exit code:", code)
    end,
})
```

---

## Next Lesson

[Lesson 11.3: Game Scripting](lesson-11.3-game-scripting.md)
