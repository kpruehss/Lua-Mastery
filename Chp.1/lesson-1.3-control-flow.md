# Lesson 1.3: Control Flow & Error Handling

**Duration:** 45 minutes  
**Prerequisites:** Lessons 1.1, 1.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Master conditional statements and patterns
2. Use all loop types effectively
3. Implement robust error handling
4. Apply the result pattern for error management
5. Write defensive validation code

---

## Conditional Statements

### Basic if/then/else

```lua
local age = 25

if age < 18 then
    print("Minor")
elseif age < 65 then
    print("Adult")
else
    print("Senior")
end

-- Single line is fine for simple cases
if age >= 18 then print("Can vote") end
```

### Truthiness Reminder

Only `false` and `nil` are falsy:

```lua
-- These are all TRUTHY
if 0 then print("0 is truthy") end
if "" then print("empty string is truthy") end
if {} then print("empty table is truthy") end

-- Only these are falsy
if not false then print("false is falsy") end
if not nil then print("nil is falsy") end
```

### Logical Operators for Control Flow

```lua
-- Short-circuit evaluation
local function get_name()
    print("get_name called")
    return "Alice"
end

-- 'and' returns first falsy or last value
local result = true and get_name()  -- calls get_name, result = "Alice"
local result2 = false and get_name()  -- does NOT call get_name, result2 = false

-- 'or' returns first truthy or last value
local name = nil or "default"  -- "default"
local name2 = "Alice" or "default"  -- "Alice"

-- Default value pattern
local function greet(name)
    name = name or "World"
    print("Hello, " .. name)
end

greet()        -- Hello, World
greet("Alice") -- Hello, Alice
```

### Ternary-like Pattern

Lua doesn't have a ternary operator, but you can simulate it:

```lua
-- Pattern: condition and value_if_true or value_if_false
local age = 20
local status = age >= 18 and "adult" or "minor"

-- WARNING: Breaks if true value is false or nil!
local flag = true
local result = flag and false or "default"  -- "default" (wrong!)

-- Safe alternative: explicit if
local function ternary(cond, t, f)
    if cond then return t else return f end
end
local result = ternary(flag, false, "default")  -- false (correct)
```

### Guard Clauses

```lua
-- Instead of nested ifs
local function process_user_bad(user)
    if user then
        if user.active then
            if user.verified then
                -- actual logic here
                return do_something(user)
            else
                return nil, "User not verified"
            end
        else
            return nil, "User not active"
        end
    else
        return nil, "No user provided"
    end
end

-- Use guard clauses (early returns)
local function process_user_good(user)
    if not user then
        return nil, "No user provided"
    end
    
    if not user.active then
        return nil, "User not active"
    end
    
    if not user.verified then
        return nil, "User not verified"
    end
    
    -- Happy path - actual logic here
    return do_something(user)
end
```

---

## Loops

### Numeric For Loop

```lua
-- for var = start, stop, step do
for i = 1, 5 do
    print(i)  -- 1, 2, 3, 4, 5
end

for i = 10, 1, -1 do
    print(i)  -- 10, 9, 8, ..., 1
end

for i = 0, 10, 2 do
    print(i)  -- 0, 2, 4, 6, 8, 10
end

-- Loop variable is local to the loop
for i = 1, 3 do
    print(i)
end
print(i)  -- nil (i is out of scope)
```

### Generic For Loop (Iterators)

```lua
local fruits = {"apple", "banana", "cherry"}

-- ipairs: arrays (integer keys, sequential)
for index, value in ipairs(fruits) do
    print(index, value)
end
-- 1  apple
-- 2  banana
-- 3  cherry

-- pairs: all keys (arbitrary order)
local config = {host = "localhost", port = 8080, debug = true}
for key, value in pairs(config) do
    print(key, value)
end
-- order not guaranteed!

-- Iterating just keys or values
for key in pairs(config) do
    print(key)
end

for _, value in ipairs(fruits) do  -- _ convention for unused
    print(value)
end
```

### While Loop

