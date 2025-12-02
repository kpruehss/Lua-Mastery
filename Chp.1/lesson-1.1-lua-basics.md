# Lesson 1.1: Lua Basics & Script Structure

**Duration:** 45 minutes  
**Prerequisites:** Basic programming familiarity

---

## Learning Objectives

By the end of this lesson, you will:

1. Understand Lua's type system and basic syntax
2. Work with variables and scope
3. Handle input/output operations
4. Write well-structured Lua scripts
5. Use proper error handling with `assert` and `pcall`

---

## Lua's Philosophy

Lua is designed to be:

- **Simple** - Small core language, easy to learn
- **Efficient** - Fast execution, small memory footprint
- **Portable** - Runs anywhere C runs
- **Embeddable** - Easy to integrate into applications

This simplicity means fewer built-in features than TypeScript, but more flexibility in how you structure your code.

---

## Basic Types

Lua has eight basic types:

```lua
-- nil: absence of value
local nothing = nil
print(type(nothing))  -- "nil"

-- boolean: true/false
local enabled = true
local disabled = false
print(type(enabled))  -- "boolean"

-- number: all numbers are doubles (64-bit floats)
local integer = 42
local decimal = 3.14159
local scientific = 6.022e23
local hex = 0xFF  -- 255
print(type(integer))  -- "number"

-- string: immutable text
local single = 'single quotes'
local double = "double quotes"
local multiline = [[
    Multi-line string
    No escape needed for quotes: " '
]]
print(type(single))  -- "string"

-- function: first-class values
local greet = function(name) return "Hello, " .. name end
print(type(greet))  -- "function"

-- table: the only data structure (arrays, dicts, objects)
local data = {1, 2, 3, name = "config"}
print(type(data))  -- "table"

-- userdata: C data (you'll rarely create these directly)
-- thread: coroutines (covered in Module 10)
```

### Type Checking

```lua
local function process(value)
    if type(value) == "string" then
        return value:upper()
    elseif type(value) == "number" then
        return value * 2
    elseif type(value) == "table" then
        return #value  -- length
    else
        return nil
    end
end

print(process("hello"))  -- HELLO
print(process(21))       -- 42
print(process({1,2,3}))  -- 3
```

---

## Variables and Scope

### Local vs Global

**Always use `local`**. This is the single most important Lua convention:

```lua
-- BAD: Creates global variable
name = "Alice"  -- pollutes global namespace!

-- GOOD: Local variable
local name = "Alice"

-- Multiple declarations
local x, y, z = 1, 2, 3

-- Nil by default
local uninitialized
print(uninitialized)  -- nil
```

### Scope Rules

```lua
local outer = "I'm outer"

do
    local inner = "I'm inner"
    print(outer)  -- "I'm outer" (accessible)
    print(inner)  -- "I'm inner"
end

print(outer)  -- "I'm outer"
print(inner)  -- nil (out of scope)

-- Function scope
local function example()
    local scoped = "function-local"
    return scoped
end
```

### Shadowing

```lua
local x = 10

local function demo()
    local x = 20  -- shadows outer x
    print(x)      -- 20
end

demo()
print(x)  -- 10 (unchanged)
```

---

## Operators

### Arithmetic

```lua
local a, b = 10, 3

print(a + b)   -- 13
print(a - b)   -- 7
print(a * b)   -- 30
print(a / b)   -- 3.3333...
print(a // b)  -- 3 (integer division, Lua 5.3+)
print(a % b)   -- 1 (modulo)
print(a ^ b)   -- 1000 (exponentiation)
print(-a)      -- -10 (unary minus)
```

### Comparison

```lua
print(1 == 1)   -- true
print(1 ~= 2)   -- true (not equal uses ~=, not !=)
print(1 < 2)    -- true
print(2 <= 2)   -- true
print(3 > 2)    -- true
print(3 >= 3)   -- true

-- String comparison is lexicographic
print("abc" < "abd")  -- true
```

### Logical

```lua
-- and, or, not (not &&, ||, !)
print(true and false)  -- false
print(true or false)   -- true
print(not true)        -- false

-- Short-circuit evaluation
local x = nil
local y = x or "default"  -- "default"

-- Ternary-like pattern
local max = (a > b) and a or b
```

### String Concatenation

```lua
local first = "Hello"
local second = "World"
local combined = first .. ", " .. second .. "!"
print(combined)  -- "Hello, World!"

-- Numbers are automatically converted
print("Value: " .. 42)  -- "Value: 42"
```

### Length Operator

```lua
local str = "Hello"
print(#str)  -- 5

local arr = {1, 2, 3, 4, 5}
print(#arr)  -- 5

-- Warning: # only works reliably for sequences (no gaps)
local sparse = {[1] = "a", [3] = "c"}
print(#sparse)  -- undefined behavior!
```

---

## Input/Output

### Standard Output

