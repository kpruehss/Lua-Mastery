# Lesson 3.1: Module System & Namespacing

**Duration:** 45 minutes  
**Prerequisites:** Module 2

---

## Learning Objectives

By the end of this lesson, you will:

1. Understand Lua's module system
2. Create and structure modules
3. Use `require()` for loading modules
4. Implement private and public APIs
5. Handle circular dependencies

---

## How require() Works

The `require()` function loads and caches modules:

```lua
-- First call: loads and executes the file, caches result
local mymodule = require("mymodule")

-- Subsequent calls: returns cached result
local mymodule2 = require("mymodule")

print(mymodule == mymodule2)  -- true (same object)
```

### Search Path

Lua searches `package.path` for Lua files:

```lua
print(package.path)
-- ./?.lua;/usr/local/share/lua/5.4/?.lua;...

-- The ? is replaced with the module name
-- require("mymodule") searches:
--   ./mymodule.lua
--   /usr/local/share/lua/5.4/mymodule.lua
--   ...

-- Subdirectories use dots
-- require("utils.strings") searches:
--   ./utils/strings.lua
--   /usr/local/share/lua/5.4/utils/strings.lua
```

### Modifying Search Path

```lua
-- Add to beginning
package.path = "./libs/?.lua;" .. package.path

-- Add to end
package.path = package.path .. ";/custom/path/?.lua"
```

---

## Basic Module Pattern

### Module as Table

```lua
-- file: utils/strings.lua

local M = {}

function M.trim(s)
    return s:match("^%s*(.-)%s*$")
end

function M.split(s, delimiter)
    local result = {}
    for part in s:gmatch("[^" .. delimiter .. "]+") do
        result[#result + 1] = part
    end
    return result
end

function M.starts_with(s, prefix)
    return s:sub(1, #prefix) == prefix
end

function M.ends_with(s, suffix)
    return s:sub(-#suffix) == suffix
end

return M

-- Usage:
-- local strings = require("utils.strings")
-- print(strings.trim("  hello  "))
```

### Private Functions

```lua
-- file: calculator.lua

local M = {}

-- Private: not exposed in M
local function validate_number(n)
    if type(n) ~= "number" then
        error("expected number, got " .. type(n))
    end
end

-- Private helper
local function check_division(b)
    validate_number(b)
    if b == 0 then
        return nil, "division by zero"
    end
    return true
end

-- Public API
function M.add(a, b)
    validate_number(a)
    validate_number(b)
    return a + b
end

function M.subtract(a, b)
    validate_number(a)
    validate_number(b)
    return a - b
end

function M.multiply(a, b)
    validate_number(a)
    validate_number(b)
    return a * b
end

function M.divide(a, b)
    validate_number(a)
    local ok, err = check_division(b)
    if not ok then
        return nil, err
    end
    return a / b
end

return M
```

---

## Module with State

```lua
-- file: counter.lua

local M = {}

-- Module-level state (shared by all users of this module)
local count = 0

function M.increment()
    count = count + 1
    return count
end

function M.decrement()
    count = count - 1
    return count
end

function M.get()
    return count
end

function M.reset()
    count = 0
end

return M

-- Usage:
-- local counter = require("counter")
-- print(counter.increment())  -- 1
-- print(counter.increment())  -- 2
-- 
-- local counter2 = require("counter")  -- same module!
-- print(counter2.get())  -- 2
```

### Factory Pattern for Independent State

```lua
-- file: counter_factory.lua

local M = {}

function M.new(initial)
    initial = initial or 0
    
    local count = initial
    
    local self = {}
    
    function self.increment()
        count = count + 1
        return count
    end
    
    function self.decrement()
        count = count - 1
        return count
    end
    
    function self.get()
        return count
    end
    
    function self.reset()
        count = initial
    end
    
    return self
end

return M

-- Usage:
-- local Counter = require("counter_factory")
-- local c1 = Counter.new()
-- local c2 = Counter.new(100)
-- c1.increment()  -- 1
-- c2.increment()  -- 101
```

---

## Module with Configuration

```lua
-- file: logger.lua

local M = {}

-- Default configuration
local config = {
    level = "INFO",
    output = io.stderr,
    format = "[%s] %s: %s",
}

local LEVELS = {DEBUG = 1, INFO = 2, WARN = 3, ERROR = 4}

-- Configure module
function M.configure(opts)
    if opts.level then config.level = opts.level end
    if opts.output then config.output = opts.output end
    if opts.format then config.format = opts.format end
end

-- Private log function
local function log(level, message)
    if LEVELS[level] >= LEVELS[config.level] then
        local timestamp = os.date("%Y-%m-%d %H:%M:%S")
        config.output:write(string.format(config.format, timestamp, level, message))
        config.output:write("\n")
    end
end

function M.debug(msg) log("DEBUG", msg) end
function M.info(msg) log("INFO", msg) end
function M.warn(msg) log("WARN", msg) end
function M.error(msg) log("ERROR", msg) end

return M

-- Usage:
-- local log = require("logger")
-- log.configure({level = "DEBUG"})
-- log.debug("This will now show")
```

---

## Organizing Larger Projects

