# Lesson 7.3: Custom Serialization

**Duration:** 45 minutes  
**Prerequisites:** Lessons 7.1, 7.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Serialize Lua tables to string format
2. Handle circular references
3. Implement binary serialization
4. Create custom format handlers

---

## Table Serialization

```lua
local Serializer = {}

function Serializer.serialize(value, indent)
    indent = indent or 0
    local t = type(value)
    
    if t == "nil" then
        return "nil"
    elseif t == "boolean" then
        return value and "true" or "false"
    elseif t == "number" then
        if value ~= value then return "0/0" end  -- NaN
        if value == math.huge then return "math.huge" end
        if value == -math.huge then return "-math.huge" end
        return tostring(value)
    elseif t == "string" then
        return string.format("%q", value)
    elseif t == "table" then
        return Serializer.serialize_table(value, indent)
    else
        error("Cannot serialize " .. t)
    end
end

function Serializer.serialize_table(tbl, indent)
    local spaces = string.rep("  ", indent)
    local parts = {}
    
    -- Check if array-like
    local n = #tbl
    local is_array = n > 0
    for k in pairs(tbl) do
        if type(k) ~= "number" or k < 1 or k > n or k ~= math.floor(k) then
            is_array = false
            break
        end
    end
    
    parts[#parts + 1] = "{"
    
    if is_array then
        for i, v in ipairs(tbl) do
            parts[#parts + 1] = spaces .. "  " .. Serializer.serialize(v, indent + 1) .. ","
        end
    else
        local keys = {}
        for k in pairs(tbl) do keys[#keys + 1] = k end
        table.sort(keys, function(a, b)
            if type(a) == type(b) then
                return tostring(a) < tostring(b)
            end
            return type(a) < type(b)
        end)
        
        for _, k in ipairs(keys) do
            local key_str
            if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                key_str = k
            else
                key_str = "[" .. Serializer.serialize(k) .. "]"
            end
            parts[#parts + 1] = spaces .. "  " .. key_str .. " = " .. 
                               Serializer.serialize(tbl[k], indent + 1) .. ","
        end
    end
    
    parts[#parts + 1] = spaces .. "}"
    return table.concat(parts, "\n")
end

function Serializer.deserialize(str)
    local chunk = load("return " .. str)
    if chunk then
        return chunk()
    end
    return nil, "Invalid serialized data"
end
```

---

## Handling Circular References

```lua
local function serialize_with_refs(value)
    local refs = {}
    local ref_count = 0
    
    local function scan(v)
        if type(v) == "table" then
            if refs[v] then
                refs[v].count = refs[v].count + 1
            else
                refs[v] = {count = 1}
                for _, val in pairs(v) do
                    scan(val)
                end
            end
        end
    end
    
    local function emit(v, indent)
        indent = indent or 0
        local spaces = string.rep("  ", indent)
        
        if type(v) ~= "table" then
            return Serializer.serialize(v)
        end
        
        local ref = refs[v]
        if ref.id then
            return string.format("__ref[%d]", ref.id)
        end
        
        if ref.count > 1 then
            ref_count = ref_count + 1
            ref.id = ref_count
        end
        
        local parts = {"{"}
        for k, val in pairs(v) do
            local key = type(k) == "string" and k:match("^[%a_][%w_]*$") 
                        and k or ("[" .. emit(k) .. "]")
            parts[#parts + 1] = spaces .. "  " .. key .. " = " .. emit(val, indent + 1) .. ","
        end
        parts[#parts + 1] = spaces .. "}"
        
        local result = table.concat(parts, "\n")
        if ref.id then
            result = string.format("__ref[%d] = %s", ref.id, result)
        end
        return result
    end
    
    scan(value)
    
    local output = emit(value)
    
    if ref_count > 0 then
        return "local __ref = {}\n" .. output .. "\nreturn __ref[1]"
    end
    return "return " .. output
end
```

---

## Binary Serialization

```lua
local Binary = {}

-- Pack/unpack using string.pack (Lua 5.3+)
function Binary.pack_int32(n)
    return string.pack("<i4", n)
end

function Binary.unpack_int32(str, pos)
    return string.unpack("<i4", str, pos)
end

function Binary.pack_string(s)
    return string.pack("<s4", s)
end

function Binary.unpack_string(str, pos)
    return string.unpack("<s4", str, pos)
end

-- Custom binary format
function Binary.serialize(value)
    local parts = {}
    
    local function write(v)
        local t = type(v)
        if t == "nil" then
            parts[#parts + 1] = string.pack("B", 0)
        elseif t == "boolean" then
            parts[#parts + 1] = string.pack("B", v and 2 or 1)
        elseif t == "number" then
            if v == math.floor(v) and v >= -2147483648 and v <= 2147483647 then
                parts[#parts + 1] = string.pack("B i4", 3, v)
            else
                parts[#parts + 1] = string.pack("B d", 4, v)
            end
        elseif t == "string" then
            parts[#parts + 1] = string.pack("B s4", 5, v)
        elseif t == "table" then
            local count = 0
            for _ in pairs(v) do count = count + 1 end
            parts[#parts + 1] = string.pack("B I4", 6, count)
            for k, val in pairs(v) do
                write(k)
                write(val)
            end
        end
    end
    
    write(value)
    return table.concat(parts)
end

function Binary.deserialize(data)
    local pos = 1
    
    local function read()
        local type_byte
        type_byte, pos = string.unpack("B", data, pos)
        
        if type_byte == 0 then
            return nil
        elseif type_byte == 1 then
            return false
        elseif type_byte == 2 then
            return true
        elseif type_byte == 3 then
            local n
            n, pos = string.unpack("i4", data, pos)
            return n
        elseif type_byte == 4 then
            local n
            n, pos = string.unpack("d", data, pos)
            return n
        elseif type_byte == 5 then
            local s
            s, pos = string.unpack("s4", data, pos)
            return s
        elseif type_byte == 6 then
            local count
            count, pos = string.unpack("I4", data, pos)
            local t = {}
            for _ = 1, count do
                local k = read()
                local v = read()
                t[k] = v
            end
            return t
        end
    end
    
    return read()
end
```

---

## Module Complete!

You've completed Module 7: Data Formats & Serialization!

**Next Module:** [Module 8: Network & HTTP](../module8/lesson-8.1-sockets-networking.md)