```lua
-- print adds newline and converts to string
print("Hello")
print(1, 2, 3)  -- "1	2	3" (tab-separated)

-- io.write for more control (no newline)
io.write("Enter name: ")
io.write("No newline")
io.write("\n")  -- manual newline

-- Formatted output
local name = "Alice"
local age = 30
print(string.format("Name: %s, Age: %d", name, age))
-- Or using io.write
io.write(string.format("Name: %s, Age: %d\n", name, age))
```

### Standard Input

```lua
-- Read a line
io.write("Enter your name: ")
local name = io.read()  -- reads until newline

-- Read a number
io.write("Enter a number: ")
local num = io.read("*n")  -- reads a number

-- Read entire input
local all = io.read("*a")  -- reads all remaining input

-- Read specific bytes
local chars = io.read(5)  -- reads 5 characters
```

### File I/O (Preview)

```lua
-- Simple file reading
local content = io.open("file.txt", "r")
if content then
    local text = content:read("*a")
    content:close()
    print(text)
end

-- Simple file writing
local file = io.open("output.txt", "w")
if file then
    file:write("Hello, file!\n")
    file:close()
end
```

---

## Command Line Arguments

Arguments are available in the global `arg` table:

```lua
#!/usr/bin/env lua

-- Script: greet.lua
-- Usage: lua greet.lua Alice Bob

-- arg[-1] = interpreter (e.g., "lua")
-- arg[0]  = script name (e.g., "greet.lua")
-- arg[1]  = first argument (e.g., "Alice")
-- arg[2]  = second argument (e.g., "Bob")

print("Script:", arg[0])
print("Arguments:", #arg)

for i = 1, #arg do
    print(string.format("  %d: %s", i, arg[i]))
end
```

---

## Error Handling

### assert()

Use `assert` for conditions that should always be true:

```lua
local function divide(a, b)
    assert(type(a) == "number", "First argument must be a number")
    assert(type(b) == "number", "Second argument must be a number")
    assert(b ~= 0, "Cannot divide by zero")
    return a / b
end

print(divide(10, 2))   -- 5
print(divide(10, 0))   -- Error: Cannot divide by zero
print(divide("x", 2))  -- Error: First argument must be a number
```

### error()

Raise custom errors:

```lua
local function validate_age(age)
    if type(age) ~= "number" then
        error("Age must be a number", 2)  -- 2 = blame caller
    end
    if age < 0 then
        error("Age cannot be negative", 2)
    end
    if age > 150 then
        error("Age seems unrealistic", 2)
    end
    return true
end
```

### pcall() - Protected Call

Handle errors without crashing:

```lua
local function risky_operation(x)
    if x < 0 then
        error("negative value not allowed")
    end
    return x * 2
end

-- pcall returns: success (bool), result or error message
local success, result = pcall(risky_operation, 10)
if success then
    print("Result:", result)  -- Result: 20
else
    print("Error:", result)
end

local success2, result2 = pcall(risky_operation, -5)
if success2 then
    print("Result:", result2)
else
    print("Error:", result2)  -- Error: negative value not allowed
end
```

### xpcall() - With Error Handler

Get stack traces on errors:

```lua
local function error_handler(err)
    return debug.traceback(err, 2)
end

local function dangerous()
    error("something went wrong")
end

local success, result = xpcall(dangerous, error_handler)
if not success then
    print("Caught error with traceback:")
    print(result)
end
```

---

## Script Structure Best Practices

Here's the recommended structure for Lua scripts:

```lua
#!/usr/bin/env lua
-- Script: example.lua
-- Description: Brief description of what this script does
-- Usage: lua example.lua [options] <arguments>

---------------------------------------------------------
-- Configuration / Constants
---------------------------------------------------------

local VERSION = "1.0.0"
local DEFAULT_TIMEOUT = 30

---------------------------------------------------------
-- Helper Functions
---------------------------------------------------------

local function log(level, message)
    local timestamp = os.date("%Y-%m-%d %H:%M:%S")
    io.stderr:write(string.format("[%s] %s: %s\n", timestamp, level, message))
end

local function validate_input(input)
    if not input or input == "" then
        return nil, "Input cannot be empty"
    end
    return input
end

---------------------------------------------------------
-- Core Logic
---------------------------------------------------------

local function process(input)
    local validated, err = validate_input(input)
    if not validated then
        return nil, err
    end
    
    -- Main processing here
    return validated:upper()
end

---------------------------------------------------------
-- Main Entry Point
---------------------------------------------------------

local function main(args)
    -- Parse arguments
    if #args < 1 then
        io.stderr:write("Usage: example.lua <input>\n")
        return 1
    end
    
    local input = args[1]
    
    -- Process
    local result, err = process(input)
    if not result then
        log("ERROR", err)
        return 1
    end
    
    -- Output
    print(result)
    return 0
end

---------------------------------------------------------
-- Run
---------------------------------------------------------

os.exit(main(arg))
```

---

## Real-World Problem: Configuration Validator

**Problem:** Write a script that validates a configuration table, checking for required fields and correct types.