```lua
local count = 0
while count < 5 do
    print(count)
    count = count + 1
end

-- Infinite loop with break
while true do
    local input = io.read()
    if input == "quit" then
        break
    end
    print("You entered:", input)
end
```

### Repeat-Until Loop

```lua
-- Executes at least once (like do-while)
local count = 0
repeat
    print(count)
    count = count + 1
until count >= 5

-- Variables in repeat block are visible in until condition
repeat
    local line = io.read()
until line == "quit"  -- 'line' is visible here!
```

### Break and Return

```lua
-- break exits the innermost loop
for i = 1, 10 do
    if i > 5 then
        break
    end
    print(i)  -- 1, 2, 3, 4, 5
end

-- return exits the function
local function find_first(arr, predicate)
    for i, v in ipairs(arr) do
        if predicate(v) then
            return i, v
        end
    end
    return nil, nil
end

-- Lua has no 'continue' - use conditionals instead
for i = 1, 10 do
    if i % 2 == 0 then  -- skip even numbers
        -- do nothing (acts like continue)
    else
        print(i)  -- prints odd numbers
    end
end

-- Or use goto (Lua 5.2+) for complex cases
for i = 1, 10 do
    if i % 2 == 0 then
        goto continue
    end
    print(i)
    ::continue::
end
```

---

## Error Handling Patterns

### The Result Pattern

Instead of throwing exceptions, return `value, error`:

```lua
-- Pattern: return result, error_or_nil
local function divide(a, b)
    if b == 0 then
        return nil, "division by zero"
    end
    return a / b, nil
end

-- Usage
local result, err = divide(10, 2)
if err then
    print("Error:", err)
else
    print("Result:", result)  -- 5
end

local result2, err2 = divide(10, 0)
if err2 then
    print("Error:", err2)  -- "division by zero"
end
```

### Chaining Results

```lua
local function read_file(path)
    local file = io.open(path, "r")
    if not file then
        return nil, "cannot open file: " .. path
    end
    local content = file:read("*a")
    file:close()
    return content, nil
end

local function parse_json(content)
    -- Simplified - assume json library
    local ok, result = pcall(json.decode, content)
    if not ok then
        return nil, "invalid JSON: " .. tostring(result)
    end
    return result, nil
end

local function load_config(path)
    local content, err = read_file(path)
    if err then
        return nil, err
    end
    
    local config, err = parse_json(content)
    if err then
        return nil, err
    end
    
    return config, nil
end
```

### Structured Errors

```lua
local function create_error(code, message, details)
    return {
        code = code,
        message = message,
        details = details or {},
        timestamp = os.time(),
    }
end

local function validate_user(user)
    local errors = {}
    
    if not user.name or user.name == "" then
        errors[#errors + 1] = create_error(
            "INVALID_NAME",
            "Name is required"
        )
    end
    
    if not user.email or not user.email:match("@") then
        errors[#errors + 1] = create_error(
            "INVALID_EMAIL",
            "Valid email is required",
            {provided = user.email}
        )
    end
    
    if user.age and user.age < 0 then
        errors[#errors + 1] = create_error(
            "INVALID_AGE",
            "Age cannot be negative",
            {provided = user.age}
        )
    end
    
    if #errors > 0 then
        return nil, errors
    end
    
    return user, nil
end
```

### pcall for Exception-like Errors

```lua
-- Wrap potentially failing code
local function risky_operation()
    -- This might error
    return some_external_library.do_something()
end

local success, result = pcall(risky_operation)
if success then
    print("Result:", result)
else
    print("Error:", result)  -- result is error message when failed
end

-- With arguments
local success, result = pcall(string.format, "%d", "not a number")
-- success = false, result = error message

-- xpcall with error handler for stack traces
local function error_handler(err)
    return debug.traceback(err, 2)
end

local success, result = xpcall(risky_operation, error_handler)
if not success then
    print("Error with traceback:")
    print(result)
end
```

### Assertions

