# Module 12: Real-World Projects

This module contains capstone projects that apply everything you've learned.

---

## Lesson 12.1: Build a Task Runner

### Project Overview

Build a make/rake-like task runner with dependencies, parallel execution, and file watching.

### Implementation

```lua
#!/usr/bin/env lua
-- taskrunner.lua

local lfs = require("lfs")

---------------------------------------------------------
-- Task Definition
---------------------------------------------------------

local Task = {}
Task.__index = Task

function Task.new(name, config)
    return setmetatable({
        name = name,
        deps = config.deps or {},
        action = config.action,
        description = config.description or "",
        files = config.files or {},  -- file dependencies
        completed = false,
    }, Task)
end

function Task:should_run()
    if #self.files == 0 then return true end
    
    -- Check if any file is newer than last run
    for _, pattern in ipairs(self.files) do
        for file in lfs.dir(".") do
            if file:match(pattern) then
                local attr = lfs.attributes(file)
                -- Check modification time
                if attr and attr.modification > (self.last_run or 0) then
                    return true
                end
            end
        end
    end
    
    return false
end

---------------------------------------------------------
-- Task Runner
---------------------------------------------------------

local TaskRunner = {}
TaskRunner.__index = TaskRunner

function TaskRunner.new()
    return setmetatable({
        tasks = {},
        default_task = nil,
    }, TaskRunner)
end

function TaskRunner:task(name, config)
    if type(config) == "function" then
        config = {action = config}
    end
    self.tasks[name] = Task.new(name, config)
    return self
end

function TaskRunner:default(name)
    self.default_task = name
    return self
end

function TaskRunner:resolve_deps(name, resolved, seen)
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

function TaskRunner:run(name)
    name = name or self.default_task
    if not name then
        error("No task specified and no default set")
    end
    
    local tasks = self:resolve_deps(name)
    
    for _, task in ipairs(tasks) do
        if not task.completed then
            print(string.format("► Running: %s", task.name))
            
            if task.action then
                local ok, err = pcall(task.action)
                if not ok then
                    print(string.format("✗ Failed: %s", err))
                    return false
                end
            end
            
            task.completed = true
            task.last_run = os.time()
            print(string.format("✓ Done: %s", task.name))
        end
    end
    
    return true
end

function TaskRunner:list()
    print("Available tasks:")
    for name, task in pairs(self.tasks) do
        local default_marker = name == self.default_task and " (default)" or ""
        print(string.format("  %s%s - %s", name, default_marker, task.description))
    end
end

---------------------------------------------------------
-- Shell Helpers
---------------------------------------------------------

local function sh(cmd)
    print("$ " .. cmd)
    local ok = os.execute(cmd)
    if not ok then
        error("Command failed: " .. cmd)
    end
end

local function capture(cmd)
    local handle = io.popen(cmd)
    local result = handle:read("*a")
    handle:close()
    return result:gsub("%s+$", "")
end

---------------------------------------------------------
-- Example Taskfile
---------------------------------------------------------

local runner = TaskRunner.new()

runner:task("clean", {
    description = "Remove build artifacts",
    action = function()
        sh("rm -rf build/")
        sh("rm -rf dist/")
    end,
})

runner:task("deps", {
    description = "Install dependencies",
    action = function()
        sh("luarocks install --local dkjson")
        sh("luarocks install --local busted")
    end,
})

runner:task("lint", {
    description = "Run linter",
    files = {"%.lua$"},
    action = function()
        sh("luacheck src/ spec/")
    end,
})

runner:task("test", {
    description = "Run tests",
    deps = {"lint"},
    action = function()
        sh("busted spec/")
    end,
})

runner:task("build", {
    description = "Build project",
    deps = {"test"},
    action = function()
        sh("mkdir -p build")
        sh("cp -r src/* build/")
    end,
})

runner:task("release", {
    description = "Create release",
    deps = {"clean", "build"},
    action = function()
        local version = capture("git describe --tags")
        sh(string.format("mkdir -p dist && tar -czf dist/app-%s.tar.gz build/", version))
    end,
})

runner:default("build")

-- CLI
local cmd = arg[1]

if not cmd or cmd == "help" then
    runner:list()
elseif cmd == "list" then
    runner:list()
else
    runner:run(cmd)
end
```

---

## Lesson 12.2: Build a Static Site Generator

### Project Overview

Build a static site generator with Markdown support, templates, and live reload.

