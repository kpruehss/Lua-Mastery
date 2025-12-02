# Lesson 7.1: JSON Processing

**Duration:** 60 minutes  
**Prerequisites:** Module 6

---

## Learning Objectives

By the end of this lesson, you will:

1. Parse and generate JSON with dkjson
2. Handle edge cases and errors
3. Work with nested structures
4. Implement JSON schema validation
5. Build a JSON-based API client

---

## JSON Libraries for Lua

Several JSON libraries are available:

| Library | Speed | Features | Notes |
|---------|-------|----------|-------|
| dkjson | Good | Pure Lua, full JSON | Most portable |
| cjson | Fast | C extension | Requires compilation |
| rapidjson | Fastest | C++ wrapper | LuaJIT FFI |
| lunajson | Good | Pure Lua, streaming | Good for large files |

We'll use **dkjson** for portability:

```bash
luarocks install dkjson
```

---

## Basic Usage

### Encoding Lua to JSON

```lua
local json = require("dkjson")

-- Simple values
print(json.encode("hello"))     -- "hello"
print(json.encode(42))          -- 42
print(json.encode(true))        -- true
print(json.encode(nil))         -- null

-- Tables as objects
local user = {
    name = "Alice",
    age = 30,
    email = "alice@example.com",
}
print(json.encode(user))
-- {"name":"Alice","age":30,"email":"alice@example.com"}

-- Tables as arrays
local numbers = {1, 2, 3, 4, 5}
print(json.encode(numbers))
-- [1,2,3,4,5]

-- Mixed (array wins if sequential keys exist)
local mixed = {10, 20, key = "value"}
print(json.encode(mixed))
-- [10,20] (non-sequential keys ignored!)
```

### Pretty Printing

```lua
local data = {
    name = "Alice",
    address = {
        street = "123 Main St",
        city = "Springfield",
    },
    hobbies = {"coding", "reading", "gaming"},
}

-- Compact (default)
print(json.encode(data))

-- Pretty printed
print(json.encode(data, {indent = true}))
--[[
{
  "name": "Alice",
  "address": {
    "street": "123 Main St",
    "city": "Springfield"
  },
  "hobbies": [
    "coding",
    "reading",
    "gaming"
  ]
}
]]

-- Custom indentation
print(json.encode(data, {indent = true, indent_char = "\t"}))
```

### Decoding JSON to Lua

```lua
local json = require("dkjson")

-- Parse JSON string
local str = '{"name":"Bob","age":25,"active":true}'
local data, pos, err = json.decode(str)

if err then
    print("Parse error at position", pos, ":", err)
else
    print(data.name)    -- Bob
    print(data.age)     -- 25
    print(data.active)  -- true
end

-- Parse with position tracking
local str = '{"a":1}{"b":2}'
local obj1, pos1 = json.decode(str, 1)
local obj2, pos2 = json.decode(str, pos1)
print(obj1.a, obj2.b)  -- 1, 2
```

---

## Handling Edge Cases

### Null Values

```lua
-- JSON null becomes Lua nil by default
local str = '{"value": null}'
local data = json.decode(str)
print(data.value)  -- nil

-- Use json.null sentinel for explicit nulls
local str = '{"value": null}'
local data = json.decode(str, 1, json.null)
if data.value == json.null then
    print("Explicit null")
end

-- Encoding nil vs json.null
local t1 = {a = nil}
local t2 = {a = json.null}
print(json.encode(t1))  -- {}
print(json.encode(t2))  -- {"a":null}
```

### Empty Objects vs Arrays

```lua
-- Empty table becomes empty object
print(json.encode({}))  -- {}

-- Force array with array marker
local empty_array = json.encode(setmetatable({}, {__jsontype = "array"}))
print(empty_array)  -- []

-- Or use dkjson's empty array helper
local arr = {n = 0}  -- dkjson recognizes this as empty array
print(json.encode(arr))
```

### Special Numbers

```lua
-- Infinity and NaN are not valid JSON
local data = {
    inf = math.huge,
    neg_inf = -math.huge,
    nan = 0/0,
}

-- Default: raises error
-- With exception handler:
local str = json.encode(data, {
    exception = function(reason, value, state, default_message)
        if reason == "encode" then
            if value ~= value then return '"NaN"' end  -- NaN
            if value == math.huge then return '"Infinity"' end
            if value == -math.huge then return '"-Infinity"' end
        end
        return default_message
    end
})
```

