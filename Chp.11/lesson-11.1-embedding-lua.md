# Module 11: Embedded Scripting

This module covers embedding Lua, Neovim plugins, and game scripting.

---

## Lesson 11.1: Embedding Lua in Applications

### Embedding Basics (C)

```c
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>

int main() {
    lua_State *L = luaL_newstate();
    luaL_openlibs(L);
    
    // Run Lua code
    luaL_dostring(L, "print('Hello from Lua!')");
    
    // Load and run file
    if (luaL_dofile(L, "script.lua") != LUA_OK) {
        fprintf(stderr, "Error: %s\n", lua_tostring(L, -1));
    }
    
    lua_close(L);
    return 0;
}
```

### Exposing C Functions

```c
static int l_greet(lua_State *L) {
    const char *name = luaL_checkstring(L, 1);
    lua_pushfstring(L, "Hello, %s!", name);
    return 1;
}

// Register function
lua_pushcfunction(L, l_greet);
lua_setglobal(L, "greet");

// Now Lua can call: greet("World")
```

### Calling Lua from C

```c
// Get global function
lua_getglobal(L, "calculate");

// Push arguments
lua_pushnumber(L, 10);
lua_pushnumber(L, 20);

// Call (2 args, 1 result)
if (lua_pcall(L, 2, 1, 0) != LUA_OK) {
    fprintf(stderr, "Error: %s\n", lua_tostring(L, -1));
}

// Get result
double result = lua_tonumber(L, -1);
lua_pop(L, 1);
```

### Sandboxing

```lua
-- Create restricted environment
local function create_sandbox()
    return {
        print = print,
        pairs = pairs,
        ipairs = ipairs,
        type = type,
        tonumber = tonumber,
        tostring = tostring,
        math = {
            abs = math.abs,
            floor = math.floor,
            ceil = math.ceil,
            max = math.max,
            min = math.min,
        },
        string = {
            len = string.len,
            sub = string.sub,
            upper = string.upper,
            lower = string.lower,
        },
        table = {
            insert = table.insert,
            remove = table.remove,
            concat = table.concat,
        },
    }
end

local function run_sandboxed(code)
    local chunk, err = load(code, "sandbox", "t", create_sandbox())
    if not chunk then
        return nil, err
    end
    return pcall(chunk)
end
```

---

## Lesson 11.2: Neovim Plugin Development

### Plugin Structure

```
~/.config/nvim/lua/
└── myplugin/
    ├── init.lua
    └── utils.lua
```

### Basic Plugin

```lua
-- lua/myplugin/init.lua
local M = {}

M.config = {
    greeting = "Hello",
}

function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
end

function M.greet()
    local name = vim.fn.input("Name: ")
    print(M.config.greeting .. ", " .. name .. "!")
end

-- Create command
vim.api.nvim_create_user_command("Greet", M.greet, {})

-- Create keymap
vim.keymap.set("n", "<leader>g", M.greet, {desc = "Greet user"})

return M
```

### Vim API

```lua
-- Buffer operations
local buf = vim.api.nvim_get_current_buf()
local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
vim.api.nvim_buf_set_lines(buf, 0, -1, false, {"new", "content"})

-- Window operations
local win = vim.api.nvim_get_current_win()
local cursor = vim.api.nvim_win_get_cursor(win)
vim.api.nvim_win_set_cursor(win, {10, 0})

-- Create floating window
local buf = vim.api.nvim_create_buf(false, true)
local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = 40,
    height = 10,
    row = 5,
    col = 10,
    style = "minimal",
    border = "rounded",
})

-- Autocommands
vim.api.nvim_create_autocmd("BufWritePre", {
    pattern = "*.lua",
    callback = function()
        -- Format on save
        vim.lsp.buf.format()
    end,
})
```

### Async Operations

```lua
-- Using vim.loop (libuv)
local uv = vim.loop

-- Timer
local timer = uv.new_timer()
timer:start(1000, 0, vim.schedule_wrap(function()
    print("Timer fired!")
    timer:close()
end))

-- File system
uv.fs_stat("file.txt", function(err, stat)
    if stat then
        print("Size:", stat.size)
    end
end)

-- Spawn process
local handle = uv.spawn("ls", {
    args = {"-la"},
    stdio = {nil, vim.loop.new_pipe(false), nil},
}, function(code)
    print("Exited with:", code)
end)
```

