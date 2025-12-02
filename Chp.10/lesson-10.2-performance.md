# Lesson 10.2: Performance Optimization

**Duration:** 60 minutes  
**Prerequisites:** Lesson 10.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Profile Lua code for bottlenecks
2. Apply common optimization techniques
3. Understand LuaJIT performance characteristics
4. Optimize memory usage

---

## Profiling

### Simple Timer

```lua
local function profile(name, fn)
    local start = os.clock()
    local result = fn()
    local elapsed = os.clock() - start
    print(string.format("%s: %.4f seconds", name, elapsed))
    return result
end

profile("calculation", function()
    local sum = 0
    for i = 1, 1000000 do
        sum = sum + i
    end
    return sum
end)
```

### Memory Profiling

```lua
local function memory_usage()
    collectgarbage("collect")
    return collectgarbage("count")
end

local function profile_memory(name, fn)
    collectgarbage("collect")
    local before = collectgarbage("count")
    local result = fn()
    collectgarbage("collect")
    local after = collectgarbage("count")
    print(string.format("%s: %.2f KB allocated", name, after - before))
    return result
end
```

---

## Common Optimizations

### Local Variables

```lua
-- Slow: global lookup every iteration
for i = 1, 1000000 do
    math.sin(i)
end

-- Fast: local reference
local sin = math.sin
for i = 1, 1000000 do
    sin(i)
end
```

### String Concatenation

```lua
-- Slow: creates many intermediate strings
local result = ""
for i = 1, 10000 do
    result = result .. tostring(i) .. ","
end

-- Fast: use table.concat
local parts = {}
for i = 1, 10000 do
    parts[#parts + 1] = i
end
local result = table.concat(parts, ",")
```

### Table Pre-allocation

```lua
-- Slow: table grows incrementally
local t = {}
for i = 1, 10000 do
    t[i] = i
end

-- Faster in LuaJIT: pre-size with table.new
local ffi = require("ffi")
local new_tab = require("table.new")
local t = new_tab(10000, 0)  -- 10000 array slots, 0 hash slots
for i = 1, 10000 do
    t[i] = i
end
```

### Avoid Table Creation in Loops

```lua
-- Slow: creates new table every iteration
for i = 1, 1000000 do
    local point = {x = i, y = i * 2}
    process(point)
end

-- Fast: reuse table
local point = {x = 0, y = 0}
for i = 1, 1000000 do
    point.x = i
    point.y = i * 2
    process(point)
end
```

### Pattern Matching

```lua
-- Slow: complex pattern repeatedly
for i = 1, 10000 do
    if str:match("^[%w_]+@[%w_]+%.[%w_]+$") then
        -- ...
    end
end

-- Fast: simple operations when possible
local at_pos = str:find("@", 1, true)
local dot_pos = str:find(".", at_pos, true)
if at_pos and dot_pos then
    -- ...
end
```

---

## LuaJIT Optimizations

### FFI for Hot Paths

```lua
local ffi = require("ffi")

ffi.cdef[[
    typedef struct { double x, y, z; } Vec3;
]]

-- Much faster than Lua tables for numeric data
local vectors = ffi.new("Vec3[?]", 1000000)
for i = 0, 999999 do
    vectors[i].x = i
    vectors[i].y = i * 2
    vectors[i].z = i * 3
end
```

### JIT-Friendly Code

```lua
-- Avoid:
-- - Mixing numeric and string keys
-- - Using debug library in hot paths
-- - string.dump
-- - loadstring in loops
-- - pairs() on array-like tables

-- Prefer:
-- - ipairs() or numeric for loops for arrays
-- - Simple data structures
-- - Local variables
-- - Inline simple functions
```

---

## Next Lesson

[Lesson 10.3: C Integration & FFI](lesson-10.3-ffi.md)
