# Lesson 2.3: Iterators & Generators

**Duration:** 60 minutes  
**Prerequisites:** Lessons 2.1, 2.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Understand how Lua's generic for loop works
2. Create custom iterators
3. Build stateless and stateful iterators
4. Use coroutines for generators
5. Implement lazy evaluation patterns

---

## How Generic For Works

The generic `for` loop calls an iterator function repeatedly:

```lua
-- This:
for k, v in pairs(t) do
    print(k, v)
end

-- Is equivalent to:
do
    local iter_fn, state, initial = pairs(t)
    local k, v = initial
    while true do
        k, v = iter_fn(state, k)
        if k == nil then break end
        print(k, v)
    end
end
```

An iterator returns three values:
1. **Iterator function** - Called each iteration
2. **State** - Passed to iterator function (often the table)
3. **Initial value** - First control variable value

---

## Built-in Iterators

### pairs

Iterates all key-value pairs (arbitrary order):

```lua
local t = {a = 1, b = 2, [1] = "one"}

for k, v in pairs(t) do
    print(k, v)
end
-- a    1
-- b    2
-- 1    one
-- (order not guaranteed)

-- pairs returns: next, t, nil
local iter, state, init = pairs(t)
print(iter, state, init)  -- function, table, nil
```

### ipairs

Iterates integer keys 1, 2, 3, ... until nil:

```lua
local arr = {"a", "b", "c"}

for i, v in ipairs(arr) do
    print(i, v)
end
-- 1    a
-- 2    b
-- 3    c

-- Stops at first nil
local sparse = {"a", nil, "c"}
for i, v in ipairs(sparse) do
    print(i, v)
end
-- 1    a
-- (stops because sparse[2] is nil)
```

### next

The underlying iterator function for `pairs`:

```lua
local t = {a = 1, b = 2}

-- Manual iteration with next
local k, v = next(t)
while k do
    print(k, v)
    k, v = next(t, k)
end
```

---

## Creating Simple Iterators

### Range Iterator

```lua
local function range(start, stop, step)
    step = step or 1
    local i = start - step
    
    return function()
        i = i + step
        if (step > 0 and i <= stop) or (step < 0 and i >= stop) then
            return i
        end
        return nil
    end
end

for n in range(1, 5) do
    print(n)  -- 1, 2, 3, 4, 5
end

for n in range(10, 1, -2) do
    print(n)  -- 10, 8, 6, 4, 2
end
```

### String Character Iterator

```lua
local function chars(str)
    local i = 0
    return function()
        i = i + 1
        if i <= #str then
            return i, str:sub(i, i)
        end
    end
end

for i, char in chars("Hello") do
    print(i, char)
end
-- 1    H
-- 2    e
-- 3    l
-- 4    l
-- 5    o
```

### Words Iterator

```lua
local function words(str)
    return str:gmatch("%S+")
end

for word in words("Hello World from Lua") do
    print(word)
end
-- Hello
-- World
-- from
-- Lua
```

---

## Stateless Iterators

Stateless iterators don't need closures - they use the state and control variable:

```lua
-- Stateless range iterator
local function range_iter(state, control)
    local next_val = control + state.step
    if (state.step > 0 and next_val <= state.stop) or
       (state.step < 0 and next_val >= state.stop) then
        return next_val
    end
    return nil
end

local function range_stateless(start, stop, step)
    step = step or 1
    return range_iter, {stop = stop, step = step}, start - step
end

for n in range_stateless(1, 5) do
    print(n)  -- 1, 2, 3, 4, 5
end

-- Stateless array iterator (like ipairs)
local function array_iter(arr, i)
    i = i + 1
    local v = arr[i]
    if v then
        return i, v
    end
end

local function array(arr)
    return array_iter, arr, 0
end

local fruits = {"apple", "banana", "cherry"}
for i, fruit in array(fruits) do
    print(i, fruit)
end
```

---

## Stateful Iterators

Stateful iterators use closures to maintain complex state:

```lua
-- Iterator with filter
local function filter_iter(arr, predicate)
    local i = 0
    
    return function()
        while true do
            i = i + 1
            if i > #arr then
                return nil
            end
            if predicate(arr[i]) then
                return i, arr[i]
            end
        end
    end
end

local numbers = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}
for i, n in filter_iter(numbers, function(x) return x % 2 == 0 end) do
    print(i, n)
end
-- 2    2
-- 4    4
-- 6    6
-- 8    8
-- 10   10

-- Iterator with transformation
local function map_iter(arr, transform)
    local i = 0
    
    return function()
        i = i + 1
        if i <= #arr then
            return i, transform(arr[i])
        end
    end
end

for i, v in map_iter({1, 2, 3}, function(x) return x * x end) do
    print(i, v)  -- 1 1, 2 4, 3 9
end
```

