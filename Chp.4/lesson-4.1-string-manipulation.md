# Lesson 4.1: String Manipulation

**Duration:** 45 minutes  
**Prerequisites:** Module 3

---

## Learning Objectives

By the end of this lesson, you will:

1. Master Lua's string library
2. Use string methods effectively
3. Build and manipulate strings efficiently
4. Create string templates

---

## String Basics

```lua
-- String creation
local s1 = "double quotes"
local s2 = 'single quotes'
local s3 = [[Multi-line string]]

-- Length
print(#"hello")  -- 5

-- Concatenation
local combined = "Hello" .. " " .. "World"
```

## String Library

```lua
-- Case conversion
string.upper("hello")  -- "HELLO"
string.lower("HELLO")  -- "hello"

-- Substring
string.sub("Hello World", 1, 5)   -- "Hello"
string.sub("Hello World", -5)     -- "World"

-- Find and replace
string.find("Hello World", "World")     -- 7, 11
string.gsub("hello", "l", "L")          -- "heLLo", 2

-- Format
string.format("%s is %d years old", "Alice", 30)
string.format("%.2f", 3.14159)          -- "3.14"
```

## Efficient String Building

```lua
-- SLOW: repeated concatenation
local result = ""
for i = 1, 1000 do result = result .. i end

-- FAST: table.concat
local parts = {}
for i = 1, 1000 do parts[#parts + 1] = i end
local result = table.concat(parts, ",")
```

## String Templates

```lua
local function template(str, vars)
    return str:gsub("{{(%w+)}}", function(key)
        return tostring(vars[key] or "")
    end)
end

template("Hello {{name}}!", {name = "Alice"})
-- "Hello Alice!"
```

## Practice Exercise

Create a `wrap(text, width)` function that wraps text to specified width.

---

## Next Lesson

[Lesson 4.2: Pattern Matching](lesson-4.2-pattern-matching.md)