```lua
#!/usr/bin/env lua
-- ssg.lua - Static Site Generator

local lfs = require("lfs")

---------------------------------------------------------
-- Markdown Parser (simplified)
---------------------------------------------------------

local function parse_markdown(text)
    local html = text
    
    -- Headers
    html = html:gsub("^### (.+)$", "<h3>%1</h3>")
    html = html:gsub("^## (.+)$", "<h2>%1</h2>")
    html = html:gsub("^# (.+)$", "<h1>%1</h1>")
    
    -- Bold and italic
    html = html:gsub("%*%*(.-)%*%*", "<strong>%1</strong>")
    html = html:gsub("%*(.-)%*", "<em>%1</em>")
    
    -- Code
    html = html:gsub("`([^`]+)`", "<code>%1</code>")
    
    -- Links
    html = html:gsub("%[(.-)%]%((.-)%)", '<a href="%2">%1</a>')
    
    -- Paragraphs
    html = html:gsub("\n\n", "</p><p>")
    html = "<p>" .. html .. "</p>"
    
    return html
end

---------------------------------------------------------
-- Template Engine
---------------------------------------------------------

local function compile_template(template)
    local parts = {}
    local last = 1
    
    -- Handle {{ variable }} and {% code %}
    for start, type, content, stop in template:gmatch("()({[{%%])(.-)([}%%]})()") do
        if start > last then
            parts[#parts + 1] = {type = "text", value = template:sub(last, start - 1)}
        end
        
        if type == "{{" then
            parts[#parts + 1] = {type = "var", name = content:match("^%s*(.-)%s*$")}
        elseif type == "{%" then
            parts[#parts + 1] = {type = "code", value = content}
        end
        
        last = stop
    end
    
    if last <= #template then
        parts[#parts + 1] = {type = "text", value = template:sub(last)}
    end
    
    return function(data)
        local output = {}
        for _, part in ipairs(parts) do
            if part.type == "text" then
                output[#output + 1] = part.value
            elseif part.type == "var" then
                output[#output + 1] = tostring(data[part.name] or "")
            end
        end
        return table.concat(output)
    end
end

---------------------------------------------------------
-- Site Generator
---------------------------------------------------------

local SSG = {}

function SSG.new(config)
    return {
        source = config.source or "content",
        output = config.output or "public",
        templates = config.templates or "templates",
        _templates = {},
    }
end

function SSG:load_templates()
    for file in lfs.dir(self.templates) do
        if file:match("%.html$") then
            local path = self.templates .. "/" .. file
            local f = io.open(path, "r")
            if f then
                local content = f:read("*a")
                f:close()
                local name = file:gsub("%.html$", "")
                self._templates[name] = compile_template(content)
            end
        end
    end
end

function SSG:parse_frontmatter(content)
    local frontmatter = {}
    local body = content
    
    if content:match("^%-%-%-\n") then
        local fm, rest = content:match("^%-%-%-\n(.-)%-%-%-\n(.*)$")
        if fm then
            for line in fm:gmatch("[^\n]+") do
                local key, value = line:match("^(%w+):%s*(.+)$")
                if key then
                    frontmatter[key] = value
                end
            end
            body = rest
        end
    end
    
    return frontmatter, body
end

function SSG:build_page(source_path)
    local f = io.open(source_path, "r")
    if not f then return nil end
    
    local content = f:read("*a")
    f:close()
    
    local meta, body = self:parse_frontmatter(content)
    local html = parse_markdown(body)
    
    local template_name = meta.template or "default"
    local template = self._templates[template_name]
    
    if template then
        return template({
            title = meta.title or "Untitled",
            content = html,
            date = meta.date,
            author = meta.author,
        })
    end
    
    return html
end

function SSG:build()
    self:load_templates()
    
    -- Create output directory
    lfs.mkdir(self.output)
    
    -- Process content
    for file in lfs.dir(self.source) do
        if file:match("%.md$") then
            local source_path = self.source .. "/" .. file
            local output_path = self.output .. "/" .. file:gsub("%.md$", ".html")
            
            print("Building:", source_path, "->", output_path)
            
            local html = self:build_page(source_path)
            if html then
                local out = io.open(output_path, "w")
                out:write(html)
                out:close()
            end
        end
    end
    
    print("Build complete!")
end

---------------------------------------------------------
-- CLI
---------------------------------------------------------

local ssg = SSG.new({
    source = "content",
    output = "public",
    templates = "templates",
})

local cmd = arg[1] or "build"

if cmd == "build" then
    ssg:build()
elseif cmd == "new" then
    local name = arg[2] or "post"
    local template = [[---
title: New Post
date: ]] .. os.date("%Y-%m-%d") .. [[

template: default
---

# New Post

Write your content here.
]]
    local f = io.open("content/" .. name .. ".md", "w")
    f:write(template)
    f:close()
    print("Created: content/" .. name .. ".md")
else
    print("Usage: lua ssg.lua [build|new <name>]")
end
```

---

## Lesson 12.3: Build a Configuration DSL

### Project Overview

Build a domain-specific language for configuration with validation and inheritance.

```lua
#!/usr/bin/env lua
-- config_dsl.lua

---------------------------------------------------------
-- DSL Builder
---------------------------------------------------------

local DSL = {}

function DSL.new()
    return setmetatable({
        _definitions = {},
        _validators = {},
        _transforms = {},
    }, {__index = DSL})
end

function DSL:define(name, definition)
    self._definitions[name] = definition
    return self
end

function DSL:validator(name, fn)
    self._validators[name] = fn
    return self
end

function DSL:transform(name, fn)
    self._transforms[name] = fn
    return self
end

function DSL:create_env(parent)
    local env = {}
    local current = {}
    local stack = {current}
    
    -- Helper to get current scope
    local function get_current()
        return stack[#stack]
    end
    
    -- Define block types
    for name, def in pairs(self._definitions) do
        env[name] = function(name_or_config)
            local block_name = type(name_or_config) == "string" and name_or_config or nil
            local config_fn = type(name_or_config) == "function" and name_or_config 
                or (type(name_or_config) == "string" and select(2, ...) or nil)
            
            local block = {_type = name}
            if block_name then
                block._name = block_name
            end
            
            if def.defaults then
                for k, v in pairs(def.defaults) do
                    block[k] = v
                end
            end
            
            -- Push new scope
            table.insert(stack, block)
            
            if config_fn then
                config_fn()
            end
            
            -- Pop scope
            table.remove(stack)
            
            -- Validate
            if def.validate then
                local ok, err = def.validate(block)
                if not ok then
                    error(string.format("%s validation failed: %s", name, err))
                end
            end
            
            -- Add to parent
            local parent = get_current()
            parent[name] = parent[name] or {}
            table.insert(parent[name], block)
            
            return block
        end
    end
    
    -- Property setters
    setmetatable(env, {
        __index = function(_, key)
            return function(value)
                local curr = get_current()
                
                -- Apply transform if exists
                if self._transforms[key] then
                    value = self._transforms[key](value)
                end
                
                -- Validate if validator exists
                if self._validators[key] then
                    local ok, err = self._validators[key](value)
                    if not ok then
                        error(string.format("Validation failed for %s: %s", key, err))
                    end
                end
                
                curr[key] = value
            end
        end,
    })
    
    return env, current
end

function DSL:parse(code)
    local env, config = self:create_env()
    
    local chunk, err = load(code, "config", "t", env)
    if not chunk then
        return nil, "Parse error: " .. err
    end
    
    local ok, run_err = pcall(chunk)
    if not ok then
        return nil, "Runtime error: " .. run_err
    end
    
    return config
end

function DSL:parse_file(path)
    local f = io.open(path, "r")
    if not f then
        return nil, "Cannot open file: " .. path
    end
    
    local content = f:read("*a")
    f:close()
    
    return self:parse(content)
end

---------------------------------------------------------
-- Example: Server Configuration DSL
---------------------------------------------------------

local ServerDSL = DSL.new()

-- Define block types
ServerDSL:define("server", {
    defaults = {
        host = "0.0.0.0",
        port = 8080,
    },
    validate = function(block)
        if not block.port then
            return false, "port is required"
        end
        return true
    end,
})

ServerDSL:define("location", {
    validate = function(block)
        if not block._name then
            return false, "path is required"
        end
        return true
    end,
})

ServerDSL:define("upstream", {})

-- Define validators
ServerDSL:validator("port", function(value)
    if type(value) ~= "number" then
        return false, "must be a number"
    end
    if value < 1 or value > 65535 then
        return false, "must be between 1 and 65535"
    end
    return true
end)

ServerDSL:validator("host", function(value)
    if type(value) ~= "string" then
        return false, "must be a string"
    end
    return true
end)

-- Example config
local config_code = [[
server "main" (function()
    host "localhost"
    port(8080)
    
    location "/" (function()
        root "/var/www/html"
        index "index.html"
    end)
    
    location "/api" (function()
        proxy_pass "http://backend:3000"
        proxy_timeout(30)
    end)
end)

server "admin" (function()
    host "localhost"
    port(9090)
    
    location "/" (function()
        root "/var/www/admin"
    end)
end)

upstream "backend" (function()
    server "127.0.0.1:3001"
    server "127.0.0.1:3002"
    strategy "round_robin"
end)
]]

local config, err = ServerDSL:parse(config_code)

if err then
    print("Error:", err)
else
    print("Parsed configuration:")
    
    -- Pretty print
    local function dump(t, indent)
        indent = indent or 0
        local prefix = string.rep("  ", indent)
        
        for k, v in pairs(t) do
            if type(v) == "table" then
                print(prefix .. k .. ":")
                dump(v, indent + 1)
            else
                print(prefix .. k .. ": " .. tostring(v))
            end
        end
    end
    
    dump(config)
end
```

---

## Course Complete!

Congratulations! You've completed the Lua Scripting Mastery course.

### What You've Learned

1. **Foundations**: Types, tables, control flow
2. **Functions**: Closures, higher-order functions, iterators
3. **Modules**: Organization, OOP, packages
4. **Strings**: Manipulation, patterns, pipelines
5. **I/O**: Files, directories, processes
6. **CLI Tools**: Arguments, interaction, configuration
7. **Data Formats**: JSON, CSV, serialization
8. **Networking**: Sockets, HTTP
9. **Testing**: Unit tests, mocking, quality
10. **Advanced**: Coroutines, performance, FFI
11. **Embedded**: Neovim, games, scripting
12. **Projects**: Task runner, SSG, DSL

### Next Steps

- Build your own projects
- Contribute to open-source Lua projects
- Explore LuaJIT for performance-critical applications
- Create Neovim plugins
- Embed Lua in your applications

Good luck on your Lua journey!