---

## Coroutine-Based Generators

Coroutines enable powerful generator patterns:

```lua
-- Basic generator
local function fibonacci()
    return coroutine.wrap(function()
        local a, b = 0, 1
        while true do
            coroutine.yield(a)
            a, b = b, a + b
        end
    end)
end

local fib = fibonacci()
for i = 1, 10 do
    print(fib())  -- 0, 1, 1, 2, 3, 5, 8, 13, 21, 34
end

-- Generator with parameters
local function range_generator(start, stop, step)
    step = step or 1
    return coroutine.wrap(function()
        for i = start, stop, step do
            coroutine.yield(i)
        end
    end)
end

for n in range_generator(1, 5) do
    print(n)  -- 1, 2, 3, 4, 5
end
```

### Tree Traversal Generator

```lua
local function traverse(tree)
    return coroutine.wrap(function()
        local function visit(node)
            if node == nil then return end
            visit(node.left)
            coroutine.yield(node.value)
            visit(node.right)
        end
        visit(tree)
    end)
end

-- Sample tree
local tree = {
    value = 5,
    left = {
        value = 3,
        left = {value = 1},
        right = {value = 4},
    },
    right = {
        value = 7,
        left = {value = 6},
        right = {value = 8},
    },
}

for value in traverse(tree) do
    print(value)  -- 1, 3, 4, 5, 6, 7, 8 (in-order)
end
```

---

## Lazy Evaluation

### Lazy Sequence

```lua
local Lazy = {}
Lazy.__index = Lazy

function Lazy.new(iterator)
    return setmetatable({_iter = iterator}, Lazy)
end

function Lazy.range(start, stop, step)
    step = step or 1
    return Lazy.new(coroutine.wrap(function()
        for i = start, stop, step do
            coroutine.yield(i)
        end
    end))
end

function Lazy.from(arr)
    return Lazy.new(coroutine.wrap(function()
        for _, v in ipairs(arr) do
            coroutine.yield(v)
        end
    end))
end

function Lazy:map(fn)
    local iter = self._iter
    return Lazy.new(coroutine.wrap(function()
        for v in iter do
            coroutine.yield(fn(v))
        end
    end))
end

function Lazy:filter(predicate)
    local iter = self._iter
    return Lazy.new(coroutine.wrap(function()
        for v in iter do
            if predicate(v) then
                coroutine.yield(v)
            end
        end
    end))
end

function Lazy:take(n)
    local iter = self._iter
    return Lazy.new(coroutine.wrap(function()
        local count = 0
        for v in iter do
            if count >= n then return end
            coroutine.yield(v)
            count = count + 1
        end
    end))
end

function Lazy:skip(n)
    local iter = self._iter
    return Lazy.new(coroutine.wrap(function()
        local count = 0
        for v in iter do
            count = count + 1
            if count > n then
                coroutine.yield(v)
            end
        end
    end))
end

function Lazy:collect()
    local result = {}
    for v in self._iter do
        result[#result + 1] = v
    end
    return result
end

function Lazy:forEach(fn)
    for v in self._iter do
        fn(v)
    end
end

function Lazy:reduce(fn, initial)
    local acc = initial
    for v in self._iter do
        acc = fn(acc, v)
    end
    return acc
end

-- Usage: lazy evaluation - only computes what's needed
local result = Lazy.range(1, 1000000)
    :filter(function(x) return x % 2 == 0 end)
    :map(function(x) return x * x end)
    :take(5)
    :collect()

print(table.concat(result, ", "))  -- 4, 16, 36, 64, 100
-- Only 5 values computed, not 1 million!
```

### Infinite Sequences

```lua
local function naturals()
    return coroutine.wrap(function()
        local n = 1
        while true do
            coroutine.yield(n)
            n = n + 1
        end
    end)
end

local function primes()
    return coroutine.wrap(function()
        local sieve = {}
        for n in naturals() do
            if n < 2 then goto continue end
            
            local is_prime = true
            for p in pairs(sieve) do
                if n % p == 0 then
                    is_prime = false
                    break
                end
            end
            
            if is_prime then
                sieve[n] = true
                coroutine.yield(n)
            end
            
            ::continue::
        end
    end)
end

-- First 10 primes
local count = 0
for p in primes() do
    print(p)
    count = count + 1
    if count >= 10 then break end
end
-- 2, 3, 5, 7, 11, 13, 17, 19, 23, 29
```

