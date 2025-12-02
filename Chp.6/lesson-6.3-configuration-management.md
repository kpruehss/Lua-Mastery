# Lesson 6.3: Configuration Management

**Duration:** 45 minutes  
**Prerequisites:** Lessons 6.1, 6.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Load configuration from multiple sources
2. Implement configuration inheritance and overrides
3. Validate configuration schemas
4. Support environment variable expansion

---

## Configuration Sources

```lua
-- Priority (highest to lowest):
-- 1. Command-line arguments
-- 2. Environment variables
-- 3. Local config file (.app.lua)
-- 4. User config (~/.config/app/config.lua)
-- 5. System config (/etc/app/config.lua)
-- 6. Defaults

local Config = {}
Config.__index = Config

function Config.new(defaults)
    return setmetatable({
        _defaults = defaults or {},
        _values = {},
        _sources = {},
    }, Config)
end

function Config:set_default(key, value)
    self._defaults[key] = value
    return self
end

function Config:set(key, value, source)
    self._values[key] = value
    self._sources[key] = source or "manual"
    return self
end

function Config:get(key, default)
    if self._values[key] ~= nil then
        return self._values[key]
    end
    if self._defaults[key] ~= nil then
        return self._defaults[key]
    end
    return default
end

function Config:source(key)
    return self._sources[key] or "default"
end
```

---

## Loading Configuration Files

```lua
-- Lua config files (executable)
function Config:load_lua(path, source_name)
    local chunk, err = loadfile(path)
    if not chunk then
        return false, err
    end
    
    local env = {}
    setmetatable(env, {__index = _G})
    
    if setfenv then  -- Lua 5.1
        setfenv(chunk, env)
    end
    
    local ok, result = pcall(chunk)
    if not ok then
        return false, result
    end
    
    -- If chunk returns a table, use it; otherwise use env
    local config_data = type(result) == "table" and result or env
    
    for k, v in pairs(config_data) do
        if not k:match("^_") then  -- skip private
            self:set(k, v, source_name or path)
        end
    end
    
    return true
end

-- JSON config
function Config:load_json(path, source_name)
    local f = io.open(path, "r")
    if not f then
        return false, "Cannot open file"
    end
    
    local content = f:read("*a")
    f:close()
    
    local json = require("dkjson")
    local data, pos, err = json.decode(content)
    if err then
        return false, err
    end
    
    for k, v in pairs(data) do
        self:set(k, v, source_name or path)
    end
    
    return true
end

-- INI config
function Config:load_ini(path, source_name)
    local f = io.open(path, "r")
    if not f then
        return false, "Cannot open file"
    end
    
    local current_section = nil
    
    for line in f:lines() do
        line = line:match("^%s*(.-)%s*$")  -- trim
        
        if line == "" or line:match("^[;#]") then
            -- Skip empty lines and comments
        elseif line:match("^%[(.+)%]$") then
            current_section = line:match("^%[(.+)%]$")
        else
            local key, value = line:match("^([^=]+)%s*=%s*(.*)$")
            if key then
                key = key:match("^%s*(.-)%s*$")
                value = value:match("^%s*(.-)%s*$")
                
                -- Parse value type
                if value == "true" then
                    value = true
                elseif value == "false" then
                    value = false
                elseif value:match("^%-?%d+$") then
                    value = tonumber(value)
                elseif value:match("^%-?%d+%.%d+$") then
                    value = tonumber(value)
                elseif value:match('^".*"$') or value:match("^'.*'$") then
                    value = value:sub(2, -2)
                end
                
                -- Use section prefix
                if current_section then
                    key = current_section .. "." .. key
                end
                
                self:set(key, value, source_name or path)
            end
        end
    end
    
    f:close()
    return true
end
```

---

## Environment Variables

