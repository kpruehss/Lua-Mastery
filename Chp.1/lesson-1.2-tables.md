# Lesson 1.2: Tables - Lua's Universal Data Structure

**Duration:** 60 minutes  
**Prerequisites:** Lesson 1.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Use tables as arrays (sequences)
2. Use tables as dictionaries (maps)
3. Understand reference semantics
4. Work with nested tables
5. Apply common table operations and patterns

---

## Tables: The Only Data Structure

In Lua, tables are the only compound data structure. They serve as:

- Arrays (sequences with integer keys)
- Dictionaries (key-value maps)
- Objects (data + methods)
- Namespaces (modules)
- Sets, queues, stacks, etc.

This simplicity is powerful once you understand it.

---

## Tables as Arrays

Arrays in Lua are tables with sequential integer keys starting at 1:

```lua
-- Creating arrays
local fruits = {"apple", "banana", "cherry"}  -- indices 1, 2, 3

-- Equivalent to:
local fruits_explicit = {
    [1] = "apple",
    [2] = "banana",
    [3] = "cherry",
}

-- Accessing elements (1-based!)
print(fruits[1])  -- "apple"
print(fruits[2])  -- "banana"
print(fruits[0])  -- nil (no index 0!)

-- Length operator
print(#fruits)  -- 3

-- Adding elements
fruits[4] = "date"
fruits[#fruits + 1] = "elderberry"  -- append pattern

-- Removing last element
fruits[#fruits] = nil
```

### Iterating Arrays

```lua
local numbers = {10, 20, 30, 40, 50}

-- Numeric for loop (preferred for arrays)
for i = 1, #numbers do
    print(i, numbers[i])
end

-- ipairs iterator (stops at first nil)
for index, value in ipairs(numbers) do
    print(index, value)
end

-- Reverse iteration
for i = #numbers, 1, -1 do
    print(i, numbers[i])
end
```

### Array Operations

```lua
-- table.insert: Add element
local arr = {1, 2, 3}
table.insert(arr, 4)      -- append: {1, 2, 3, 4}
table.insert(arr, 2, 99)  -- insert at index 2: {1, 99, 2, 3, 4}

-- table.remove: Remove element
local removed = table.remove(arr)     -- remove last, returns it
local removed2 = table.remove(arr, 2) -- remove at index 2, returns it

-- table.concat: Join into string
local words = {"Hello", "World"}
print(table.concat(words, " "))  -- "Hello World"
print(table.concat(words, ", ")) -- "Hello, World"

-- table.sort: Sort in place
local nums = {3, 1, 4, 1, 5, 9, 2, 6}
table.sort(nums)  -- {1, 1, 2, 3, 4, 5, 6, 9}

-- Custom sort
local people = {
    {name = "Alice", age = 30},
    {name = "Bob", age = 25},
    {name = "Charlie", age = 35},
}
table.sort(people, function(a, b)
    return a.age < b.age
end)
-- Now sorted by age ascending
```

---

## Tables as Dictionaries

Dictionaries use string (or any non-nil) keys:

```lua
-- Creating dictionaries
local person = {
    name = "Alice",
    age = 30,
    email = "alice@example.com",
}

-- Equivalent to:
local person_explicit = {
    ["name"] = "Alice",
    ["age"] = 30,
    ["email"] = "alice@example.com",
}

-- Accessing values
print(person.name)       -- "Alice" (dot syntax)
print(person["name"])    -- "Alice" (bracket syntax)

-- Dynamic keys require brackets
local key = "age"
print(person[key])       -- 30

-- Keys with special characters need brackets
local config = {
    ["content-type"] = "application/json",
    ["max-age"] = 3600,
}
print(config["content-type"])
-- config.content-type would be a syntax error!

-- Adding/modifying
person.city = "Seattle"
person.age = 31

-- Removing
person.email = nil
```

### Iterating Dictionaries

```lua
local config = {
    host = "localhost",
    port = 8080,
    debug = true,
}

-- pairs iterator (arbitrary order!)
for key, value in pairs(config) do
    print(key, value)
end

-- Note: Order is NOT guaranteed with pairs()
-- Each run might produce different order!

-- Checking for key existence
if config.debug then
    print("Debug mode enabled")
end

if config.missing == nil then
    print("Key 'missing' does not exist")
end
```

