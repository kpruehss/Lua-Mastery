# Lesson 4.3: Text Processing Pipelines

**Duration:** 60 minutes  
**Prerequisites:** Lessons 4.1, 4.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Build text processing pipelines
2. Parse CSV and structured formats
3. Transform data streams
4. Handle large files efficiently

---

## Pipeline Pattern

```lua
local function pipe(initial)
    local value = initial
    return {
        map = function(self, fn) value = fn(value); return self end,
        filter = function(self, fn) if not fn(value) then value = nil end; return self end,
        result = function() return value end,
    }
end

local result = pipe("  HELLO WORLD  ")
    :map(function(s) return s:lower() end)
    :map(function(s) return s:match("^%s*(.-)%s*$") end)
    :map(function(s) return s:gsub("%s+", "_") end)
    :result()
-- "hello_world"
```

## Line-by-Line Processing

```lua
local function process_lines(input, processors)
    local output = {}
    for line in input:gmatch("[^\n]+") do
        local result = line
        for _, proc in ipairs(processors) do
            result = proc(result)
            if result == nil then break end
        end
        if result then output[#output + 1] = result end
    end
    return output
end

local lines = process_lines(text, {
    function(line) return line:match("^%s*(.-)%s*$") end,  -- trim
    function(line) return line ~= "" and line or nil end,  -- skip empty
    function(line) return line:upper() end,                -- uppercase
})
```

## CSV Parser

```lua
local function parse_csv_line(line)
    local fields = {}
    local field = ""
    local in_quotes = false
    
    for i = 1, #line do
        local c = line:sub(i, i)
        if c == '"' then
            in_quotes = not in_quotes
        elseif c == ',' and not in_quotes then
            fields[#fields + 1] = field
            field = ""
        else
            field = field .. c
        end
    end
    fields[#fields + 1] = field
    
    return fields
end

local function parse_csv(text, has_header)
    local lines = {}
    for line in text:gmatch("[^\n]+") do
        lines[#lines + 1] = parse_csv_line(line)
    end
    
    if has_header then
        local headers = table.remove(lines, 1)
        local records = {}
        for _, row in ipairs(lines) do
            local record = {}
            for i, header in ipairs(headers) do
                record[header] = row[i]
            end
            records[#records + 1] = record
        end
        return records
    end
    
    return lines
end
```

## Stream Processing

```lua
local function lines_from_file(path)
    return coroutine.wrap(function()
        local file = io.open(path, "r")
        if not file then return end
        for line in file:lines() do
            coroutine.yield(line)
        end
        file:close()
    end)
end

-- Process large file without loading into memory
local count = 0
for line in lines_from_file("huge.log") do
    if line:match("ERROR") then
        count = count + 1
    end
end
print("Errors:", count)
```

## Real-World Example: Data Transformer

```lua
local Transformer = {}

function Transformer.new()
    return setmetatable({steps = {}}, {__index = Transformer})
end

function Transformer:trim()
    self.steps[#self.steps + 1] = function(s)
        return s:match("^%s*(.-)%s*$")
    end
    return self
end

function Transformer:lower()
    self.steps[#self.steps + 1] = string.lower
    return self
end

function Transformer:replace(pattern, replacement)
    self.steps[#self.steps + 1] = function(s)
        return s:gsub(pattern, replacement)
    end
    return self
end

function Transformer:apply(input)
    local result = input
    for _, step in ipairs(self.steps) do
        result = step(result)
    end
    return result
end

-- Usage
local clean = Transformer.new()
    :trim()
    :lower()
    :replace("%s+", "_")

print(clean:apply("  Hello World  "))  -- "hello_world"
```

## Practice Exercises

1. **Log Aggregator**: Group log entries by level and count
2. **Config Parser**: Parse INI-style config files
3. **Markdown Parser**: Convert simple markdown to HTML

---

## Module Complete!

You've completed Module 4: String Processing & Pattern Matching!

**Next Module:** [Module 5: File I/O & System Interaction](../module5/lesson-5.1-file-operations.md)
