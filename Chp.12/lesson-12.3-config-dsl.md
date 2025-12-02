# Lesson 12.3: Build a Configuration DSL

**Duration:** 90 minutes  
**Prerequisites:** Lessons 12.1, 12.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Design domain-specific languages
2. Use Lua's flexibility for DSL creation
3. Implement validation and error handling
4. Build a complete configuration system

---

## DSL Design Principles

A good DSL should be:
- **Readable**: Clear and self-documenting
- **Safe**: Validate input, provide good errors
- **Flexible**: Support complex configurations
- **Composable**: Build from simple parts

---

## Basic DSL Builder

```lua
local DSL = {}

function DSL.new()
    return setmetatable({
        _blocks = {},
        _validators = {},
        _current = nil,
    }, {__index = DSL})
end

function DSL:block(name, definition)
    self._blocks[name] = definition
    return self
end

function DSL:validator(name, fn)
    self._validators[name] = fn
    return self
end

function DSL:create_env()
    local env = {}
    local result = {}
    local stack = {result}
    
    local function current()
        return stack[#stack]
    end
    
    -- Create block functions
    for name, def in pairs(self._blocks) do
        env[name] = function(name_or_fn)
            local block_name = type(name_or_fn) == "string" and name_or_fn or nil
            local config_fn = type(name_or_fn) == "function" and name_or_fn
                or type(name_or_fn) == "string" and select(1, ...) or nil
            
            local block = {_type = name}
            if block_name then
                block._name = block_name
            end
            
            -- Apply defaults
            if def.defaults then
                for k, v in pairs(def.defaults) do
                    block[k] = v
                end
            end
            
            -- Add to parent
            local parent = current()
            parent[name] = parent[name] or {}
            table.insert(parent[name], block)
            
            -- Process nested config
            if config_fn then
                table.insert(stack, block)
                config_fn()
                table.remove(stack)
            end
            
            -- Validate
            if def.validate then
                local ok, err = def.validate(block)
                if not ok then
                    error(string.format("%s validation failed: %s", name, err))
                end
            end
            
            return block
        end
    end
    
    -- Property setter
    setmetatable(env, {
        __index = function(_, key)
            return function(value)
                local ctx = current()
                
                -- Apply validator
                if self._validators[key] then
                    local ok, err = self._validators[key](value)
                    if not ok then
                        error(string.format("Invalid %s: %s", key, err))
                    end
                end
                
                ctx[key] = value
            end
        end,
    })
    
    return env, result
end

function DSL:parse(code)
    local env, result = self:create_env()
    
    local chunk, err = load(code, "config", "t", env)
    if not chunk then
        return nil, "Parse error: " .. err
    end
    
    local ok, run_err = pcall(chunk)
    if not ok then
        return nil, "Runtime error: " .. run_err
    end
    
    return result
end

function DSL:parse_file(path)
    local f = io.open(path, "r")
    if not f then return nil, "Cannot open: " .. path end
    local content = f:read("*a")
    f:close()
    return self:parse(content)
end
```

---

## Infrastructure DSL Example

```lua
-- Define the DSL
local InfraDSL = DSL.new()

-- Block definitions
InfraDSL:block("server", {
    defaults = {
        port = 80,
        ssl = false,
    },
    validate = function(block)
        if not block._name then
            return false, "server name required"
        end
        return true
    end,
})

InfraDSL:block("database", {
    defaults = {
        port = 5432,
        pool_size = 5,
    },
})

InfraDSL:block("cache", {
    defaults = {
        port = 6379,
        ttl = 3600,
    },
})

InfraDSL:block("service", {})

InfraDSL:block("route", {
    validate = function(block)
        if not block.path then
            return false, "route path required"
        end
        return true
    end,
})

-- Validators
InfraDSL:validator("port", function(value)
    if type(value) ~= "number" then
        return false, "must be a number"
    end
    if value < 1 or value > 65535 then
        return false, "must be 1-65535"
    end
    return true
end)

InfraDSL:validator("host", function(value)
    if type(value) ~= "string" or #value == 0 then
        return false, "must be a non-empty string"
    end
    return true
end)

-- Example configuration
local config_code = [[
server "web" (function()
    host "0.0.0.0"
    port(8080)
    ssl(true)
    
    route (function()
        path "/"
        handler "static"
        root "/var/www"
    end)
    
    route (function()
        path "/api"
        handler "proxy"
        upstream "backend"
    end)
end)

server "api" (function()
    host "127.0.0.1"
    port(3000)
    
    service (function()
        name "users"
        timeout(30)
    end)
    
    service (function()
        name "orders"
        timeout(60)
    end)
end)

database "main" (function()
    host "db.example.com"
    port(5432)
    name "production"
    pool_size(20)
end)

cache "redis" (function()
    host "cache.example.com"
    port(6379)
    ttl(7200)
end)
]]

local config, err = InfraDSL:parse(config_code)
if err then
    print("Error:", err)
    os.exit(1)
end

-- Pretty print result
local function dump(t, indent)
    indent = indent or 0
    local prefix = string.rep("  ", indent)
    
    if type(t) ~= "table" then
        return tostring(t)
    end
    
    local lines = {"{"}
    for k, v in pairs(t) do
        if type(v) == "table" then
            lines[#lines + 1] = prefix .. "  " .. tostring(k) .. " = " .. dump(v, indent + 1) .. ","
        else
            lines[#lines + 1] = prefix .. "  " .. tostring(k) .. " = " .. tostring(v) .. ","
        end
    end
    lines[#lines + 1] = prefix .. "}"
    return table.concat(lines, "\n")
end

print("Parsed configuration:")
print(dump(config))
```