### Keys Can Be Any Value

```lua
-- Numbers as keys
local sparse = {
    [100] = "hundred",
    [1000] = "thousand",
}

-- Tables as keys (by reference)
local key_table = {id = 1}
local data = {
    [key_table] = "value for this specific table",
}
print(data[key_table])  -- "value for this specific table"

-- Functions as keys
local fn = function() end
local callbacks = {
    [fn] = "callback registered",
}

-- Mixed keys
local mixed = {
    "first",           -- [1] = "first"
    "second",          -- [2] = "second"
    name = "config",   -- ["name"] = "config"
    [99] = "ninety-nine",
}
```

---

## Reference Semantics

Tables are passed and assigned by reference, not copied:

```lua
-- Assignment copies reference, not value
local original = {x = 10, y = 20}
local reference = original  -- same table!

reference.x = 999
print(original.x)  -- 999 (original modified!)

-- Function arguments are references too
local function modify(t)
    t.value = "modified"
end

local data = {value = "original"}
modify(data)
print(data.value)  -- "modified"
```

### Shallow Copy

```lua
local function shallow_copy(t)
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = v
    end
    return copy
end

local original = {a = 1, b = 2}
local copied = shallow_copy(original)

copied.a = 999
print(original.a)  -- 1 (original unchanged)
```

### Deep Copy

```lua
local function deep_copy(t)
    if type(t) ~= "table" then
        return t
    end
    
    local copy = {}
    for k, v in pairs(t) do
        copy[deep_copy(k)] = deep_copy(v)
    end
    return copy
end

local original = {
    a = 1,
    nested = {x = 10, y = 20},
}

local copied = deep_copy(original)
copied.nested.x = 999
print(original.nested.x)  -- 10 (original unchanged)
```

---

## Nested Tables

Tables can contain other tables:

```lua
local config = {
    server = {
        host = "localhost",
        port = 8080,
    },
    database = {
        host = "db.example.com",
        port = 5432,
        credentials = {
            username = "admin",
            password = "secret",
        },
    },
    features = {"auth", "logging", "metrics"},
}

-- Accessing nested values
print(config.server.host)                     -- "localhost"
print(config.database.credentials.username)   -- "admin"
print(config.features[1])                     -- "auth"

-- Safe nested access (avoiding nil errors)
local function safe_get(t, ...)
    local value = t
    for _, key in ipairs({...}) do
        if type(value) ~= "table" then
            return nil
        end
        value = value[key]
    end
    return value
end

print(safe_get(config, "database", "credentials", "username"))  -- "admin"
print(safe_get(config, "missing", "path", "here"))              -- nil (no error)
```

### Building Nested Structures

```lua
-- Ensure nested path exists
local function ensure_path(t, ...)
    local current = t
    for _, key in ipairs({...}) do
        if current[key] == nil then
            current[key] = {}
        end
        current = current[key]
    end
    return current
end

local data = {}
local nested = ensure_path(data, "a", "b", "c")
nested.value = 42

-- data is now: {a = {b = {c = {value = 42}}}}
```

---

## Common Table Patterns

### Default Values

```lua
-- Using `or` for defaults
local function create_config(options)
    options = options or {}
    return {
        host = options.host or "localhost",
        port = options.port or 8080,
        timeout = options.timeout or 30,
    }
end

local config1 = create_config()  -- all defaults
local config2 = create_config({port = 3000})  -- override port only
```

### Merging Tables

```lua
local function merge(...)
    local result = {}
    for _, t in ipairs({...}) do
        for k, v in pairs(t) do
            result[k] = v
        end
    end
    return result
end

local defaults = {host = "localhost", port = 8080, debug = false}
local overrides = {port = 3000, debug = true}
local config = merge(defaults, overrides)
-- {host = "localhost", port = 3000, debug = true}
```

### Table as Set

