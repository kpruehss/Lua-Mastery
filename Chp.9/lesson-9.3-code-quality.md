# Lesson 9.3: Code Quality & Static Analysis

**Duration:** 45 minutes  
**Prerequisites:** Lessons 9.1, 9.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Use Luacheck for static analysis
2. Generate code coverage reports
3. Write documentation with LDoc
4. Implement type annotations

---

## Luacheck

### Installation and Basic Usage

```bash
luarocks install luacheck
luacheck src/ spec/
```

### Configuration File

```lua
-- .luacheckrc
std = "lua54"

globals = {
    "vim",      -- Neovim global
    "love",     -- LÖVE2D global
}

read_globals = {
    "describe", "it", "before_each", "after_each",  -- Busted
    "assert", "spy", "stub", "mock",
}

ignore = {
    "212",  -- Unused argument
    "213",  -- Unused loop variable
}

files["spec/"] = {
    std = "+busted",
}

files["src/config.lua"] = {
    ignore = {"111"},  -- Setting undefined global
}

max_line_length = 120
max_code_line_length = 100
max_comment_line_length = 150
```

### Common Warnings

```lua
-- W111: Setting undefined global
foo = 1  -- Should be: local foo = 1

-- W112: Mutating undefined global
table.insert(undefined_table, 1)

-- W211: Unused local variable
local unused = compute()  -- Never used

-- W212: Unused argument
local function greet(name, age)  -- age unused
    print("Hello, " .. name)
end

-- W213: Unused loop variable
for i, v in ipairs(list) do  -- i unused
    print(v)
end

-- W311: Value assigned is unused
local x = 1
x = 2  -- First assignment unused
print(x)

-- W411: Redefining local
local x = 1
local x = 2  -- Shadows previous

-- W421: Shadowing definition
local function outer()
    local x = 1
    local function inner()
        local x = 2  -- Shadows outer x
    end
end
```

---

## Code Coverage

### Using LuaCov

```bash
luarocks install luacov
busted --coverage
luacov
cat luacov.report.out
```

### Configuration

```lua
-- .luacov
return {
    include = {
        "src/",
    },
    exclude = {
        "spec/",
        "vendor/",
    },
    statsfile = "luacov.stats.out",
    reportfile = "luacov.report.out",
}
```

### Coverage Report

```
==============================================================================
File                    Hits Missed Coverage
==============================================================================
src/utils.lua           45   5      90.00%
src/parser.lua          120  30     80.00%
src/validator.lua       60   0      100.00%
------------------------------------------------------------------------------
Total                   225  35     86.54%
==============================================================================
```

---

## Documentation with LDoc

### Installation

```bash
luarocks install ldoc
```

### Documenting Code

```lua
--- A utility module for string operations.
-- @module string_utils
-- @author Your Name
-- @license MIT

local M = {}

--- Trim whitespace from both ends of a string.
-- @tparam string s The input string
-- @treturn string The trimmed string
-- @usage
-- local trimmed = string_utils.trim("  hello  ")
-- -- returns "hello"
function M.trim(s)
    return s:match("^%s*(.-)%s*$")
end

--- Split a string by delimiter.
-- @tparam string s The input string
-- @tparam[opt=","] string delimiter The delimiter to split on
-- @treturn {string,...} Array of parts
-- @raise Error if s is not a string
function M.split(s, delimiter)
    delimiter = delimiter or ","
    local parts = {}
    for part in s:gmatch("[^" .. delimiter .. "]+") do
        parts[#parts + 1] = part
    end
    return parts
end

--- Configuration options for the formatter.
-- @table FormatterOptions
-- @field width number Maximum line width (default: 80)
-- @field indent string Indentation string (default: "  ")
-- @field preserve_newlines boolean Keep existing newlines

--- Create a new formatter.
-- @tparam FormatterOptions opts Configuration options
-- @treturn Formatter A new formatter instance
function M.create_formatter(opts)
    -- implementation
end

return M
```

### Generate Documentation

```bash
ldoc src/ -d docs/
```

---

## Type Annotations (EmmyLua/LuaLS)

```lua
---@class User
---@field id number Unique identifier
---@field name string User's display name
---@field email string Email address
---@field created_at number Unix timestamp

---@class UserRepository
---@field db Database Database connection
local UserRepository = {}

---Create a new user
---@param data {name: string, email: string} User data
---@return User user The created user
---@return string? error Error message if failed
function UserRepository:create(data)
    -- implementation
end

---Find user by ID
---@param id number User ID
---@return User? user The user or nil if not found
function UserRepository:find(id)
    -- implementation
end

---Find users matching criteria
---@param criteria {name?: string, email?: string} Search criteria
---@param opts? {limit?: number, offset?: number} Pagination options
---@return User[] users List of matching users
function UserRepository:find_all(criteria, opts)
    -- implementation
end

---@alias LogLevel "debug"|"info"|"warn"|"error"

---Log a message
---@param level LogLevel The log level
---@param message string The message to log
---@param context? table Additional context
function log(level, message, context)
    -- implementation
end

---@generic T
---@param list T[] Input list
---@param predicate fun(item: T): boolean Filter function
---@return T[] Filtered list
function filter(list, predicate)
    local result = {}
    for _, item in ipairs(list) do
        if predicate(item) then
            result[#result + 1] = item
        end
    end
    return result
end
```

---

## Quality Checklist

```lua
-- quality_check.lua
local function check_file(path)
    local issues = {}
    local line_num = 0
    
    for line in io.lines(path) do
        line_num = line_num + 1
        
        -- Line length
        if #line > 120 then
            issues[#issues + 1] = {
                line = line_num,
                type = "warning",
                message = "Line exceeds 120 characters",
            }
        end
        
        -- Trailing whitespace
        if line:match("%s+$") then
            issues[#issues + 1] = {
                line = line_num,
                type = "style",
                message = "Trailing whitespace",
            }
        end
        
        -- TODO/FIXME comments
        if line:match("TODO") or line:match("FIXME") then
            issues[#issues + 1] = {
                line = line_num,
                type = "info",
                message = "Contains TODO/FIXME",
            }
        end
        
        -- Print statements (debug code)
        if line:match("^%s*print%(") then
            issues[#issues + 1] = {
                line = line_num,
                type = "warning",
                message = "Debug print statement",
            }
        end
    end
    
    return issues
end
```

---

## Module Complete!

You've completed Module 9: Testing & Quality!

**Next Module:** [Module 10: Advanced Topics](../module10/lesson-10.1-coroutines.md)