```lua
-- assert(condition, message) - raises error if condition is falsy
local function process(data)
    assert(data, "data is required")
    assert(type(data) == "table", "data must be a table")
    assert(data.items, "data.items is required")
    
    -- Continue processing...
end

-- assert returns the first argument on success
local file = assert(io.open("config.txt", "r"), "Cannot open config")
-- If open fails, raises error with message
-- If succeeds, file = the file handle
```

---

## Defensive Programming

### Input Validation

```lua
local function create_user(params)
    -- Validate structure
    if type(params) ~= "table" then
        return nil, "params must be a table"
    end
    
    -- Validate required fields
    local required = {"name", "email"}
    for _, field in ipairs(required) do
        if params[field] == nil then
            return nil, string.format("missing required field: %s", field)
        end
    end
    
    -- Validate types
    if type(params.name) ~= "string" then
        return nil, "name must be a string"
    end
    
    if type(params.email) ~= "string" then
        return nil, "email must be a string"
    end
    
    -- Validate format
    if #params.name < 2 then
        return nil, "name must be at least 2 characters"
    end
    
    if not params.email:match("^[^@]+@[^@]+%.[^@]+$") then
        return nil, "invalid email format"
    end
    
    -- Validate optional fields
    if params.age ~= nil then
        if type(params.age) ~= "number" then
            return nil, "age must be a number"
        end
        if params.age < 0 or params.age > 150 then
            return nil, "age must be between 0 and 150"
        end
    end
    
    -- Create user with defaults
    return {
        name = params.name,
        email = params.email:lower(),
        age = params.age,
        created_at = os.time(),
        active = true,
    }, nil
end
```

### Safe Table Access

```lua
-- Safe nested access
local function get_nested(t, ...)
    local current = t
    for _, key in ipairs({...}) do
        if type(current) ~= "table" then
            return nil
        end
        current = current[key]
    end
    return current
end

local config = {
    database = {
        primary = {
            host = "localhost",
        },
    },
}

print(get_nested(config, "database", "primary", "host"))  -- "localhost"
print(get_nested(config, "database", "backup", "host"))   -- nil (no error)

-- With default value
local function get_nested_or(t, default, ...)
    local value = get_nested(t, ...)
    if value == nil then
        return default
    end
    return value
end

print(get_nested_or(config, "fallback.example.com", "database", "backup", "host"))
-- "fallback.example.com"
```

---

## Real-World Problem: Build Configuration Validator

**Problem:** Create a comprehensive validator for a build configuration that checks multiple constraints and returns detailed errors.