```lua
local function set_from_array(arr)
    local set = {}
    for _, v in ipairs(arr) do
        set[v] = true
    end
    return set
end

local fruits = set_from_array({"apple", "banana", "cherry"})

-- O(1) membership test
if fruits["apple"] then
    print("Apple is in the set")
end

if fruits["grape"] then
    print("This won't print")
end

-- Set operations
local function set_union(a, b)
    local result = {}
    for k in pairs(a) do result[k] = true end
    for k in pairs(b) do result[k] = true end
    return result
end

local function set_intersection(a, b)
    local result = {}
    for k in pairs(a) do
        if b[k] then result[k] = true end
    end
    return result
end
```

### Table as Queue

```lua
local Queue = {}

function Queue.new()
    return {first = 1, last = 0}
end

function Queue.push(q, value)
    q.last = q.last + 1
    q[q.last] = value
end

function Queue.pop(q)
    if q.first > q.last then
        return nil  -- empty
    end
    local value = q[q.first]
    q[q.first] = nil
    q.first = q.first + 1
    return value
end

function Queue.is_empty(q)
    return q.first > q.last
end

-- Usage
local q = Queue.new()
Queue.push(q, "first")
Queue.push(q, "second")
print(Queue.pop(q))  -- "first"
print(Queue.pop(q))  -- "second"
```

### Table as Stack

```lua
local Stack = {}

function Stack.new()
    return {}
end

function Stack.push(s, value)
    s[#s + 1] = value
end

function Stack.pop(s)
    if #s == 0 then
        return nil
    end
    local value = s[#s]
    s[#s] = nil
    return value
end

function Stack.peek(s)
    return s[#s]
end

function Stack.is_empty(s)
    return #s == 0
end
```

---

## Real-World Problem: Configuration Loader with Defaults

**Problem:** Create a configuration system that loads user config and merges it with defaults, supporting nested structures.

```lua
#!/usr/bin/env lua
-- config_loader.lua

---------------------------------------------------------
-- Helper Functions
---------------------------------------------------------

local function deep_copy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = deep_copy(v)
    end
    return copy
end

local function deep_merge(base, override)
    local result = deep_copy(base)
    
    for k, v in pairs(override) do
        if type(v) == "table" and type(result[k]) == "table" then
            result[k] = deep_merge(result[k], v)
        else
            result[k] = deep_copy(v)
        end
    end
    
    return result
end

local function validate_config(config, schema, path)
    path = path or ""
    local errors = {}
    
    for key, spec in pairs(schema) do
        local full_path = path == "" and key or (path .. "." .. key)
        local value = config[key]
        
        if spec.required and value == nil then
            errors[#errors + 1] = full_path .. ": required field missing"
        elseif value ~= nil then
            if spec.type and type(value) ~= spec.type then
                errors[#errors + 1] = string.format(
                    "%s: expected %s, got %s",
                    full_path, spec.type, type(value)
                )
            end
            
            if spec.type == "number" then
                if spec.min and value < spec.min then
                    errors[#errors + 1] = string.format(
                        "%s: must be >= %d", full_path, spec.min
                    )
                end
                if spec.max and value > spec.max then
                    errors[#errors + 1] = string.format(
                        "%s: must be <= %d", full_path, spec.max
                    )
                end
            end
            
            if spec.nested and type(value) == "table" then
                local nested_errors = validate_config(value, spec.nested, full_path)
                for _, err in ipairs(nested_errors) do
                    errors[#errors + 1] = err
                end
            end
        end
    end
    
    return errors
end

---------------------------------------------------------
-- Configuration System
---------------------------------------------------------

local ConfigLoader = {}

function ConfigLoader.new(defaults, schema)
    return {
        defaults = defaults,
        schema = schema,
    }
end

function ConfigLoader.load(loader, user_config)
    -- Merge with defaults
    local config = deep_merge(loader.defaults, user_config or {})
    
    -- Validate if schema provided
    if loader.schema then
        local errors = validate_config(config, loader.schema)
        if #errors > 0 then
            return nil, errors
        end
    end
    
    return config, nil
end

---------------------------------------------------------
-- Example Usage
---------------------------------------------------------

local function main()
    -- Define defaults
    local defaults = {
        server = {
            host = "localhost",
            port = 8080,
            timeout = 30,
        },
        database = {
            host = "localhost",
            port = 5432,
            pool_size = 5,
        },
        logging = {
            level = "info",
            format = "json",
        },
    }
    
    -- Define validation schema
    local schema = {
        server = {
            type = "table",
            nested = {
                host = {type = "string", required = true},
                port = {type = "number", required = true, min = 1, max = 65535},
                timeout = {type = "number", min = 1},
            },
        },
        database = {
            type = "table",
            nested = {
                host = {type = "string", required = true},
                port = {type = "number", required = true, min = 1, max = 65535},
                pool_size = {type = "number", min = 1, max = 100},
            },
        },
    }
    
    local loader = ConfigLoader.new(defaults, schema)
    
    -- Test 1: Empty user config (all defaults)
    print("Test 1: All defaults")
    local config1, errors1 = ConfigLoader.load(loader, {})
    if config1 then
        print("  Server port:", config1.server.port)
        print("  Database host:", config1.database.host)
        print("  ✓ Valid")
    end
    
    -- Test 2: Partial override
    print("\nTest 2: Partial override")
    local config2, errors2 = ConfigLoader.load(loader, {
        server = {port = 3000},
        database = {pool_size = 10},
    })
    if config2 then
        print("  Server port:", config2.server.port)      -- 3000 (overridden)
        print("  Server host:", config2.server.host)      -- localhost (default)
        print("  Database pool:", config2.database.pool_size)  -- 10 (overridden)
        print("  ✓ Valid")
    end
    
    -- Test 3: Invalid config
    print("\nTest 3: Invalid config")
    local config3, errors3 = ConfigLoader.load(loader, {
        server = {port = 99999},  -- out of range
        database = {host = 12345},  -- wrong type
    })
    if errors3 then
        print("  ✗ Validation errors:")
        for _, err in ipairs(errors3) do
            print("    -", err)
        end
    end
    
    return 0
end

os.exit(main())
```