### Directory Structure

```
myproject/
├── main.lua
├── config.lua
└── lib/
    ├── init.lua
    ├── utils/
    │   ├── init.lua
    │   ├── strings.lua
    │   └── tables.lua
    ├── http/
    │   ├── init.lua
    │   ├── client.lua
    │   └── server.lua
    └── models/
        ├── init.lua
        ├── user.lua
        └── product.lua
```

### Init Files

```lua
-- file: lib/utils/init.lua
local M = {}

M.strings = require("lib.utils.strings")
M.tables = require("lib.utils.tables")

return M

-- Usage:
-- local utils = require("lib.utils")
-- utils.strings.trim("  hello  ")
-- utils.tables.merge({a=1}, {b=2})
```

### Re-exporting

```lua
-- file: lib/init.lua
return {
    utils = require("lib.utils"),
    http = require("lib.http"),
    models = require("lib.models"),
}

-- Usage:
-- local lib = require("lib")
-- lib.utils.strings.trim("hello")
-- lib.http.client.get("https://example.com")
```

---

## Handling Dependencies

### Lazy Loading

```lua
-- file: app.lua
local M = {}

-- Lazy load expensive modules
local _db = nil
local function get_db()
    if not _db then
        _db = require("lib.database")
        _db.connect()
    end
    return _db
end

function M.get_users()
    return get_db().query("SELECT * FROM users")
end

return M
```

### Circular Dependencies

```lua
-- PROBLEM: Circular require
-- file: a.lua
local b = require("b")  -- requires b
return {name = "A", other = b}

-- file: b.lua
local a = require("a")  -- requires a (circular!)
return {name = "B", other = a}

-- SOLUTION 1: Defer the require
-- file: a.lua
local M = {name = "A"}

function M.get_b()
    return require("b")
end

return M

-- SOLUTION 2: Use dependency injection
-- file: a.lua
local M = {name = "A"}

function M.init(b)
    M.other = b
end

return M

-- file: main.lua
local a = require("a")
local b = require("b")
a.init(b)
b.init(a)
```

---

## Package Caching

### Checking Cache

```lua
-- See what's loaded
for name, module in pairs(package.loaded) do
    print(name, type(module))
end
```

### Reloading Modules (Development)

```lua
local function reload(module_name)
    package.loaded[module_name] = nil
    return require(module_name)
end

-- Usage during development
local mymodule = reload("mymodule")
```

### Preloading

```lua
-- Register module without file
package.preload["virtual_module"] = function()
    return {
        message = "I'm a virtual module!",
    }
end

local vm = require("virtual_module")
print(vm.message)
```

---

## Real-World Problem: Plugin System

**Problem:** Create a plugin system that discovers and loads plugins.