### Unicode

```lua
-- Unicode is preserved
local data = {greeting = "こんにちは", emoji = "🚀"}
local str = json.encode(data)
print(str)
-- {"greeting":"こんにちは","emoji":"🚀"}

-- Escape non-ASCII if needed
local str = json.encode(data, {ascii = true})
-- {"greeting":"\u3053\u3093\u306b\u3061\u306f","emoji":"\ud83d\ude80"}
```

---

## Working with Nested Data

### Safe Access Pattern

```lua
local function get_path(obj, path)
    local current = obj
    for key in path:gmatch("[^.]+") do
        if type(current) ~= "table" then
            return nil
        end
        -- Handle array indices
        local index = tonumber(key)
        current = current[index or key]
    end
    return current
end

local data = json.decode([[
{
    "users": [
        {"name": "Alice", "profile": {"age": 30}},
        {"name": "Bob", "profile": {"age": 25}}
    ]
}
]])

print(get_path(data, "users.1.name"))         -- Alice
print(get_path(data, "users.2.profile.age"))  -- 25
print(get_path(data, "users.3.name"))         -- nil (safe)
```

### Deep Merge

```lua
local function deep_merge(target, source)
    for k, v in pairs(source) do
        if type(v) == "table" and type(target[k]) == "table" then
            deep_merge(target[k], v)
        else
            target[k] = v
        end
    end
    return target
end

local defaults = json.decode('{"host":"localhost","port":8080,"debug":false}')
local overrides = json.decode('{"port":3000,"debug":true}')

local config = deep_merge(defaults, overrides)
print(json.encode(config, {indent = true}))
-- {"host":"localhost","port":3000,"debug":true}
```

---

## JSON Schema Validation

```lua
local Schema = {}

function Schema.validate(data, schema)
    -- Type checking
    if schema.type then
        local lua_type = type(data)
        local json_type = schema.type
        
        if json_type == "object" and lua_type ~= "table" then
            return false, "expected object, got " .. lua_type
        elseif json_type == "array" and lua_type ~= "table" then
            return false, "expected array, got " .. lua_type
        elseif json_type == "string" and lua_type ~= "string" then
            return false, "expected string, got " .. lua_type
        elseif json_type == "number" and lua_type ~= "number" then
            return false, "expected number, got " .. lua_type
        elseif json_type == "boolean" and lua_type ~= "boolean" then
            return false, "expected boolean, got " .. lua_type
        elseif json_type == "null" and data ~= nil then
            return false, "expected null"
        end
    end
    
    -- Required properties
    if schema.required then
        for _, key in ipairs(schema.required) do
            if data[key] == nil then
                return false, "missing required property: " .. key
            end
        end
    end
    
    -- Property validation
    if schema.properties and type(data) == "table" then
        for key, prop_schema in pairs(schema.properties) do
            if data[key] ~= nil then
                local ok, err = Schema.validate(data[key], prop_schema)
                if not ok then
                    return false, key .. ": " .. err
                end
            end
        end
    end
    
    -- Array items
    if schema.items and type(data) == "table" then
        for i, item in ipairs(data) do
            local ok, err = Schema.validate(item, schema.items)
            if not ok then
                return false, "[" .. i .. "]: " .. err
            end
        end
    end
    
    -- String constraints
    if schema.minLength and type(data) == "string" then
        if #data < schema.minLength then
            return false, "string too short (min " .. schema.minLength .. ")"
        end
    end
    
    if schema.maxLength and type(data) == "string" then
        if #data > schema.maxLength then
            return false, "string too long (max " .. schema.maxLength .. ")"
        end
    end
    
    if schema.pattern and type(data) == "string" then
        if not data:match(schema.pattern) then
            return false, "string does not match pattern"
        end
    end
    
    -- Number constraints
    if schema.minimum and type(data) == "number" then
        if data < schema.minimum then
            return false, "number below minimum (" .. schema.minimum .. ")"
        end
    end
    
    if schema.maximum and type(data) == "number" then
        if data > schema.maximum then
            return false, "number above maximum (" .. schema.maximum .. ")"
        end
    end
    
    -- Enum
    if schema.enum then
        local found = false
        for _, valid in ipairs(schema.enum) do
            if data == valid then
                found = true
                break
            end
        end
        if not found then
            return false, "value not in enum"
        end
    end
    
    return true
end

-- Usage
local user_schema = {
    type = "object",
    required = {"name", "email"},
    properties = {
        name = {type = "string", minLength = 1, maxLength = 100},
        email = {type = "string", pattern = "^[^@]+@[^@]+%.[^@]+$"},
        age = {type = "number", minimum = 0, maximum = 150},
        role = {type = "string", enum = {"admin", "user", "guest"}},
    },
}

local valid_user = {name = "Alice", email = "alice@example.com", age = 30}
local invalid_user = {name = "", email = "not-an-email"}

print(Schema.validate(valid_user, user_schema))    -- true
print(Schema.validate(invalid_user, user_schema))  -- false, "name: string too short"
```

