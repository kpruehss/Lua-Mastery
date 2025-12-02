# Lesson 2.1: Functions & Closures

**Duration:** 60 minutes  
**Prerequisites:** Module 1

---

## Learning Objectives

By the end of this lesson, you will:

1. Understand functions as first-class values
2. Master closure mechanics and lexical scoping
3. Create function factories
4. Use closures for encapsulation
5. Apply common closure patterns

---

## Functions as First-Class Values

In Lua, functions are values like any other:

```lua
-- Functions can be assigned to variables
local greet = function(name)
    return "Hello, " .. name
end

-- Syntactic sugar (equivalent)
local function greet(name)
    return "Hello, " .. name
end

-- Functions can be stored in tables
local operations = {
    add = function(a, b) return a + b end,
    sub = function(a, b) return a - b end,
    mul = function(a, b) return a * b end,
    div = function(a, b) return a / b end,
}

print(operations.add(2, 3))  -- 5
print(operations["mul"](4, 5))  -- 20

-- Functions can be passed as arguments
local function apply(fn, a, b)
    return fn(a, b)
end

print(apply(operations.add, 10, 20))  -- 30

-- Functions can be returned from functions
local function make_adder(x)
    return function(y)
        return x + y
    end
end

local add5 = make_adder(5)
print(add5(10))  -- 15
print(add5(20))  -- 25
```

---

## Function Syntax Variations

```lua
-- Named function (local)
local function square(x)
    return x * x
end

-- Anonymous function assigned to variable
local cube = function(x)
    return x * x * x
end

-- Method syntax (colon)
local obj = {value = 10}

function obj:double()  -- self is implicit
    return self.value * 2
end

function obj.triple(self)  -- self is explicit
    return self.value * 3
end

print(obj:double())    -- 20
print(obj.triple(obj)) -- 30

-- Immediately invoked function (IIFE)
local result = (function(x)
    return x * x
end)(5)
print(result)  -- 25
```

---

## Closures

A closure is a function that captures variables from its enclosing scope:

```lua
local function make_counter()
    local count = 0  -- captured by inner function
    
    return function()
        count = count + 1
        return count
    end
end

local counter1 = make_counter()
local counter2 = make_counter()

print(counter1())  -- 1
print(counter1())  -- 2
print(counter1())  -- 3

print(counter2())  -- 1 (separate count!)
print(counter2())  -- 2

print(counter1())  -- 4 (continues from where it left off)
```

### Lexical Scoping

Variables are resolved based on where functions are *defined*, not where they're *called*:

```lua
local x = 10

local function outer()
    local x = 20
    
    local function inner()
        return x  -- captures x from outer, not global
    end
    
    return inner
end

local fn = outer()
print(fn())  -- 20 (not 10!)

-- Even if we change the global x
x = 999
print(fn())  -- still 20!
```

### Multiple Closures Sharing State

```lua
local function make_account(initial_balance)
    local balance = initial_balance
    
    local function deposit(amount)
        balance = balance + amount
        return balance
    end
    
    local function withdraw(amount)
        if amount > balance then
            return nil, "insufficient funds"
        end
        balance = balance - amount
        return balance
    end
    
    local function get_balance()
        return balance
    end
    
    return {
        deposit = deposit,
        withdraw = withdraw,
        get_balance = get_balance,
    }
end

local account = make_account(100)
print(account.get_balance())  -- 100
print(account.deposit(50))    -- 150
print(account.withdraw(30))   -- 120

local _, err = account.withdraw(200)
print(err)  -- "insufficient funds"
```

---

## Function Factories

### Creating Specialized Functions

```lua
-- Multiplier factory
local function make_multiplier(factor)
    return function(x)
        return x * factor
    end
end

local double = make_multiplier(2)
local triple = make_multiplier(3)
local times_ten = make_multiplier(10)

print(double(5))     -- 10
print(triple(5))     -- 15
print(times_ten(5))  -- 50

-- Validator factory
local function make_range_validator(min, max)
    return function(value)
        if type(value) ~= "number" then
            return false, "not a number"
        end
        if value < min then
            return false, string.format("must be >= %d", min)
        end
        if value > max then
            return false, string.format("must be <= %d", max)
        end
        return true
    end
end

local validate_percentage = make_range_validator(0, 100)
local validate_port = make_range_validator(1, 65535)

print(validate_percentage(50))   -- true
print(validate_percentage(150))  -- false, "must be <= 100"
print(validate_port(8080))       -- true
print(validate_port(0))          -- false, "must be >= 1"
```

