# Lesson 2.2: Higher-Order Functions & Composition

**Duration:** 75 minutes  
**Prerequisites:** Lesson 2.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Create and use higher-order functions
2. Implement map, filter, and reduce
3. Build function composition pipelines
4. Use method chaining patterns
5. Apply functional transformations to data

---

## Higher-Order Functions

A higher-order function either takes functions as arguments or returns functions (or both):

```lua
-- Takes function as argument
local function apply_twice(fn, value)
    return fn(fn(value))
end

local function double(x)
    return x * 2
end

print(apply_twice(double, 5))  -- 20 (5 -> 10 -> 20)

-- Returns function
local function compose(f, g)
    return function(x)
        return f(g(x))
    end
end

local function add_one(x) return x + 1 end
local function square(x) return x * x end

local add_then_square = compose(square, add_one)
print(add_then_square(4))  -- 25 ((4 + 1)^2)
```

---

## Map, Filter, Reduce

These are the foundational higher-order functions for data transformation:

### Map

Transform each element:

```lua
local function map(arr, fn)
    local result = {}
    for i, v in ipairs(arr) do
        result[i] = fn(v, i)
    end
    return result
end

local numbers = {1, 2, 3, 4, 5}

local doubled = map(numbers, function(x) return x * 2 end)
-- {2, 4, 6, 8, 10}

local squared = map(numbers, function(x) return x * x end)
-- {1, 4, 9, 16, 25}

local with_index = map(numbers, function(x, i) return {index = i, value = x} end)
-- {{index=1, value=1}, {index=2, value=2}, ...}

-- Original unchanged
print(numbers[1])  -- 1
```

### Filter

Select elements matching a predicate:

```lua
local function filter(arr, predicate)
    local result = {}
    for _, v in ipairs(arr) do
        if predicate(v) then
            result[#result + 1] = v
        end
    end
    return result
end

local numbers = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}

local evens = filter(numbers, function(x) return x % 2 == 0 end)
-- {2, 4, 6, 8, 10}

local greater_than_5 = filter(numbers, function(x) return x > 5 end)
-- {6, 7, 8, 9, 10}

-- Combining with map
local even_squares = map(
    filter(numbers, function(x) return x % 2 == 0 end),
    function(x) return x * x end
)
-- {4, 16, 36, 64, 100}
```

### Reduce (Fold)

Combine elements into a single value:

```lua
local function reduce(arr, fn, initial)
    local acc = initial
    local start = 1
    
    if acc == nil then
        acc = arr[1]
        start = 2
    end
    
    for i = start, #arr do
        acc = fn(acc, arr[i], i)
    end
    
    return acc
end

local numbers = {1, 2, 3, 4, 5}

local sum = reduce(numbers, function(acc, x) return acc + x end, 0)
-- 15

local product = reduce(numbers, function(acc, x) return acc * x end, 1)
-- 120

local max = reduce(numbers, function(acc, x) return x > acc and x or acc end)
-- 5

-- Building a table
local strings = {"a", "b", "c"}
local indexed = reduce(strings, function(acc, x, i)
    acc[x] = i
    return acc
end, {})
-- {a = 1, b = 2, c = 3}
```

### Reduce Right (Fold Right)

Process from right to left:

```lua
local function reduce_right(arr, fn, initial)
    local acc = initial
    local stop = #arr
    
    if acc == nil then
        acc = arr[#arr]
        stop = #arr - 1
    end
    
    for i = stop, 1, -1 do
        acc = fn(acc, arr[i], i)
    end
    
    return acc
end

local words = {"Hello", " ", "World"}

local joined_left = reduce(words, function(acc, x) return acc .. x end, "")
-- "Hello World"

local joined_right = reduce_right(words, function(acc, x) return x .. acc end, "")
-- "Hello World" (same result, different order)

-- Difference matters for non-commutative operations
local nested = reduce({"a", "b", "c"}, function(acc, x) return {acc, x} end)
-- {{"a", "b"}, "c"}

local nested_right = reduce_right({"a", "b", "c"}, function(acc, x) return {x, acc} end)
-- {"a", {"b", "c"}}
```

---

## More Higher-Order Functions

### Find / FindIndex