```lua
#!/usr/bin/env lua
-- build_validator.lua

---------------------------------------------------------
-- Validation Helpers
---------------------------------------------------------

local function is_string(v)
    return type(v) == "string"
end

local function is_number(v)
    return type(v) == "number"
end

local function is_boolean(v)
    return type(v) == "boolean"
end

local function is_table(v)
    return type(v) == "table"
end

local function is_array(t)
    if type(t) ~= "table" then return false end
    local count = 0
    for k in pairs(t) do
        if type(k) ~= "number" then return false end
        count = count + 1
    end
    return count == #t
end

local function contains(arr, value)
    for _, v in ipairs(arr) do
        if v == value then return true end
    end
    return false
end

---------------------------------------------------------
-- Validator
---------------------------------------------------------

local BuildValidator = {}

function BuildValidator.validate(config)
    local errors = {}
    
    local function add_error(path, message)
        errors[#errors + 1] = {
            path = path,
            message = message,
        }
    end
    
    -- Check root is a table
    if not is_table(config) then
        return nil, {{path = "", message = "config must be a table"}}
    end
    
    -- Required: name
    if config.name == nil then
        add_error("name", "required field missing")
    elseif not is_string(config.name) then
        add_error("name", "must be a string")
    elseif #config.name < 1 then
        add_error("name", "cannot be empty")
    elseif not config.name:match("^[a-z][a-z0-9%-]*$") then
        add_error("name", "must be lowercase alphanumeric with hyphens")
    end
    
    -- Required: version
    if config.version == nil then
        add_error("version", "required field missing")
    elseif not is_string(config.version) then
        add_error("version", "must be a string")
    elseif not config.version:match("^%d+%.%d+%.%d+$") then
        add_error("version", "must be semver format (X.Y.Z)")
    end
    
    -- Required: target
    local valid_targets = {"debug", "release", "test"}
    if config.target == nil then
        add_error("target", "required field missing")
    elseif not is_string(config.target) then
        add_error("target", "must be a string")
    elseif not contains(valid_targets, config.target) then
        add_error("target", string.format(
            "must be one of: %s",
            table.concat(valid_targets, ", ")
        ))
    end
    
    -- Optional: optimization (required if target is release)
    if config.target == "release" then
        if config.optimization == nil then
            add_error("optimization", "required when target is 'release'")
        elseif not is_number(config.optimization) then
            add_error("optimization", "must be a number")
        elseif config.optimization < 0 or config.optimization > 3 then
            add_error("optimization", "must be between 0 and 3")
        end
    end
    
    -- Optional: features (array of strings)
    if config.features ~= nil then
        if not is_array(config.features) then
            add_error("features", "must be an array")
        else
            local seen = {}
            for i, feature in ipairs(config.features) do
                local path = string.format("features[%d]", i)
                if not is_string(feature) then
                    add_error(path, "must be a string")
                elseif seen[feature] then
                    add_error(path, string.format("duplicate feature '%s'", feature))
                else
                    seen[feature] = true
                end
            end
        end
    end
    
    -- Optional: dependencies (table of name -> version)
    if config.dependencies ~= nil then
        if not is_table(config.dependencies) then
            add_error("dependencies", "must be a table")
        else
            for name, version in pairs(config.dependencies) do
                local path = string.format("dependencies.%s", name)
                if not is_string(name) then
                    add_error(path, "key must be a string")
                elseif not is_string(version) then
                    add_error(path, "version must be a string")
                elseif not version:match("^[%^~]?%d+%.%d+%.%d+$") then
                    add_error(path, "version must be semver with optional ^ or ~")
                end
            end
        end
    end
    
    -- Optional: env (table)
    if config.env ~= nil then
        if not is_table(config.env) then
            add_error("env", "must be a table")
        else
            for key, value in pairs(config.env) do
                local path = string.format("env.%s", key)
                if not is_string(key) then
                    add_error(path, "key must be a string")
                elseif not is_string(value) and not is_number(value) and not is_boolean(value) then
                    add_error(path, "value must be string, number, or boolean")
                end
            end
        end
    end
    
    -- Cross-field validation
    if config.target == "test" and config.env then
        if config.env.NODE_ENV ~= "test" and config.env.NODE_ENV ~= nil then
            add_error("env.NODE_ENV", "should be 'test' when target is 'test'")
        end
    end
    
    if #errors > 0 then
        return nil, errors
    end
    
    return config, nil
end

---------------------------------------------------------
-- Test Runner
---------------------------------------------------------

local function run_tests()
    local tests = {
        {
            name = "Valid minimal config",
            config = {
                name = "my-app",
                version = "1.0.0",
                target = "debug",
            },
            expect_valid = true,
        },
        {
            name = "Valid release config",
            config = {
                name = "my-app",
                version = "2.1.0",
                target = "release",
                optimization = 2,
                features = {"auth", "logging"},
                dependencies = {
                    lodash = "^4.17.0",
                    express = "~4.18.0",
                },
            },
            expect_valid = true,
        },
        {
            name = "Missing required fields",
            config = {},
            expect_valid = false,
            expect_errors = {"name", "version", "target"},
        },
        {
            name = "Invalid name format",
            config = {
                name = "My App",  -- invalid: uppercase, space
                version = "1.0.0",
                target = "debug",
            },
            expect_valid = false,
            expect_errors = {"name"},
        },
        {
            name = "Invalid version format",
            config = {
                name = "my-app",
                version = "v1.0",  -- invalid: has 'v', missing patch
                target = "debug",
            },
            expect_valid = false,
            expect_errors = {"version"},
        },
        {
            name = "Release without optimization",
            config = {
                name = "my-app",
                version = "1.0.0",
                target = "release",
                -- missing optimization
            },
            expect_valid = false,
            expect_errors = {"optimization"},
        },
        {
            name = "Duplicate features",
            config = {
                name = "my-app",
                version = "1.0.0",
                target = "debug",
                features = {"auth", "logging", "auth"},  -- duplicate
            },
            expect_valid = false,
            expect_errors = {"features[3]"},
        },
    }
    
    local passed = 0
    local failed = 0
    
    for _, test in ipairs(tests) do
        local config, errors = BuildValidator.validate(test.config)
        local is_valid = config ~= nil
        
        local test_passed = true
        local failure_reason = nil
        
        if is_valid ~= test.expect_valid then
            test_passed = false
            failure_reason = string.format(
                "expected %s, got %s",
                test.expect_valid and "valid" or "invalid",
                is_valid and "valid" or "invalid"
            )
        elseif not is_valid and test.expect_errors then
            -- Check that expected error paths are present
            local error_paths = {}
            for _, err in ipairs(errors) do
                error_paths[err.path] = true
            end
            for _, expected_path in ipairs(test.expect_errors) do
                if not error_paths[expected_path] then
                    test_passed = false
                    failure_reason = string.format(
                        "expected error at '%s' but not found",
                        expected_path
                    )
                    break
                end
            end
        end
        
        if test_passed then
            passed = passed + 1
            print(string.format("✓ %s", test.name))
        else
            failed = failed + 1
            print(string.format("✗ %s: %s", test.name, failure_reason))
            if errors then
                for _, err in ipairs(errors) do
                    print(string.format("    - %s: %s", err.path, err.message))
                end
            end
        end
    end
    
    print(string.format("\n%d passed, %d failed", passed, failed))
    return failed == 0
end

---------------------------------------------------------
-- Main
---------------------------------------------------------

local function main()
    print("Build Configuration Validator Tests\n")
    local success = run_tests()
    return success and 0 or 1
end

os.exit(main())
```