---

## Lesson 11.3: Game Scripting & Configuration

### LÖVE2D Basics

```lua
-- main.lua
function love.load()
    player = {
        x = 400,
        y = 300,
        speed = 200,
    }
end

function love.update(dt)
    if love.keyboard.isDown("left") then
        player.x = player.x - player.speed * dt
    end
    if love.keyboard.isDown("right") then
        player.x = player.x + player.speed * dt
    end
end

function love.draw()
    love.graphics.circle("fill", player.x, player.y, 20)
end
```

### Entity Component System

```lua
local World = {}

function World.new()
    return {
        entities = {},
        systems = {},
    }
end

function World:create_entity()
    local entity = {id = #self.entities + 1, components = {}}
    self.entities[entity.id] = entity
    return entity
end

function World:add_component(entity, name, data)
    entity.components[name] = data
end

function World:add_system(system)
    self.systems[#self.systems + 1] = system
end

function World:update(dt)
    for _, system in ipairs(self.systems) do
        for _, entity in pairs(self.entities) do
            if system:matches(entity) then
                system:update(entity, dt)
            end
        end
    end
end

-- Movement System
local MovementSystem = {
    required = {"position", "velocity"},
    matches = function(self, entity)
        for _, comp in ipairs(self.required) do
            if not entity.components[comp] then return false end
        end
        return true
    end,
    update = function(self, entity, dt)
        local pos = entity.components.position
        local vel = entity.components.velocity
        pos.x = pos.x + vel.x * dt
        pos.y = pos.y + vel.y * dt
    end,
}
```

### Config-Driven Design

```lua
-- game_config.lua
return {
    player = {
        max_health = 100,
        speed = 200,
        jump_force = 400,
    },
    enemies = {
        slime = {
            health = 20,
            damage = 5,
            speed = 50,
        },
        goblin = {
            health = 50,
            damage = 15,
            speed = 100,
        },
    },
    levels = {
        {name = "Forest", enemies = {"slime", "slime", "goblin"}},
        {name = "Cave", enemies = {"goblin", "goblin", "goblin"}},
    },
}

-- Load and use
local config = require("game_config")
local player_speed = config.player.speed
```

---

## Real-World Example: Scriptable Application

```lua
-- Application with Lua scripting support
local App = {}

function App.new()
    local self = {
        plugins = {},
        hooks = {},
        sandbox = nil,
    }
    
    -- Create sandbox environment
    self.sandbox = {
        print = print,
        pairs = pairs,
        ipairs = ipairs,
        
        -- Application API
        app = {
            register_hook = function(name, fn)
                self.hooks[name] = self.hooks[name] or {}
                table.insert(self.hooks[name], fn)
            end,
            
            get_data = function()
                return {version = "1.0", time = os.time()}
            end,
            
            log = function(level, msg)
                print(string.format("[%s] %s", level, msg))
            end,
        },
    }
    
    return setmetatable(self, {__index = App})
end

function App:load_plugin(code)
    local chunk, err = load(code, "plugin", "t", self.sandbox)
    if not chunk then
        return nil, "Load error: " .. err
    end
    
    local ok, result = pcall(chunk)
    if not ok then
        return nil, "Run error: " .. result
    end
    
    return true
end

function App:trigger_hook(name, ...)
    local hooks = self.hooks[name] or {}
    for _, hook in ipairs(hooks) do
        local ok, err = pcall(hook, ...)
        if not ok then
            print("Hook error:", err)
        end
    end
end

-- Example plugin
local plugin_code = [[
app.log("INFO", "Plugin loaded!")

app.register_hook("on_start", function()
    app.log("INFO", "Application started")
end)

app.register_hook("on_data", function(data)
    app.log("DEBUG", "Received: " .. tostring(data))
end)
]]

local myapp = App.new()
myapp:load_plugin(plugin_code)
myapp:trigger_hook("on_start")
myapp:trigger_hook("on_data", "Hello")
```

## Practice Exercises

1. **Neovim Plugin**: Create a TODO manager plugin
2. **Game Mod**: Add items/abilities to a game via Lua
3. **Config System**: Hot-reloadable configuration

---

**Next Module:** [Module 12: Real-World Projects](../module12/lesson-12.1-task-runner.md)