```lua
local function find(arr, predicate)
    for i, v in ipairs(arr) do
        if predicate(v) then
            return v, i
        end
    end
    return nil, nil
end

local users = {
    {id = 1, name = "Alice", active = true},
    {id = 2, name = "Bob", active = false},
    {id = 3, name = "Charlie", active = true},
}

local inactive, idx = find(users, function(u) return not u.active end)
print(inactive.name, idx)  -- Bob, 2
```

### Every / Some

```lua
local function every(arr, predicate)
    for _, v in ipairs(arr) do
        if not predicate(v) then
            return false
        end
    end
    return true
end

local function some(arr, predicate)
    for _, v in ipairs(arr) do
        if predicate(v) then
            return true
        end
    end
    return false
end

local numbers = {2, 4, 6, 8}

print(every(numbers, function(x) return x % 2 == 0 end))  -- true
print(every(numbers, function(x) return x < 5 end))       -- false

print(some(numbers, function(x) return x > 5 end))        -- true
print(some(numbers, function(x) return x > 10 end))       -- false
```

### Partition

```lua
local function partition(arr, predicate)
    local pass, fail = {}, {}
    for _, v in ipairs(arr) do
        if predicate(v) then
            pass[#pass + 1] = v
        else
            fail[#fail + 1] = v
        end
    end
    return pass, fail
end

local numbers = {1, 2, 3, 4, 5, 6}
local evens, odds = partition(numbers, function(x) return x % 2 == 0 end)
-- evens = {2, 4, 6}, odds = {1, 3, 5}
```

### GroupBy

```lua
local function group_by(arr, key_fn)
    local groups = {}
    for _, v in ipairs(arr) do
        local key = key_fn(v)
        if not groups[key] then
            groups[key] = {}
        end
        groups[key][#groups[key] + 1] = v
    end
    return groups
end

local people = {
    {name = "Alice", dept = "Engineering"},
    {name = "Bob", dept = "Sales"},
    {name = "Charlie", dept = "Engineering"},
    {name = "Diana", dept = "Sales"},
}

local by_dept = group_by(people, function(p) return p.dept end)
-- {
--   Engineering = {{name="Alice",...}, {name="Charlie",...}},
--   Sales = {{name="Bob",...}, {name="Diana",...}}
-- }
```

### Flatten

```lua
local function flatten(arr, depth)
    depth = depth or 1
    local result = {}
    
    local function do_flatten(a, d)
        for _, v in ipairs(a) do
            if type(v) == "table" and d > 0 then
                do_flatten(v, d - 1)
            else
                result[#result + 1] = v
            end
        end
    end
    
    do_flatten(arr, depth)
    return result
end

local nested = {1, {2, 3}, {4, {5, 6}}}
print(table.concat(flatten(nested, 1), ", "))  -- 1, 2, 3, 4, {5, 6}
print(table.concat(flatten(nested, 2), ", "))  -- 1, 2, 3, 4, 5, 6
```

### FlatMap

```lua
local function flat_map(arr, fn)
    local result = {}
    for _, v in ipairs(arr) do
        local mapped = fn(v)
        if type(mapped) == "table" then
            for _, m in ipairs(mapped) do
                result[#result + 1] = m
            end
        else
            result[#result + 1] = mapped
        end
    end
    return result
end

local sentences = {"Hello World", "Lua is great"}
local words = flat_map(sentences, function(s)
    local w = {}
    for word in s:gmatch("%S+") do
        w[#w + 1] = word
    end
    return w
end)
-- {"Hello", "World", "Lua", "is", "great"}
```

---

## Function Composition

### Basic Composition

```lua
-- Compose two functions (right to left)
local function compose(f, g)
    return function(...)
        return f(g(...))
    end
end

-- Compose multiple functions
local function compose_all(...)
    local fns = {...}
    return function(...)
        local result = {...}
        for i = #fns, 1, -1 do
            result = {fns[i](table.unpack(result))}
        end
        return table.unpack(result)
    end
end

-- Example
local add_one = function(x) return x + 1 end
local double = function(x) return x * 2 end
local square = function(x) return x * x end

local transform = compose_all(square, double, add_one)
print(transform(3))  -- 64 ((3+1)*2)^2 = 64
```

### Pipe (Left to Right)