```lua
#!/usr/bin/env lua
-- plugin_system.lua

---------------------------------------------------------
-- Plugin Manager
---------------------------------------------------------

local PluginManager = {}
PluginManager.__index = PluginManager

function PluginManager.new(config)
    local self = setmetatable({}, PluginManager)
    self.plugins = {}
    self.hooks = {}
    self.plugin_path = config.plugin_path or "./plugins"
    return self
end

function PluginManager:register_hook(name)
    if not self.hooks[name] then
        self.hooks[name] = {}
    end
end

function PluginManager:add_hook(name, callback, priority)
    if not self.hooks[name] then
        error("Unknown hook: " .. name)
    end
    
    table.insert(self.hooks[name], {
        callback = callback,
        priority = priority or 50,
    })
    
    -- Sort by priority
    table.sort(self.hooks[name], function(a, b)
        return a.priority < b.priority
    end)
end

function PluginManager:run_hook(name, ...)
    if not self.hooks[name] then
        return
    end
    
    local results = {}
    for _, hook in ipairs(self.hooks[name]) do
        local ok, result = pcall(hook.callback, ...)
        if ok then
            results[#results + 1] = result
        else
            io.stderr:write(string.format("Hook error: %s\n", result))
        end
    end
    
    return results
end

function PluginManager:load_plugin(name)
    -- Add plugin path to search
    local old_path = package.path
    package.path = self.plugin_path .. "/?.lua;" .. package.path
    
    local ok, plugin = pcall(require, name)
    
    package.path = old_path
    
    if not ok then
        return nil, "Failed to load plugin: " .. tostring(plugin)
    end
    
    if type(plugin) ~= "table" then
        return nil, "Plugin must return a table"
    end
    
    -- Validate plugin
    if not plugin.name then
        return nil, "Plugin must have a name"
    end
    
    if not plugin.init then
        return nil, "Plugin must have an init function"
    end
    
    -- Initialize plugin
    local init_ok, err = pcall(plugin.init, self)
    if not init_ok then
        return nil, "Plugin init failed: " .. tostring(err)
    end
    
    self.plugins[name] = plugin
    return plugin
end

function PluginManager:load_all()
    -- Simulate discovering plugins
    local discovered = {"greeting", "logging", "metrics"}
    
    local loaded = {}
    local errors = {}
    
    for _, name in ipairs(discovered) do
        local plugin, err = self:load_plugin(name)
        if plugin then
            loaded[#loaded + 1] = name
        else
            errors[#errors + 1] = {name = name, error = err}
        end
    end
    
    return loaded, errors
end

---------------------------------------------------------
-- Sample Plugins (normally in separate files)
---------------------------------------------------------

-- Simulate plugin files by preloading
package.preload["greeting"] = function()
    return {
        name = "Greeting Plugin",
        version = "1.0.0",
        
        init = function(manager)
            manager:add_hook("request_start", function(request)
                print("👋 Request received: " .. request.path)
                return true
            end, 10)
            
            manager:add_hook("request_end", function(request, response)
                print("✅ Request completed: " .. response.status)
                return true
            end, 90)
        end,
    }
end

package.preload["logging"] = function()
    return {
        name = "Logging Plugin",
        version = "1.0.0",
        
        init = function(manager)
            local start_times = {}
            
            manager:add_hook("request_start", function(request)
                start_times[request.id] = os.clock()
                io.stderr:write(string.format(
                    "[LOG] %s %s started\n",
                    request.method,
                    request.path
                ))
                return true
            end, 20)
            
            manager:add_hook("request_end", function(request, response)
                local duration = os.clock() - (start_times[request.id] or 0)
                start_times[request.id] = nil
                io.stderr:write(string.format(
                    "[LOG] %s %s -> %d (%.3fs)\n",
                    request.method,
                    request.path,
                    response.status,
                    duration
                ))
                return true
            end, 80)
        end,
    }
end

package.preload["metrics"] = function()
    local metrics = {
        total_requests = 0,
        status_codes = {},
    }
    
    return {
        name = "Metrics Plugin",
        version = "1.0.0",
        metrics = metrics,
        
        init = function(manager)
            manager:add_hook("request_start", function(request)
                metrics.total_requests = metrics.total_requests + 1
                return true
            end, 1)
            
            manager:add_hook("request_end", function(request, response)
                local code = tostring(response.status)
                metrics.status_codes[code] = (metrics.status_codes[code] or 0) + 1
                return true
            end, 99)
        end,
    }
end

---------------------------------------------------------
-- Demo Application
---------------------------------------------------------

local function main()
    -- Create plugin manager
    local manager = PluginManager.new({
        plugin_path = "./plugins",
    })
    
    -- Register hooks
    manager:register_hook("request_start")
    manager:register_hook("request_end")
    
    -- Load plugins
    print("Loading plugins...")
    local loaded, errors = manager:load_all()
    
    print(string.format("\nLoaded %d plugins:", #loaded))
    for _, name in ipairs(loaded) do
        local plugin = manager.plugins[name]
        print(string.format("  - %s v%s", plugin.name, plugin.version))
    end
    
    if #errors > 0 then
        print(string.format("\n%d plugins failed:", #errors))
        for _, err in ipairs(errors) do
            print(string.format("  - %s: %s", err.name, err.error))
        end
    end
    
    -- Simulate requests
    print("\n--- Simulating Requests ---\n")
    
    local requests = {
        {id = 1, method = "GET", path = "/api/users"},
        {id = 2, method = "POST", path = "/api/users"},
        {id = 3, method = "GET", path = "/api/products"},
    }
    
    for _, request in ipairs(requests) do
        manager:run_hook("request_start", request)
        
        -- Simulate processing
        local response = {
            status = ({200, 201, 200})[request.id],
            body = "OK",
        }
        
        manager:run_hook("request_end", request, response)
        print()
    end
    
    -- Show metrics
    print("--- Metrics ---")
    local metrics_plugin = manager.plugins["metrics"]
    if metrics_plugin then
        print("Total requests:", metrics_plugin.metrics.total_requests)
        print("Status codes:")
        for code, count in pairs(metrics_plugin.metrics.status_codes) do
            print(string.format("  %s: %d", code, count))
        end
    end
    
    return 0
end

os.exit(main())
```

---

## Practice Exercises

### Exercise 1: Configuration Module
Create a configuration module that loads from environment and files:

```lua
local config = require("config")
config.load("config.lua")
print(config.get("database.host"))  -- from file
print(config.get("API_KEY"))  -- from environment
```

### Exercise 2: Service Locator
Implement a service locator pattern:

```lua
local services = require("services")
services.register("database", function() return require("db").connect() end)
services.register("cache", function() return require("cache").new() end)

local db = services.get("database")  -- lazy instantiation
```

### Exercise 3: Hot Reload
Create a development module that watches for changes and reloads:

```lua
local hot = require("hot_reload")
hot.watch("mymodule", function(new_module)
    print("Module reloaded!")
end)
```

---

## Key Takeaways

1. **require() caches modules** - Same object returned for repeated requires
2. **Modules return tables** - Expose public API through returned table
3. **Local = private** - Variables not in returned table are private
4. **Use init.lua for packages** - Aggregate sub-modules
5. **Avoid circular dependencies** - Use lazy loading or dependency injection
6. **package.path controls search** - Modify to add custom directories

---

## Next Lesson

[Lesson 3.2: Object-Oriented Patterns](lesson-3.2-oop-patterns.md)

Next, you'll learn to implement OOP patterns using Lua's metatables.