---

## Real-World Problem: Large File Processor

**Problem:** Process a large log file line by line using lazy evaluation.

```lua
#!/usr/bin/env lua
-- file_processor.lua

---------------------------------------------------------
-- Lazy Line Reader
---------------------------------------------------------

local function lines(filename)
    return coroutine.wrap(function()
        local file = io.open(filename, "r")
        if not file then
            return
        end
        
        for line in file:lines() do
            coroutine.yield(line)
        end
        
        file:close()
    end)
end

---------------------------------------------------------
-- Lazy Stream
---------------------------------------------------------

local Stream = {}
Stream.__index = Stream

function Stream.new(iterator)
    return setmetatable({_iter = iterator}, Stream)
end

function Stream.lines(filename)
    return Stream.new(lines(filename))
end

function Stream.from(arr)
    return Stream.new(coroutine.wrap(function()
        for _, v in ipairs(arr) do
            coroutine.yield(v)
        end
    end))
end

function Stream:map(fn)
    local iter = self._iter
    return Stream.new(coroutine.wrap(function()
        for item in iter do
            local result = fn(item)
            if result ~= nil then
                coroutine.yield(result)
            end
        end
    end))
end

function Stream:filter(predicate)
    local iter = self._iter
    return Stream.new(coroutine.wrap(function()
        for item in iter do
            if predicate(item) then
                coroutine.yield(item)
            end
        end
    end))
end

function Stream:take(n)
    local iter = self._iter
    return Stream.new(coroutine.wrap(function()
        local count = 0
        for item in iter do
            if count >= n then return end
            coroutine.yield(item)
            count = count + 1
        end
    end))
end

function Stream:skip(n)
    local iter = self._iter
    return Stream.new(coroutine.wrap(function()
        local count = 0
        for item in iter do
            count = count + 1
            if count > n then
                coroutine.yield(item)
            end
        end
    end))
end

function Stream:batch(size)
    local iter = self._iter
    return Stream.new(coroutine.wrap(function()
        local batch = {}
        for item in iter do
            batch[#batch + 1] = item
            if #batch >= size then
                coroutine.yield(batch)
                batch = {}
            end
        end
        if #batch > 0 then
            coroutine.yield(batch)
        end
    end))
end

function Stream:forEach(fn)
    for item in self._iter do
        fn(item)
    end
end

function Stream:reduce(fn, initial)
    local acc = initial
    for item in self._iter do
        acc = fn(acc, item)
    end
    return acc
end

function Stream:collect()
    local result = {}
    for item in self._iter do
        result[#result + 1] = item
    end
    return result
end

function Stream:count()
    local n = 0
    for _ in self._iter do
        n = n + 1
    end
    return n
end

function Stream:groupBy(key_fn)
    local groups = {}
    for item in self._iter do
        local key = key_fn(item)
        if not groups[key] then
            groups[key] = {}
        end
        groups[key][#groups[key] + 1] = item
    end
    return groups
end

---------------------------------------------------------
-- Log Parser
---------------------------------------------------------

local function parse_log(line)
    local timestamp, level, message = line:match(
        "^%[([^%]]+)%]%s+(%w+):%s+(.+)$"
    )
    
    if not timestamp then
        return nil
    end
    
    -- Extract context
    local context = {}
    message = message:gsub("%s*{(.+)}%s*$", function(ctx)
        for key, value in ctx:gmatch("(%w+)=([^,}]+)") do
            context[key] = tonumber(value) or value
        end
        return ""
    end)
    
    return {
        timestamp = timestamp,
        level = level,
        message = message:match("^%s*(.-)%s*$"),
        context = context,
    }
end

---------------------------------------------------------
-- Demo with Sample Data
---------------------------------------------------------

local function main()
    -- Create sample log file
    local sample_log = "/tmp/sample.log"
    local file = io.open(sample_log, "w")
    
    local levels = {"DEBUG", "INFO", "WARN", "ERROR"}
    local paths = {"/api/users", "/api/products", "/api/orders", "/health"}
    
    for i = 1, 10000 do
        local level = levels[math.random(#levels)]
        local path = paths[math.random(#paths)]
        local duration = math.random(10, 500)
        
        file:write(string.format(
            "[2024-01-15 10:%02d:%02d] %s: Request handled {path=%s, duration_ms=%d}\n",
            math.floor(i / 60) % 60,
            i % 60,
            level,
            path,
            duration
        ))
    end
    file:close()
    
    print("Processing 10,000 line log file with lazy evaluation...\n")
    
    -- Analysis 1: Count errors
    print("=== Error Count ===")
    local error_count = Stream.lines(sample_log)
        :map(parse_log)
        :filter(function(e) return e and e.level == "ERROR" end)
        :count()
    print(string.format("  Errors: %d", error_count))
    
    -- Analysis 2: Average duration per path
    print("\n=== Average Duration by Path ===")
    local by_path = Stream.lines(sample_log)
        :map(parse_log)
        :filter(function(e) return e and e.context.path end)
        :groupBy(function(e) return e.context.path end)
    
    for path, entries in pairs(by_path) do
        local total = 0
        for _, e in ipairs(entries) do
            total = total + (e.context.duration_ms or 0)
        end
        print(string.format("  %s: %.1f ms avg (%d requests)",
            path, total / #entries, #entries))
    end
    
    -- Analysis 3: Top 5 slowest requests
    print("\n=== Top 5 Slowest Requests ===")
    local slow = Stream.lines(sample_log)
        :map(parse_log)
        :filter(function(e) return e and e.context.duration_ms end)
        :collect()
    
    table.sort(slow, function(a, b)
        return a.context.duration_ms > b.context.duration_ms
    end)
    
    for i = 1, math.min(5, #slow) do
        local e = slow[i]
        print(string.format("  %d. %s - %d ms (%s)",
            i, e.context.path, e.context.duration_ms, e.level))
    end
    
    -- Analysis 4: Process in batches
    print("\n=== Batch Processing Demo ===")
    local batch_count = 0
    Stream.lines(sample_log)
        :take(100)
        :batch(25)
        :forEach(function(batch)
            batch_count = batch_count + 1
            print(string.format("  Processed batch %d (%d items)", batch_count, #batch))
        end)
    
    -- Cleanup
    os.remove(sample_log)
    
    return 0
end

os.exit(main())
```