```lua
local function pipe(...)
    local fns = {...}
    return function(...)
        local result = {...}
        for _, fn in ipairs(fns) do
            result = {fn(table.unpack(result))}
        end
        return table.unpack(result)
    end
end

local process = pipe(
    function(x) return x + 1 end,
    function(x) return x * 2 end,
    function(x) return x * x end
)

print(process(3))  -- 64 (same result, but reads left-to-right)
```

### Pipeline Pattern

```lua
local function pipeline(initial)
    local value = initial
    
    local self = {}
    
    function self.pipe(fn)
        value = fn(value)
        return self
    end
    
    function self.value()
        return value
    end
    
    return self
end

local result = pipeline({1, 2, 3, 4, 5})
    .pipe(function(arr) return filter(arr, function(x) return x % 2 == 0 end) end)
    .pipe(function(arr) return map(arr, function(x) return x * x end) end)
    .pipe(function(arr) return reduce(arr, function(a, b) return a + b end, 0) end)
    .value()

print(result)  -- 20 (4 + 16)
```

---

## Method Chaining

### Array Wrapper with Chaining

```lua
local Array = {}
Array.__index = Array

function Array.new(data)
    return setmetatable({_data = data or {}}, Array)
end

function Array.from(...)
    return Array.new({...})
end

function Array:map(fn)
    local result = {}
    for i, v in ipairs(self._data) do
        result[i] = fn(v, i)
    end
    return Array.new(result)
end

function Array:filter(predicate)
    local result = {}
    for _, v in ipairs(self._data) do
        if predicate(v) then
            result[#result + 1] = v
        end
    end
    return Array.new(result)
end

function Array:reduce(fn, initial)
    local acc = initial
    local start = 1
    if acc == nil then
        acc = self._data[1]
        start = 2
    end
    for i = start, #self._data do
        acc = fn(acc, self._data[i], i)
    end
    return acc
end

function Array:forEach(fn)
    for i, v in ipairs(self._data) do
        fn(v, i)
    end
    return self
end

function Array:take(n)
    local result = {}
    for i = 1, math.min(n, #self._data) do
        result[i] = self._data[i]
    end
    return Array.new(result)
end

function Array:skip(n)
    local result = {}
    for i = n + 1, #self._data do
        result[#result + 1] = self._data[i]
    end
    return Array.new(result)
end

function Array:reverse()
    local result = {}
    for i = #self._data, 1, -1 do
        result[#result + 1] = self._data[i]
    end
    return Array.new(result)
end

function Array:sort(comparator)
    local copy = {}
    for i, v in ipairs(self._data) do
        copy[i] = v
    end
    table.sort(copy, comparator)
    return Array.new(copy)
end

function Array:toTable()
    return self._data
end

function Array:length()
    return #self._data
end

-- Usage
local result = Array.new({1, 2, 3, 4, 5, 6, 7, 8, 9, 10})
    :filter(function(x) return x % 2 == 0 end)
    :map(function(x) return x * x end)
    :take(3)
    :reduce(function(a, b) return a + b end, 0)

print(result)  -- 56 (4 + 16 + 36)
```

---

## Real-World Problem: Log Analysis Pipeline

**Problem:** Build a log analysis system using functional pipelines.