### Formatter Factory

```lua
local function make_formatter(template)
    -- Parse template once at creation time
    local parts = {}
    local last_end = 1
    
    for start, name, stop in template:gmatch("(){{(%w+)}}()") do
        if start > last_end then
            parts[#parts + 1] = {type = "literal", value = template:sub(last_end, start - 1)}
        end
        parts[#parts + 1] = {type = "variable", name = name}
        last_end = stop
    end
    
    if last_end <= #template then
        parts[#parts + 1] = {type = "literal", value = template:sub(last_end)}
    end
    
    -- Return formatter function
    return function(data)
        local result = {}
        for _, part in ipairs(parts) do
            if part.type == "literal" then
                result[#result + 1] = part.value
            else
                result[#result + 1] = tostring(data[part.name] or "")
            end
        end
        return table.concat(result)
    end
end

local greeting = make_formatter("Hello, {{name}}! You have {{count}} messages.")
print(greeting({name = "Alice", count = 5}))
-- "Hello, Alice! You have 5 messages."

local email = make_formatter("Dear {{title}} {{surname}},\n\n{{body}}\n\nBest regards")
print(email({title = "Dr.", surname = "Smith", body = "Thank you for your inquiry."}))
```

---

## Closure Patterns

### Memoization

```lua
local function memoize(fn)
    local cache = {}
    
    return function(...)
        local args = {...}
        local key = table.concat(args, "\0")  -- simple key for primitive args
        
        if cache[key] == nil then
            cache[key] = fn(...)
        end
        
        return cache[key]
    end
end

-- Expensive function
local function slow_fib(n)
    if n < 2 then return n end
    return slow_fib(n - 1) + slow_fib(n - 2)
end

-- Memoized version
local fib = memoize(function(n)
    if n < 2 then return n end
    return fib(n - 1) + fib(n - 2)  -- recursive calls also memoized
end)

-- Compare performance
local start = os.clock()
print(slow_fib(30))  -- slow
print(string.format("slow_fib: %.3f seconds", os.clock() - start))

start = os.clock()
print(fib(30))  -- fast
print(string.format("memoized: %.3f seconds", os.clock() - start))
```

### Once (Run Only Once)

```lua
local function once(fn)
    local called = false
    local result
    
    return function(...)
        if not called then
            result = fn(...)
            called = true
        end
        return result
    end
end

local initialize = once(function()
    print("Initializing...")
    return {initialized = true, timestamp = os.time()}
end)

local config1 = initialize()  -- prints "Initializing..."
local config2 = initialize()  -- no output
local config3 = initialize()  -- no output

print(config1 == config2)  -- true (same object)
```

### Debounce

```lua
local function debounce(fn, delay)
    local last_call = 0
    
    return function(...)
        local now = os.clock()
        if now - last_call >= delay then
            last_call = now
            return fn(...)
        end
        return nil, "debounced"
    end
end

local save = debounce(function(data)
    print("Saving:", data)
    return true
end, 1.0)  -- 1 second delay

print(save("data1"))  -- Saving: data1, true
print(save("data2"))  -- nil, "debounced" (too soon)
-- wait 1 second...
print(save("data3"))  -- Saving: data3, true
```

### Partial Application

```lua
local function partial(fn, ...)
    local bound_args = {...}
    
    return function(...)
        local all_args = {}
        for _, v in ipairs(bound_args) do
            all_args[#all_args + 1] = v
        end
        for _, v in ipairs({...}) do
            all_args[#all_args + 1] = v
        end
        return fn(table.unpack(all_args))
    end
end

local function greet(greeting, name, punctuation)
    return greeting .. ", " .. name .. punctuation
end

local hello = partial(greet, "Hello")
local hello_world = partial(hello, "World")

print(hello("Alice", "!"))       -- Hello, Alice!
print(hello_world("!!!"))        -- Hello, World!!!
```

---

## Real-World Problem: Configurable Logging System

**Problem:** Build a flexible logging system using closures for configuration and log level filtering.