---

## Practice Exercises

### Exercise 1: Permutations Generator
Create a generator that yields all permutations:

```lua
for perm in permutations({1, 2, 3}) do
    print(table.concat(perm, ", "))
end
-- 1, 2, 3
-- 1, 3, 2
-- 2, 1, 3
-- 2, 3, 1
-- 3, 1, 2
-- 3, 2, 1
```

### Exercise 2: Sliding Window
Create a sliding window iterator:

```lua
for window in sliding_window({1, 2, 3, 4, 5}, 3) do
    print(table.concat(window, ", "))
end
-- 1, 2, 3
-- 2, 3, 4
-- 3, 4, 5
```

### Exercise 3: Zip Iterator
Create an iterator that zips multiple iterators:

```lua
for a, b, c in zip(range(1, 3), range(10, 30, 10), chars("abc")) do
    print(a, b, c)
end
-- 1    10    a
-- 2    20    b
-- 3    30    c
```

---

## Key Takeaways

1. **Generic for needs iterator, state, initial** - Three return values
2. **Stateless iterators are memory efficient** - No closure needed
3. **Stateful iterators use closures** - For complex state
4. **Coroutines enable powerful generators** - Suspend/resume execution
5. **Lazy evaluation processes on demand** - Memory efficient for large data
6. **`coroutine.wrap` simplifies generators** - Returns iterator function directly

---

## Common Pitfalls

1. **Consuming iterator twice** - Iterators are single-use
2. **Forgetting nil terminates** - Return nil to stop
3. **Coroutine errors** - Wrap in pcall if needed
4. **Memory leaks** - Unclosed file handles in generators
5. **Infinite loops** - Must have termination condition

---

## Module Complete!

You've completed Module 2: Functions & Functional Patterns!

**What you learned:**
- Functions as first-class values
- Closures and lexical scoping
- Higher-order functions (map, filter, reduce)
- Function composition and pipelines
- Custom iterators and generators
- Lazy evaluation patterns

**Next Module:**
[Module 3: Modules & Code Organization](../module3/lesson-3.1-module-system.md)

You'll learn to structure Lua code into reusable modules and organize larger projects.