---

## Real-World Example: REST API Client

```lua
local json = require("dkjson")
local http = require("socket.http")
local ltn12 = require("ltn12")

local APIClient = {}
APIClient.__index = APIClient

function APIClient.new(base_url, options)
    options = options or {}
    return setmetatable({
        base_url = base_url:gsub("/$", ""),
        headers = options.headers or {},
        timeout = options.timeout or 30,
    }, APIClient)
end

function APIClient:request(method, path, body)
    local url = self.base_url .. path
    local response_body = {}
    
    local request_headers = {
        ["Content-Type"] = "application/json",
        ["Accept"] = "application/json",
    }
    
    for k, v in pairs(self.headers) do
        request_headers[k] = v
    end
    
    local request_body = nil
    if body then
        request_body = json.encode(body)
        request_headers["Content-Length"] = #request_body
    end
    
    local result, status_code, response_headers = http.request{
        url = url,
        method = method,
        headers = request_headers,
        source = request_body and ltn12.source.string(request_body),
        sink = ltn12.sink.table(response_body),
    }
    
    local response_text = table.concat(response_body)
    local data, pos, err = json.decode(response_text)
    
    return {
        status = status_code,
        headers = response_headers,
        data = data,
        raw = response_text,
        ok = status_code >= 200 and status_code < 300,
    }
end

function APIClient:get(path)
    return self:request("GET", path)
end

function APIClient:post(path, body)
    return self:request("POST", path, body)
end

function APIClient:put(path, body)
    return self:request("PUT", path, body)
end

function APIClient:delete(path)
    return self:request("DELETE", path)
end

-- Usage
local api = APIClient.new("https://jsonplaceholder.typicode.com", {
    headers = {
        ["X-Custom-Header"] = "value",
    },
})

-- GET request
local response = api:get("/users/1")
if response.ok then
    print("User:", response.data.name)
else
    print("Error:", response.status)
end

-- POST request
local response = api:post("/posts", {
    title = "Hello World",
    body = "This is my first post",
    userId = 1,
})
if response.ok then
    print("Created post:", response.data.id)
end
```

---

## Practice Exercises

### Exercise 1: JSON Diff
Compare two JSON objects and return differences:

```lua
local diff = json_diff(
    {name = "Alice", age = 30},
    {name = "Alice", age = 31, city = "NYC"}
)
-- {changed = {age = {old = 30, new = 31}}, added = {city = "NYC"}, removed = {}}
```

### Exercise 2: JSON Path Query
Implement JSONPath-like queries:

```lua
local data = json.decode(api_response)
local names = json_query(data, "$.users[*].name")
-- {"Alice", "Bob", "Charlie"}
```

### Exercise 3: Streaming JSON Parser
Parse large JSON files without loading entirely into memory:

```lua
for item in json_stream("large_file.json", "$.items[*]") do
    process(item)
end
```

---

## Key Takeaways

1. **dkjson is portable** - Pure Lua, works everywhere
2. **Handle null carefully** - Becomes nil, use json.null for explicit
3. **Check decode errors** - Returns nil, position, error message
4. **Pretty print for debugging** - `{indent = true}`
5. **Validate input** - Don't trust external JSON
6. **Watch for mixed tables** - Array keys take precedence

---

## Next Lesson

[Lesson 7.2: Other Data Formats](lesson-7.2-other-formats.md)

Next, you'll learn to work with CSV, YAML, and XML formats.