```lua
#!/usr/bin/env lua
-- log_analyzer.lua

---------------------------------------------------------
-- Functional Utilities
---------------------------------------------------------

local function map(arr, fn)
    local result = {}
    for i, v in ipairs(arr) do
        result[i] = fn(v, i)
    end
    return result
end

local function filter(arr, predicate)
    local result = {}
    for _, v in ipairs(arr) do
        if predicate(v) then
            result[#result + 1] = v
        end
    end
    return result
end

local function reduce(arr, fn, initial)
    local acc = initial
    for _, v in ipairs(arr) do
        acc = fn(acc, v)
    end
    return acc
end

local function group_by(arr, key_fn)
    local groups = {}
    for _, v in ipairs(arr) do
        local key = key_fn(v)
        if not groups[key] then
            groups[key] = {}
        end
        groups[key][#groups[key] + 1] = v
    end
    return groups
end

local function sort_by(arr, key_fn, descending)
    local copy = {}
    for i, v in ipairs(arr) do
        copy[i] = v
    end
    table.sort(copy, function(a, b)
        if descending then
            return key_fn(a) > key_fn(b)
        else
            return key_fn(a) < key_fn(b)
        end
    end)
    return copy
end

local function take(arr, n)
    local result = {}
    for i = 1, math.min(n, #arr) do
        result[i] = arr[i]
    end
    return result
end

local function pipe(...)
    local fns = {...}
    return function(initial)
        local result = initial
        for _, fn in ipairs(fns) do
            result = fn(result)
        end
        return result
    end
end

---------------------------------------------------------
-- Log Parser
---------------------------------------------------------

local function parse_log_line(line)
    -- Format: [TIMESTAMP] LEVEL: message {key=value ...}
    local timestamp, level, message = line:match(
        "^%[([^%]]+)%]%s+(%w+):%s+(.+)$"
    )
    
    if not timestamp then
        return nil
    end
    
    -- Parse context from message
    local context = {}
    local base_message = message:gsub("%s*{(.+)}%s*$", function(ctx)
        for key, value in ctx:gmatch("(%w+)=([^,}]+)") do
            -- Try to convert to number
            local num = tonumber(value)
            context[key] = num or value
        end
        return ""
    end)
    
    return {
        timestamp = timestamp,
        level = level,
        message = base_message:match("^%s*(.-)%s*$"),  -- trim
        context = context,
        raw = line,
    }
end

---------------------------------------------------------
-- Analysis Functions
---------------------------------------------------------

local function count_by_level(entries)
    return reduce(entries, function(acc, entry)
        acc[entry.level] = (acc[entry.level] or 0) + 1
        return acc
    end, {})
end

local function average_duration(entries)
    local with_duration = filter(entries, function(e)
        return e.context.duration_ms ~= nil
    end)
    
    if #with_duration == 0 then
        return 0
    end
    
    local total = reduce(with_duration, function(acc, e)
        return acc + e.context.duration_ms
    end, 0)
    
    return total / #with_duration
end

local function top_errors(entries, n)
    local errors = filter(entries, function(e)
        return e.level == "ERROR"
    end)
    
    local by_message = group_by(errors, function(e)
        return e.message
    end)
    
    local error_counts = {}
    for message, group in pairs(by_message) do
        error_counts[#error_counts + 1] = {
            message = message,
            count = #group,
        }
    end
    
    return take(sort_by(error_counts, function(e) return e.count end, true), n)
end

local function slow_requests(entries, threshold_ms)
    return pipe(
        function(e) return filter(e, function(entry)
            return entry.context.duration_ms and entry.context.duration_ms > threshold_ms
        end) end,
        function(e) return sort_by(e, function(entry)
            return entry.context.duration_ms
        end, true) end
    )(entries)
end

local function requests_per_endpoint(entries)
    local with_path = filter(entries, function(e)
        return e.context.path ~= nil
    end)
    
    local by_path = group_by(with_path, function(e)
        return e.context.path
    end)
    
    local results = {}
    for path, group in pairs(by_path) do
        local durations = map(
            filter(group, function(e) return e.context.duration_ms end),
            function(e) return e.context.duration_ms end
        )
        
        local avg = #durations > 0
            and reduce(durations, function(a, b) return a + b end, 0) / #durations
            or 0
        
        results[#results + 1] = {
            path = path,
            count = #group,
            avg_duration = avg,
        }
    end
    
    return sort_by(results, function(r) return r.count end, true)
end

---------------------------------------------------------
-- Main
---------------------------------------------------------

local function main()
    -- Sample log data
    local log_lines = {
        "[2024-01-15 10:00:01] INFO: Server started {port=8080}",
        "[2024-01-15 10:00:15] INFO: Request received {method=GET, path=/api/users, duration_ms=45}",
        "[2024-01-15 10:00:16] INFO: Request received {method=GET, path=/api/users, duration_ms=52}",
        "[2024-01-15 10:00:20] INFO: Request received {method=POST, path=/api/users, duration_ms=120}",
        "[2024-01-15 10:00:25] ERROR: Database connection failed {retry=1}",
        "[2024-01-15 10:00:26] ERROR: Database connection failed {retry=2}",
        "[2024-01-15 10:00:27] INFO: Database reconnected",
        "[2024-01-15 10:00:30] INFO: Request received {method=GET, path=/api/products, duration_ms=230}",
        "[2024-01-15 10:00:35] WARN: Slow query detected {table=products, duration_ms=180}",
        "[2024-01-15 10:00:40] INFO: Request received {method=GET, path=/api/users, duration_ms=38}",
        "[2024-01-15 10:00:45] ERROR: Validation failed {field=email}",
        "[2024-01-15 10:00:50] INFO: Request received {method=GET, path=/api/products, duration_ms=450}",
        "[2024-01-15 10:00:55] ERROR: Database connection failed {retry=1}",
        "[2024-01-15 10:01:00] INFO: Request received {method=DELETE, path=/api/users/123, duration_ms=85}",
    }
    
    -- Parse all logs
    local entries = pipe(
        function(lines) return map(lines, parse_log_line) end,
        function(parsed) return filter(parsed, function(e) return e ~= nil end) end
    )(log_lines)
    
    print(string.format("Parsed %d log entries\n", #entries))
    
    -- Analysis 1: Count by level
    print("=== Log Levels ===")
    local levels = count_by_level(entries)
    for level, count in pairs(levels) do
        print(string.format("  %s: %d", level, count))
    end
    
    -- Analysis 2: Top errors
    print("\n=== Top Errors ===")
    local errors = top_errors(entries, 5)
    for i, err in ipairs(errors) do
        print(string.format("  %d. %s (count: %d)", i, err.message, err.count))
    end
    
    -- Analysis 3: Slow requests
    print("\n=== Slow Requests (>100ms) ===")
    local slow = slow_requests(entries, 100)
    for _, entry in ipairs(slow) do
        print(string.format("  %s: %dms - %s",
            entry.context.path or "unknown",
            entry.context.duration_ms,
            entry.message
        ))
    end
    
    -- Analysis 4: Requests per endpoint
    print("\n=== Requests by Endpoint ===")
    local endpoints = requests_per_endpoint(entries)
    for _, ep in ipairs(endpoints) do
        print(string.format("  %s: %d requests, avg %.1fms",
            ep.path, ep.count, ep.avg_duration
        ))
    end
    
    -- Analysis 5: Average duration
    print("\n=== Statistics ===")
    print(string.format("  Average request duration: %.1fms", average_duration(entries)))
    
    return 0
end

os.exit(main())
```