```lua
#!/usr/bin/env lua
-- logger.lua

---------------------------------------------------------
-- Log Levels
---------------------------------------------------------

local LOG_LEVELS = {
    DEBUG = 1,
    INFO = 2,
    WARN = 3,
    ERROR = 4,
    FATAL = 5,
}

local LEVEL_NAMES = {}
for name, level in pairs(LOG_LEVELS) do
    LEVEL_NAMES[level] = name
end

---------------------------------------------------------
-- Formatters (closure factories)
---------------------------------------------------------

local function make_simple_formatter()
    return function(level, message, context)
        return string.format("[%s] %s", LEVEL_NAMES[level], message)
    end
end

local function make_detailed_formatter(include_context)
    return function(level, message, context)
        local timestamp = os.date("%Y-%m-%d %H:%M:%S")
        local base = string.format(
            "[%s] %s: %s",
            timestamp,
            LEVEL_NAMES[level],
            message
        )
        
        if include_context and context and next(context) then
            local parts = {}
            for k, v in pairs(context) do
                parts[#parts + 1] = string.format("%s=%s", k, tostring(v))
            end
            base = base .. " {" .. table.concat(parts, ", ") .. "}"
        end
        
        return base
    end
end

local function make_json_formatter()
    return function(level, message, context)
        local entry = {
            timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            level = LEVEL_NAMES[level],
            message = message,
        }
        
        if context then
            for k, v in pairs(context) do
                entry[k] = v
            end
        end
        
        -- Simple JSON encoding
        local parts = {}
        for k, v in pairs(entry) do
            local value
            if type(v) == "string" then
                value = '"' .. v:gsub('"', '\\"') .. '"'
            elseif type(v) == "number" or type(v) == "boolean" then
                value = tostring(v)
            else
                value = '"' .. tostring(v) .. '"'
            end
            parts[#parts + 1] = string.format('"%s":%s', k, value)
        end
        
        return "{" .. table.concat(parts, ",") .. "}"
    end
end

---------------------------------------------------------
-- Writers (closure factories)
---------------------------------------------------------

local function make_console_writer(stream)
    stream = stream or io.stderr
    
    return function(formatted_message)
        stream:write(formatted_message .. "\n")
        stream:flush()
    end
end

local function make_file_writer(path)
    return function(formatted_message)
        local file = io.open(path, "a")
        if file then
            file:write(formatted_message .. "\n")
            file:close()
        end
    end
end

local function make_multi_writer(writers)
    return function(formatted_message)
        for _, writer in ipairs(writers) do
            writer(formatted_message)
        end
    end
end

---------------------------------------------------------
-- Logger Factory
---------------------------------------------------------

local function create_logger(config)
    config = config or {}
    
    local min_level = config.level or LOG_LEVELS.INFO
    local formatter = config.formatter or make_simple_formatter()
    local writer = config.writer or make_console_writer()
    local context = config.context or {}
    
    -- Internal log function
    local function log(level, message, extra_context)
        if level < min_level then
            return false
        end
        
        -- Merge contexts
        local merged_context = {}
        for k, v in pairs(context) do
            merged_context[k] = v
        end
        if extra_context then
            for k, v in pairs(extra_context) do
                merged_context[k] = v
            end
        end
        
        local formatted = formatter(level, message, merged_context)
        writer(formatted)
        return true
    end
    
    -- Create child logger with additional context
    local function child(additional_context)
        local new_context = {}
        for k, v in pairs(context) do
            new_context[k] = v
        end
        for k, v in pairs(additional_context) do
            new_context[k] = v
        end
        
        return create_logger({
            level = min_level,
            formatter = formatter,
            writer = writer,
            context = new_context,
        })
    end
    
    -- Return logger interface
    return {
        debug = function(msg, ctx) return log(LOG_LEVELS.DEBUG, msg, ctx) end,
        info = function(msg, ctx) return log(LOG_LEVELS.INFO, msg, ctx) end,
        warn = function(msg, ctx) return log(LOG_LEVELS.WARN, msg, ctx) end,
        error = function(msg, ctx) return log(LOG_LEVELS.ERROR, msg, ctx) end,
        fatal = function(msg, ctx) return log(LOG_LEVELS.FATAL, msg, ctx) end,
        child = child,
        LOG_LEVELS = LOG_LEVELS,
    }
end

---------------------------------------------------------
-- Convenience Constructors
---------------------------------------------------------

local Logger = {
    create = create_logger,
    
    simple = function(level)
        return create_logger({
            level = level or LOG_LEVELS.INFO,
            formatter = make_simple_formatter(),
        })
    end,
    
    detailed = function(level)
        return create_logger({
            level = level or LOG_LEVELS.DEBUG,
            formatter = make_detailed_formatter(true),
        })
    end,
    
    json = function(level)
        return create_logger({
            level = level or LOG_LEVELS.INFO,
            formatter = make_json_formatter(),
        })
    end,
    
    -- Export factories for custom configurations
    formatters = {
        simple = make_simple_formatter,
        detailed = make_detailed_formatter,
        json = make_json_formatter,
    },
    
    writers = {
        console = make_console_writer,
        file = make_file_writer,
        multi = make_multi_writer,
    },
    
    LOG_LEVELS = LOG_LEVELS,
}

---------------------------------------------------------
-- Demo
---------------------------------------------------------

local function main()
    print("=== Simple Logger ===")
    local simple_log = Logger.simple()
    simple_log.debug("This won't show")  -- below INFO level
    simple_log.info("Application started")
    simple_log.warn("Deprecated API usage")
    simple_log.error("Connection failed")
    
    print("\n=== Detailed Logger ===")
    local detailed_log = Logger.detailed(LOG_LEVELS.DEBUG)
    detailed_log.debug("Debug message", {module = "auth"})
    detailed_log.info("User logged in", {user_id = 123, ip = "192.168.1.1"})
    detailed_log.error("Database error", {query = "SELECT *", duration_ms = 500})
    
    print("\n=== JSON Logger ===")
    local json_log = Logger.json()
    json_log.info("Request received", {method = "GET", path = "/api/users"})
    json_log.error("Validation failed", {field = "email", value = "invalid"})
    
    print("\n=== Child Logger ===")
    local request_log = detailed_log.child({request_id = "abc-123"})
    request_log.info("Processing request")
    request_log.info("Query executed", {table = "users"})
    request_log.info("Request complete", {status = 200})
    
    return 0
end

os.exit(main())
```

