# Lesson 4.2: Pattern Matching

**Duration:** 75 minutes  
**Prerequisites:** Lesson 4.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Understand Lua patterns (not regex!)
2. Use character classes and quantifiers
3. Work with captures
4. Parse structured text

---

## Lua Patterns vs Regex

Lua uses its own pattern syntax, simpler than regex:

| Pattern | Meaning |
|---------|---------|
| `.` | Any character |
| `%a` | Letters |
| `%d` | Digits |
| `%w` | Alphanumeric |
| `%s` | Whitespace |
| `%p` | Punctuation |
| `%c` | Control characters |
| `%x` | Hexadecimal |
| `%z` | Zero (null) |
| `%A` | NOT letters |
| `%D` | NOT digits |
| `[abc]` | Character set |
| `[^abc]` | NOT in set |

## Quantifiers

```lua
-- * : 0 or more (greedy)
-- + : 1 or more (greedy)
-- - : 0 or more (lazy)
-- ? : 0 or 1

string.match("hello123", "%a+")   -- "hello"
string.match("hello123", "%d+")   -- "123"
string.match("hello", "l*")       -- "" (0 l's at start)
string.match("hello", "l+")       -- "ll"
```

## Pattern Functions

```lua
-- match: returns captures or matched string
string.match("hello@example.com", "(%w+)@(%w+)%.(%w+)")
-- "hello", "example", "com"

-- gmatch: iterator over all matches
for word in string.gmatch("Hello World Lua", "%w+") do
    print(word)  -- Hello, World, Lua
end

-- gsub: replace with pattern
string.gsub("hello 123 world 456", "%d+", "NUM")
-- "hello NUM world NUM"

-- find: locate pattern
string.find("hello world", "%s")  -- 6, 6
```

## Captures

```lua
-- Parentheses capture matched text
local date = "2024-01-15"
local year, month, day = date:match("(%d+)-(%d+)-(%d+)")

-- Empty capture () captures position
local pos = string.match("hello", "ll()")  -- 5

-- Backreferences %1, %2, etc.
string.gsub("hello world", "(%w+) (%w+)", "%2 %1")
-- "world hello"
```

## Anchors and Boundaries

```lua
-- ^ : start of string
-- $ : end of string
-- %f[set] : frontier pattern (boundary)

string.match("hello", "^h")     -- "h"
string.match("hello", "o$")     -- "o"
string.match("hello", "^hello$") -- "hello"

-- Frontier pattern: boundary between sets
string.gsub("the cat sat", "%f[%a]%a+", string.upper)
-- "THE CAT SAT"
```

## Real-World Example: Log Parser

```lua
local function parse_log(line)
    local pattern = "^%[([^%]]+)%]%s+(%w+):%s+(.+)$"
    local timestamp, level, message = line:match(pattern)
    
    if not timestamp then return nil end
    
    -- Parse context {key=value, ...}
    local context = {}
    message = message:gsub("%s*{(.+)}%s*$", function(ctx)
        for k, v in ctx:gmatch("(%w+)=([^,}]+)") do
            context[k] = tonumber(v) or v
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

local entry = parse_log("[2024-01-15 10:00:00] INFO: Request {path=/api, duration=45}")
print(entry.timestamp)         -- "2024-01-15 10:00:00"
print(entry.context.duration)  -- 45
```

## Practice Exercises

1. **Email Validator**: Write `is_valid_email(str)`
2. **CSV Parser**: Parse `"a,b,\"c,d\",e"` correctly
3. **URL Parser**: Extract protocol, host, path from URLs

---

## Next Lesson

[Lesson 4.3: Text Processing Pipelines](lesson-4.3-text-pipelines.md)