---

## Practice Exercises

### Exercise 1: Safe Division Chain
Create a function that chains multiple divisions, returning the first error encountered:

```lua
local result, err = chain_divide(100, {2, 5, 0, 2})
-- err = "division by zero at step 3"
```

### Exercise 2: Retry with Backoff
Implement a retry function that attempts an operation multiple times with exponential backoff:

```lua
local result, err = retry(function()
    return http.get("http://example.com")
end, {max_attempts = 3, initial_delay = 1})
```

### Exercise 3: Schema Validator
Create a reusable schema validator:

```lua
local schema = {
    name = {type = "string", required = true, min_length = 2},
    age = {type = "number", min = 0, max = 150},
    email = {type = "string", pattern = "^[^@]+@[^@]+%.[^@]+$"},
}

local data = {name = "Al", age = 25, email = "al@example.com"}
local valid, errors = validate_schema(data, schema)
```

---

## Key Takeaways

1. **Use guard clauses** - Early returns make code readable
2. **Only `false` and `nil` are falsy** - `0` and `""` are truthy!
3. **Result pattern over exceptions** - Return `value, error`
4. **`pcall` wraps risky operations** - Converts errors to return values
5. **Validate early and thoroughly** - Don't trust input
6. **No built-in `continue`** - Use conditionals or `goto`
7. **`repeat-until` variables are visible** - Scoping quirk

---

## Common Pitfalls

1. **Forgetting `0` is truthy** - `if 0 then` executes!
2. **Ternary with false values** - `cond and false or default` breaks
3. **Modifying arrays during iteration** - Undefined behavior
4. **Not checking `pcall` success** - First return is boolean
5. **Ignoring returned errors** - Always check the error return

---

## Next Module

[Module 2: Functions & Functional Patterns](../module2/lesson-2.1-functions-closures.md)

You've completed the foundations! Next, you'll master Lua's powerful function capabilities, including closures, higher-order functions, and composition patterns.