```lua
function Config:load_env(prefix, mapping)
    prefix = prefix or ""
    mapping = mapping or {}
    
    -- If mapping provided, only load those
    if next(mapping) then
        for env_name, config_key in pairs(mapping) do
            local value = os.getenv(env_name)
            if value then
                self:set(config_key, value, "env:" .. env_name)
            end
        end
    else
        -- Load all with prefix
        -- Note: Lua can't enumerate env vars, so this needs external help
        -- or a predefined list
    end
    
    return self
end

-- Environment variable expansion in values
function Config:expand_env(value)
    if type(value) ~= "string" then
        return value
    end
    
    return value:gsub("%${([^}]+)}", function(var)
        return os.getenv(var) or ""
    end):gsub("%$([%w_]+)", function(var)
        return os.getenv(var) or ""
    end)
end

function Config:get_expanded(key, default)
    local value = self:get(key, default)
    return self:expand_env(value)
end
```

---

## Nested Configuration

```lua
function Config:set_nested(path, value, source)
    local parts = {}
    for part in path:gmatch("[^.]+") do
        parts[#parts + 1] = part
    end
    
    if #parts == 1 then
        self:set(path, value, source)
        return
    end
    
    -- Build nested structure
    local current = self._values
    for i = 1, #parts - 1 do
        local key = parts[i]
        if current[key] == nil then
            current[key] = {}
        end
        current = current[key]
    end
    current[parts[#parts]] = value
    self._sources[path] = source
end

function Config:get_nested(path, default)
    local parts = {}
    for part in path:gmatch("[^.]+") do
        parts[#parts + 1] = part
    end
    
    local current = self._values
    for i = 1, #parts - 1 do
        if type(current) ~= "table" then
            return default
        end
        current = current[parts[i]]
    end
    
    if type(current) ~= "table" then
        return default
    end
    
    local value = current[parts[#parts]]
    if value == nil then
        return default
    end
    return value
end
```

---

## Configuration Validation

```lua
local Schema = {}

function Schema.string(opts)
    opts = opts or {}
    return function(value)
        if type(value) ~= "string" then
            return false, "must be a string"
        end
        if opts.min_length and #value < opts.min_length then
            return false, "too short"
        end
        if opts.max_length and #value > opts.max_length then
            return false, "too long"
        end
        if opts.pattern and not value:match(opts.pattern) then
            return false, "invalid format"
        end
        if opts.enum then
            for _, valid in ipairs(opts.enum) do
                if value == valid then return true end
            end
            return false, "must be one of: " .. table.concat(opts.enum, ", ")
        end
        return true
    end
end

function Schema.number(opts)
    opts = opts or {}
    return function(value)
        if type(value) ~= "number" then
            return false, "must be a number"
        end
        if opts.min and value < opts.min then
            return false, "must be >= " .. opts.min
        end
        if opts.max and value > opts.max then
            return false, "must be <= " .. opts.max
        end
        if opts.integer and value ~= math.floor(value) then
            return false, "must be an integer"
        end
        return true
    end
end

function Schema.boolean()
    return function(value)
        if type(value) ~= "boolean" then
            return false, "must be a boolean"
        end
        return true
    end
end

function Schema.table(schema)
    return function(value)
        if type(value) ~= "table" then
            return false, "must be a table"
        end
        for key, validator in pairs(schema) do
            local ok, err = validator(value[key])
            if not ok then
                return false, key .. ": " .. err
            end
        end
        return true
    end
end

function Schema.optional(validator)
    return function(value)
        if value == nil then
            return true
        end
        return validator(value)
    end
end

-- Usage
function Config:validate(schema)
    local errors = {}
    
    for key, validator in pairs(schema) do
        local value = self:get(key)
        local ok, err = validator(value)
        if not ok then
            errors[#errors + 1] = {key = key, error = err}
        end
    end
    
    if #errors > 0 then
        return false, errors
    end
    return true
end
```

---

## Real-World Example: Application Configuration