---

## Practice Exercises

### Exercise 1: Unique
Implement a `unique` function that removes duplicates:

```lua
local result = unique({1, 2, 2, 3, 3, 3, 4})
-- {1, 2, 3, 4}

local result2 = unique_by(users, function(u) return u.email end)
-- removes users with duplicate emails
```

### Exercise 2: Zip
Implement `zip` that combines arrays element-wise:

```lua
local result = zip({1, 2, 3}, {"a", "b", "c"})
-- {{1, "a"}, {2, "b"}, {3, "c"}}

local result2 = zip_with({1, 2, 3}, {10, 20, 30}, function(a, b) return a + b end)
-- {11, 22, 33}
```

### Exercise 3: Curry
Implement a `curry` function:

```lua
local add = curry(function(a, b, c) return a + b + c end)
print(add(1)(2)(3))  -- 6
print(add(1, 2)(3))  -- 6
print(add(1)(2, 3))  -- 6
```

---

## Key Takeaways

1. **Map transforms, filter selects, reduce combines** - The functional trinity
2. **Composition chains transformations** - Build complex from simple
3. **Pipelines read naturally** - Left-to-right data flow
4. **Immutability prevents bugs** - Always return new collections
5. **Method chaining enables fluent APIs** - Readable sequential operations
6. **Higher-order functions are reusable** - Write once, use everywhere

---

## Common Pitfalls

1. **Mutating during iteration** - Always create new collections
2. **Forgetting to return from reduce** - Must return accumulator
3. **Deep nesting** - Use composition or pipes instead
4. **Performance with large data** - Each step creates new array
5. **Wrong initial value in reduce** - Consider empty array case

---

## Next Lesson

[Lesson 2.3: Iterators & Generators](lesson-2.3-iterators-generators.md)

Next, you'll learn to create custom iterators and use coroutines for lazy evaluation.