```lua
#!/usr/bin/env lua
-- config_validator.lua

local function validate_config(config)
    local errors = {}
    
    -- Helper to add error
    local function add_error(field, message)
        errors[#errors + 1] = string.format("%s: %s", field, message)
    end
    
    -- Check required fields
    local required = {"host", "port", "database"}
    for _, field in ipairs(required) do
        if config[field] == nil then
            add_error(field, "required field missing")
        end
    end
    
    -- Type checks
    if config.host and type(config.host) ~= "string" then
        add_error("host", "must be a string")
    end
    
    if config.port then
        if type(config.port) ~= "number" then
            add_error("port", "must be a number")
        elseif config.port < 1 or config.port > 65535 then
            add_error("port", "must be between 1 and 65535")
        end
    end
    
    if config.database and type(config.database) ~= "string" then
        add_error("database", "must be a string")
    end
    
    -- Optional field validation
    if config.timeout then
        if type(config.timeout) ~= "number" then
            add_error("timeout", "must be a number")
        elseif config.timeout < 0 then
            add_error("timeout", "must be non-negative")
        end
    end
    
    if config.ssl ~= nil and type(config.ssl) ~= "boolean" then
        add_error("ssl", "must be a boolean")
    end
    
    -- Return result
    if #errors > 0 then
        return false, errors
    end
    return true, nil
end

-- Test cases
local function main()
    local test_configs = {
        -- Valid config
        {
            name = "valid",
            config = {host = "localhost", port = 5432, database = "mydb"}
        },
        -- Missing required field
        {
            name = "missing_port",
            config = {host = "localhost", database = "mydb"}
        },
        -- Invalid type
        {
            name = "invalid_port_type",
            config = {host = "localhost", port = "5432", database = "mydb"}
        },
        -- Port out of range
        {
            name = "port_out_of_range",
            config = {host = "localhost", port = 70000, database = "mydb"}
        },
    }
    
    for _, test in ipairs(test_configs) do
        print(string.format("\nValidating '%s':", test.name))
        local valid, errors = validate_config(test.config)
        if valid then
            print("  ✓ Configuration is valid")
        else
            print("  ✗ Validation errors:")
            for _, err in ipairs(errors) do
                print("    - " .. err)
            end
        end
    end
    
    return 0
end

os.exit(main())
```

**Expected Output:**
```
Validating 'valid':
  ✓ Configuration is valid

Validating 'missing_port':
  ✗ Validation errors:
    - port: required field missing

Validating 'invalid_port_type':
  ✗ Validation errors:
    - port: must be a number

Validating 'port_out_of_range':
  ✗ Validation errors:
    - port: must be between 1 and 65535
```

---

## Practice Exercises

### Exercise 1: Type Checker
Write a function `describe_value(value)` that returns a string describing the value's type and content.

```lua
describe_value(42)        -- "number: 42"
describe_value("hello")   -- "string (5 chars): hello"
describe_value(true)      -- "boolean: true"
describe_value(nil)       -- "nil"
describe_value({1,2,3})   -- "table (3 items)"
```

### Exercise 2: Safe Division
Write a function `safe_divide(a, b)` that returns two values: the result (or nil) and an error message (or nil).

```lua
local result, err = safe_divide(10, 2)
print(result, err)  -- 5, nil

local result2, err2 = safe_divide(10, 0)
print(result2, err2)  -- nil, "division by zero"
```

### Exercise 3: Argument Parser
Write a script that accepts `--name=VALUE` arguments and prints them:

```bash
lua args.lua --name=Alice --age=30 --verbose
# name: Alice
# age: 30
# verbose: true
```

---

## Key Takeaways

1. **Always use `local`** - Global variables are almost never needed
2. **Lua has eight types** - `nil`, `boolean`, `number`, `string`, `function`, `table`, `userdata`, `thread`
3. **Only `nil` and `false` are falsy** - `0`, `""`, and `{}` are all truthy
4. **Use `~=` for not equal** - Not `!=`
5. **Use `and`, `or`, `not`** - Not `&&`, `||`, `!`
6. **Use `..` for concatenation** - Not `+`
7. **`pcall` handles errors gracefully** - Returns success boolean and result/error
8. **Structure scripts with `main()`** - Clean entry point with explicit exit code

---

## Common Pitfalls

1. **Forgetting `local`** creates globals silently
2. **Using `!=` instead of `~=`** for not-equal
3. **Using `+` for string concatenation** instead of `..`
4. **Expecting `0` or `""` to be falsy** - They're truthy in Lua!
5. **Off-by-one with 1-based indexing** - Arrays start at 1
6. **Not checking `pcall` return value** - First return is success boolean

---

## Next Lesson

[Lesson 1.2: Tables - Lua's Universal Data Structure](lesson-1.2-tables.md)

In the next lesson, you'll master Lua's most powerful feature: tables. You'll learn to use them as arrays, dictionaries, objects, and more.