```lua
local AppConfig = {}

function AppConfig.new()
    local config = Config.new({
        -- Defaults
        server = {
            host = "localhost",
            port = 8080,
        },
        database = {
            host = "localhost",
            port = 5432,
            name = "app",
            pool_size = 5,
        },
        logging = {
            level = "info",
            format = "text",
        },
    })
    
    return setmetatable({config = config}, {__index = AppConfig})
end

function AppConfig:load()
    local config = self.config
    
    -- 1. System config
    config:load_lua("/etc/myapp/config.lua", "system")
    
    -- 2. User config
    local home = os.getenv("HOME")
    if home then
        config:load_lua(home .. "/.config/myapp/config.lua", "user")
    end
    
    -- 3. Local config
    config:load_lua(".myapp.lua", "local")
    config:load_json("myapp.json", "local")
    
    -- 4. Environment variables
    local env_mapping = {
        MYAPP_HOST = "server.host",
        MYAPP_PORT = "server.port",
        MYAPP_DB_HOST = "database.host",
        MYAPP_DB_PORT = "database.port",
        MYAPP_DB_NAME = "database.name",
        MYAPP_LOG_LEVEL = "logging.level",
    }
    
    for env_var, config_path in pairs(env_mapping) do
        local value = os.getenv(env_var)
        if value then
            -- Convert port to number
            if config_path:match("port$") then
                value = tonumber(value)
            end
            config:set_nested(config_path, value, "env:" .. env_var)
        end
    end
    
    return self
end

function AppConfig:validate()
    local schema = {
        ["server.host"] = Schema.string(),
        ["server.port"] = Schema.number({min = 1, max = 65535, integer = true}),
        ["database.host"] = Schema.string(),
        ["database.port"] = Schema.number({min = 1, max = 65535, integer = true}),
        ["database.name"] = Schema.string({min_length = 1}),
        ["database.pool_size"] = Schema.number({min = 1, max = 100, integer = true}),
        ["logging.level"] = Schema.string({enum = {"debug", "info", "warn", "error"}}),
    }
    
    return self.config:validate(schema)
end

function AppConfig:get(key, default)
    return self.config:get_nested(key, default)
end

function AppConfig:dump()
    print("Configuration:")
    local function dump_table(t, prefix)
        prefix = prefix or ""
        for k, v in pairs(t) do
            local full_key = prefix == "" and k or (prefix .. "." .. k)
            if type(v) == "table" then
                dump_table(v, full_key)
            else
                local source = self.config:source(full_key) or "default"
                print(string.format("  %s = %s (%s)", full_key, tostring(v), source))
            end
        end
    end
    dump_table(self.config._values)
end

-- Usage
local app_config = AppConfig.new()
app_config:load()

local ok, errors = app_config:validate()
if not ok then
    print("Configuration errors:")
    for _, err in ipairs(errors) do
        print("  " .. err.key .. ": " .. err.error)
    end
    os.exit(1)
end

app_config:dump()

print("\nServer will run on:", 
    app_config:get("server.host"),
    app_config:get("server.port"))
```

---

## Practice Exercises

### Exercise 1: Config Watcher
Watch config file for changes and reload:

```lua
local watcher = ConfigWatcher.new("config.lua")
watcher:on_change(function(new_config)
    print("Config reloaded!")
    apply_config(new_config)
end)
watcher:start()
```

### Exercise 2: Config Diff
Show differences between configurations:

```lua
local diff = config_diff(old_config, new_config)
for _, change in ipairs(diff) do
    print(change.type, change.key, change.old, change.new)
end
```

### Exercise 3: Secure Config
Handle sensitive configuration securely:

```lua
local config = SecureConfig.new()
config:load_encrypted("secrets.enc", key)
local api_key = config:get_secret("api_key")
```

---

## Key Takeaways

1. **Layer configurations** - Multiple sources with priority
2. **Support multiple formats** - Lua, JSON, INI, YAML
3. **Validate early** - Check config at startup
4. **Expand environment vars** - `${VAR}` or `$VAR` syntax
5. **Track sources** - Know where each value came from
6. **Provide good defaults** - App should work out of box

---

## Module Complete!

You've completed Module 6: Building CLI Tools!

**Next Module:** [Module 7: Data Formats & Serialization](../module7/lesson-7.1-json-processing.md)