---

## Build System DSL

```lua
-- Build system like Make/Rake
local BuildDSL = {}

function BuildDSL.new()
    return setmetatable({
        tasks = {},
        default_task = nil,
    }, {__index = BuildDSL})
end

function BuildDSL:create_env()
    local env = {}
    local self_ref = self
    
    function env.task(name)
        return function(config)
            local t = {
                name = name,
                deps = config.deps or {},
                description = config.desc or "",
                action = config[1],  -- First array element is action
            }
            self_ref.tasks[name] = t
        end
    end
    
    function env.default(name)
        self_ref.default_task = name
    end
    
    function env.sh(cmd)
        print("$ " .. cmd)
        return os.execute(cmd)
    end
    
    env.print = print
    env.os = os
    env.io = io
    
    return env
end

function BuildDSL:load(path)
    local env = self:create_env()
    
    local chunk, err = loadfile(path, "t", env)
    if not chunk then
        return false, err
    end
    
    local ok, run_err = pcall(chunk)
    if not ok then
        return false, run_err
    end
    
    return true
end

function BuildDSL:resolve_deps(name, resolved, seen)
    resolved = resolved or {}
    seen = seen or {}
    
    if seen[name] then
        error("Circular dependency: " .. name)
    end
    
    local task = self.tasks[name]
    if not task then
        error("Unknown task: " .. name)
    end
    
    seen[name] = true
    
    for _, dep in ipairs(task.deps) do
        self:resolve_deps(dep, resolved, seen)
    end
    
    if not resolved[name] then
        resolved[name] = true
        resolved[#resolved + 1] = task
    end
    
    return resolved
end

function BuildDSL:run(name)
    name = name or self.default_task
    if not name then
        error("No task specified")
    end
    
    local tasks = self:resolve_deps(name)
    
    for _, task in ipairs(tasks) do
        print(string.format("\n=== %s ===", task.name))
        if task.action then
            local ok, err = pcall(task.action)
            if not ok then
                print("FAILED:", err)
                return false
            end
        end
    end
    
    return true
end

function BuildDSL:list()
    print("Available tasks:")
    for name, task in pairs(self.tasks) do
        local marker = name == self.default_task and " (default)" or ""
        print(string.format("  %-15s %s%s", name, task.description, marker))
    end
end

-- Example Buildfile
local buildfile = [[
default "build"

task "clean" {
    desc = "Remove build artifacts",
    function()
        sh "rm -rf build/"
        sh "rm -rf dist/"
    end,
}

task "test" {
    desc = "Run tests",
    function()
        sh "busted spec/"
    end,
}

task "lint" {
    desc = "Run linter",
    function()
        sh "luacheck src/"
    end,
}

task "build" {
    desc = "Build project",
    deps = {"lint", "test"},
    function()
        sh "mkdir -p build"
        sh "cp -r src/* build/"
        print("Build complete!")
    end,
}

task "release" {
    desc = "Create release",
    deps = {"clean", "build"},
    function()
        sh "mkdir -p dist"
        sh "tar -czf dist/release.tar.gz build/"
        print("Release created!")
    end,
}
]]

-- CLI
local build = BuildDSL.new()
local env = build:create_env()
local chunk = load(buildfile, "Buildfile", "t", env)
chunk()

local cmd = arg[1]

if not cmd or cmd == "help" then
    build:list()
elseif cmd == "list" then
    build:list()
else
    build:run(cmd)
end
```

---

## Course Complete!

🎉 **Congratulations!** You've completed the Lua Scripting Mastery course!

### What You've Built

1. **Task Runner** - Make/Rake-like build tool
2. **Static Site Generator** - Markdown to HTML
3. **Configuration DSL** - Domain-specific language

### Skills Mastered

- Lua fundamentals and advanced features
- Functional programming patterns
- Module organization and OOP
- String processing and patterns
- File I/O and system interaction
- CLI tool development
- Data serialization
- Network programming
- Testing and code quality
- Coroutines and performance
- Embedded scripting
- DSL design

### Next Steps

- Build your own tools and applications
- Contribute to open-source Lua projects
- Explore LuaJIT for high-performance needs
- Create Neovim plugins
- Embed Lua in your applications

**Happy coding!** 🚀