**Expected Output:**
```
Test 1: All defaults
  Server port: 8080
  Database host: localhost
  ✓ Valid

Test 2: Partial override
  Server port: 3000
  Server host: localhost
  Database pool: 10
  ✓ Valid

Test 3: Invalid config
  ✗ Validation errors:
    - server.port: must be <= 65535
    - database.host: expected string, got number
```

---

## Practice Exercises

### Exercise 1: Frequency Counter
Write a function that counts occurrences of each element in an array:

```lua
local result = count_frequency({"a", "b", "a", "c", "b", "a"})
-- {a = 3, b = 2, c = 1}
```

### Exercise 2: Flatten Nested Array
Write a function that flattens nested arrays:

```lua
local result = flatten({1, {2, 3}, {4, {5, 6}}, 7})
-- {1, 2, 3, 4, 5, 6, 7}
```

### Exercise 3: Group By
Write a function that groups array elements by a key function:

```lua
local people = {
    {name = "Alice", dept = "Engineering"},
    {name = "Bob", dept = "Sales"},
    {name = "Charlie", dept = "Engineering"},
}

local by_dept = group_by(people, function(p) return p.dept end)
-- {
--   Engineering = {{name="Alice",...}, {name="Charlie",...}},
--   Sales = {{name="Bob",...}}
-- }
```

---

## Key Takeaways

1. **Tables are Lua's only compound type** - They serve as arrays, dicts, objects, etc.
2. **Arrays are 1-indexed** - First element is `t[1]`, not `t[0]`
3. **`#` gives length only for sequences** - No gaps allowed
4. **Tables are passed by reference** - Modifications affect the original
5. **Use `pairs()` for dicts, `ipairs()` for arrays** - Different iteration semantics
6. **`pairs()` order is not guaranteed** - Don't rely on iteration order
7. **Use shallow/deep copy when needed** - Assignment only copies reference

---

## Common Pitfalls

1. **0-indexing habit** - Arrays start at 1!
2. **Modifying during iteration** - Can cause skipped elements
3. **`#` with sparse tables** - Undefined behavior
4. **Expecting `pairs()` order** - It's arbitrary
5. **Forgetting reference semantics** - Mutations affect original
6. **Using `ipairs` for dictionaries** - Won't iterate string keys

---

## Next Lesson

[Lesson 1.3: Control Flow & Error Handling](lesson-1.3-control-flow.md)

In the next lesson, you'll master conditionals, loops, and error handling patterns.
