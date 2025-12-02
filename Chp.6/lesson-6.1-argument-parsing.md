# Module 6: Building CLI Tools

This module covers argument parsing, interactive CLIs, and configuration management.

---

## Lesson 6.1: Argument Parsing

### Basic arg Handling

```lua
-- arg table contains command-line arguments
-- arg[0] = script name
-- arg[1], arg[2], ... = arguments

print("Script:", arg[0])
for i = 1, #arg do
    print(i, arg[i])
end
```

### Manual Parsing

```lua
local function parse_args(args)
    local result = {flags = {}, options = {}, positional = {}}
    local i = 1
    
    while i <= #args do
        local arg = args[i]
        
        if arg:match("^%-%-(%w+)=(.+)$") then
            local key, value = arg:match("^%-%-(%w+)=(.+)$")
            result.options[key] = value
        elseif arg:match("^%-%-(%w+)$") then
            local key = arg:match("^%-%-(%w+)$")
            if args[i + 1] and not args[i + 1]:match("^%-") then
                result.options[key] = args[i + 1]
                i = i + 1
            else
                result.flags[key] = true
            end
        elseif arg:match("^%-(%w+)$") then
            for flag in arg:gmatch("%w") do
                result.flags[flag] = true
            end
        else
            result.positional[#result.positional + 1] = arg
        end
        
        i = i + 1
    end
    
    return result
end
```

### Using argparse Library

```lua
local argparse = require("argparse")

local parser = argparse("myapp", "My CLI application")

parser:argument("input", "Input file")
parser:option("-o --output", "Output file"):default("out.txt")
parser:option("-n --count", "Number of items"):convert(tonumber):default(10)
parser:flag("-v --verbose", "Verbose output")
parser:flag("-q --quiet", "Quiet mode")

local args = parser:parse()
```

---

## Lesson 6.2: Interactive CLI Applications

### User Input

```lua
local function prompt(message)
    io.write(message)
    io.flush()
    return io.read()
end

local function confirm(message)
    local answer = prompt(message .. " [y/N] ")
    return answer:lower() == "y" or answer:lower() == "yes"
end

local function choose(message, options)
    print(message)
    for i, opt in ipairs(options) do
        print(string.format("  %d) %s", i, opt))
    end
    local choice = tonumber(prompt("Choice: "))
    return options[choice]
end
```

### Progress Indicator

```lua
local function progress_bar(current, total, width)
    width = width or 40
    local percent = current / total
    local filled = math.floor(percent * width)
    local bar = string.rep("█", filled) .. string.rep("░", width - filled)
    io.write(string.format("\r[%s] %3d%%", bar, math.floor(percent * 100)))
    io.flush()
end

-- Usage
for i = 1, 100 do
    progress_bar(i, 100)
    -- do work
end
print()  -- newline after completion
```

### Command REPL

```lua
local function repl(commands)
    while true do
        local input = prompt("> ")
        if not input then break end
        
        local cmd, args = input:match("^(%S+)%s*(.*)$")
        if not cmd then goto continue end
        
        if cmd == "quit" or cmd == "exit" then
            break
        elseif commands[cmd] then
            local ok, err = pcall(commands[cmd], args)
            if not ok then print("Error:", err) end
        else
            print("Unknown command:", cmd)
        end
        
        ::continue::
    end
end

repl({
    help = function() print("Available: help, echo, quit") end,
    echo = function(s) print(s) end,
})
```

---

## Lesson 6.3: Configuration Management

### Config File Formats

```lua
-- Lua config (can execute!)
local function load_lua_config(path)
    local chunk, err = loadfile(path)
    if not chunk then return nil, err end
    
    local env = {}
    setfenv(chunk, env)  -- Lua 5.1
    -- or use load with env in Lua 5.2+
    
    chunk()
    return env
end

-- INI-style config
local function parse_ini(content)
    local config = {}
    local section = config
    
    for line in content:gmatch("[^\n]+") do
        line = line:match("^%s*(.-)%s*$")
        
        if line:match("^%[(.+)%]$") then
            local name = line:match("^%[(.+)%]$")
            config[name] = {}
            section = config[name]
        elseif line:match("^([^=]+)=(.*)$") then
            local key, value = line:match("^([^=]+)=(.*)$")
            key = key:match("^%s*(.-)%s*$")
            value = value:match("^%s*(.-)%s*$")
            section[key] = tonumber(value) or value
        end
    end
    
    return config
end
```

### Config with Defaults

```lua
local Config = {}

function Config.new(defaults)
    return setmetatable({
        _defaults = defaults,
        _values = {},
    }, {__index = Config})
end

function Config:load(path)
    local content = read_file(path)
    if not content then return self end
    
    for key, value in pairs(parse_config(content)) do
        self._values[key] = value
    end
    return self
end

function Config:get(key)
    local value = self._values[key]
    if value == nil then
        return self._defaults[key]
    end
    return value
end

function Config:set(key, value)
    self._values[key] = value
end
```

---

## Real-World Example: CLI Framework

```lua
#!/usr/bin/env lua
local CLI = {}

function CLI.new(name, description)
    return setmetatable({
        name = name,
        description = description,
        commands = {},
        global_options = {},
    }, {__index = CLI})
end

function CLI:command(name, description)
    local cmd = {
        name = name,
        description = description,
        options = {},
        action = nil,
    }
    self.commands[name] = cmd
    return cmd
end

function CLI:run(args)
    args = args or arg
    local cmd_name = args[1]
    
    if not cmd_name or cmd_name == "help" then
        self:show_help()
        return 0
    end
    
    local cmd = self.commands[cmd_name]
    if not cmd then
        print("Unknown command:", cmd_name)
        return 1
    end
    
    if cmd.action then
        return cmd.action(args) or 0
    end
    
    return 0
end

function CLI:show_help()
    print(self.name .. " - " .. self.description)
    print("\nCommands:")
    for name, cmd in pairs(self.commands) do
        print("  " .. name .. "\t" .. cmd.description)
    end
end

-- Usage
local app = CLI.new("myapp", "My CLI Application")

local init = app:command("init", "Initialize project")
init.action = function(args)
    print("Initializing...")
    return 0
end

local build = app:command("build", "Build project")
build.action = function(args)
    print("Building...")
    return 0
end

os.exit(app:run())
```

## Practice Exercises

1. **Task Manager**: Build a todo CLI with add/list/done commands
2. **Git-like CLI**: Implement init, status, add commands
3. **Config Editor**: Interactive config file editor

---

**Next Module:** [Module 7: Data Formats & Serialization](../module7/lesson-7.1-json-processing.md)