---

## Practice Exercises

### Exercise 1: Rate Limiter
Create a rate limiter closure that allows N calls per time window:

```lua
local limiter = make_rate_limiter(5, 60)  -- 5 calls per 60 seconds
print(limiter())  -- true
print(limiter())  -- true
-- ... 3 more calls
print(limiter())  -- false, "rate limit exceeded"
```

### Exercise 2: State Machine
Create a state machine using closures:

```lua
local traffic_light = make_state_machine({
    initial = "red",
    transitions = {
        {from = "red", to = "green", action = "timer"},
        {from = "green", to = "yellow", action = "timer"},
        {from = "yellow", to = "red", action = "timer"},
    }
})

print(traffic_light.state())     -- "red"
traffic_light.trigger("timer")
print(traffic_light.state())     -- "green"
```

### Exercise 3: Event Emitter
Build an event emitter with closures:

```lua
local emitter = make_emitter()
emitter.on("data", function(x) print("Got:", x) end)
emitter.on("data", function(x) print("Also got:", x) end)
emitter.emit("data", "hello")
-- Got: hello
-- Also got: hello
```

---

## Key Takeaways

1. **Functions are values** - Store, pass, return them freely
2. **Closures capture variables** - Not just values, the actual variables
3. **Lexical scoping** - Variables resolve where defined, not called
4. **Factories create specialized functions** - Powerful pattern for reuse
5. **Closures enable encapsulation** - Private state without classes
6. **Memoization caches results** - Great for expensive pure functions

---

## Common Pitfalls

1. **Capturing loop variables** - All closures get the same variable
   ```lua
   -- Wrong: all functions return 4
   local fns = {}
   for i = 1, 3 do
       fns[i] = function() return i end
   end
   -- Fix: create new scope
   for i = 1, 3 do
       local j = i
       fns[i] = function() return j end
   end
   ```

2. **Forgetting closures share state** - Mutations affect all users
3. **Memory leaks** - Closures keep references alive
4. **Upvalue limits** - Max ~200 upvalues per function

---

## Next Lesson

[Lesson 2.2: Higher-Order Functions & Composition](lesson-2.2-higher-order-composition.md)

Next, you'll learn to use and create higher-order functions, building powerful function pipelines.
