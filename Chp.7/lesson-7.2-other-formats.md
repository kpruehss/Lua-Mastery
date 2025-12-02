# Lesson 7.2: Other Data Formats

**Duration:** 45 minutes  
**Prerequisites:** Lesson 7.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Parse and generate CSV data
2. Work with YAML-like formats
3. Handle XML with patterns
4. Process binary formats

---

## CSV Processing

### CSV Parser

```lua
local CSV = {}

function CSV.parse_line(line, delimiter)
    delimiter = delimiter or ","
    local fields = {}
    local field = ""
    local in_quotes = false
    local i = 1
    
    while i <= #line do
        local c = line:sub(i, i)
        
        if c == '"' then
            if in_quotes and line:sub(i + 1, i + 1) == '"' then
                field = field .. '"'
                i = i + 1
            else
                in_quotes = not in_quotes
            end
        elseif c == delimiter and not in_quotes then
            fields[#fields + 1] = field
            field = ""
        else
            field = field .. c
        end
        
        i = i + 1
    end
    
    fields[#fields + 1] = field
    return fields
end

function CSV.parse(text, opts)
    opts = opts or {}
    local delimiter = opts.delimiter or ","
    local has_header = opts.header ~= false
    
    local lines = {}
    for line in text:gmatch("[^\r\n]+") do
        lines[#lines + 1] = CSV.parse_line(line, delimiter)
    end
    
    if has_header and #lines > 0 then
        local headers = table.remove(lines, 1)
        local records = {}
        
        for _, row in ipairs(lines) do
            local record = {}
            for i, header in ipairs(headers) do
                record[header] = row[i]
            end
            records[#records + 1] = record
        end
        
        return records, headers
    end
    
    return lines
end

function CSV.stringify(data, opts)
    opts = opts or {}
    local delimiter = opts.delimiter or ","
    local headers = opts.headers
    
    local function escape(value)
        value = tostring(value or "")
        if value:match('[,"\r\n]') then
            return '"' .. value:gsub('"', '""') .. '"'
        end
        return value
    end
    
    local lines = {}
    
    -- Auto-detect headers from first record
    if not headers and #data > 0 and type(data[1]) == "table" then
        headers = {}
        for k in pairs(data[1]) do
            headers[#headers + 1] = k
        end
        table.sort(headers)
    end
    
    -- Header row
    if headers then
        local row = {}
        for _, h in ipairs(headers) do
            row[#row + 1] = escape(h)
        end
        lines[#lines + 1] = table.concat(row, delimiter)
    end
    
    -- Data rows
    for _, record in ipairs(data) do
        local row = {}
        if headers then
            for _, h in ipairs(headers) do
                row[#row + 1] = escape(record[h])
            end
        else
            for _, v in ipairs(record) do
                row[#row + 1] = escape(v)
            end
        end
        lines[#lines + 1] = table.concat(row, delimiter)
    end
    
    return table.concat(lines, "\n")
end
```

---

## YAML-like Format

```lua
local YAML = {}

function YAML.parse(text)
    local result = {}
    local stack = {{obj = result, indent = -1}}
    
    for line in text:gmatch("[^\n]+") do
        -- Skip comments and empty lines
        if line:match("^%s*#") or line:match("^%s*$") then
            goto continue
        end
        
        local indent = #(line:match("^(%s*)") or "")
        local content = line:match("^%s*(.-)%s*$")
        
        -- Pop stack to find parent
        while #stack > 1 and indent <= stack[#stack].indent do
            table.remove(stack)
        end
        
        local current = stack[#stack].obj
        
        -- List item
        if content:match("^%- ") then
            local value = content:match("^%- (.+)$")
            if type(current) ~= "table" then
                current = {}
            end
            current[#current + 1] = YAML.parse_value(value)
        
        -- Key-value pair
        elseif content:match(":") then
            local key, value = content:match("^([^:]+):%s*(.*)$")
            key = key:match("^%s*(.-)%s*$")
            
            if value == "" then
                -- Nested object
                current[key] = {}
                table.insert(stack, {obj = current[key], indent = indent})
            else
                current[key] = YAML.parse_value(value)
            end
        end
        
        ::continue::
    end
    
    return result
end

function YAML.parse_value(str)
    if str == "true" then return true end
    if str == "false" then return false end
    if str == "null" or str == "~" then return nil end
    if str:match("^%-?%d+$") then return tonumber(str) end
    if str:match("^%-?%d+%.%d+$") then return tonumber(str) end
    if str:match('^".*"$') then return str:sub(2, -2) end
    if str:match("^'.*'$") then return str:sub(2, -2) end
    return str
end

function YAML.stringify(data, indent)
    indent = indent or 0
    local prefix = string.rep("  ", indent)
    local lines = {}
    
    if type(data) ~= "table" then
        return tostring(data)
    end
    
    -- Check if array
    local is_array = #data > 0
    
    if is_array then
        for _, v in ipairs(data) do
            if type(v) == "table" then
                lines[#lines + 1] = prefix .. "-"
                lines[#lines + 1] = YAML.stringify(v, indent + 1)
            else
                lines[#lines + 1] = prefix .. "- " .. tostring(v)
            end
        end
    else
        for k, v in pairs(data) do
            if type(v) == "table" then
                lines[#lines + 1] = prefix .. k .. ":"
                lines[#lines + 1] = YAML.stringify(v, indent + 1)
            else
                lines[#lines + 1] = prefix .. k .. ": " .. tostring(v)
            end
        end
    end
    
    return table.concat(lines, "\n")
end
```

---

## Simple XML Handling

```lua
local XML = {}

function XML.parse(text)
    local stack = {{children = {}}}
    
    -- Remove XML declaration and comments
    text = text:gsub("<%?.-?%>", "")
    text = text:gsub("<!%-%-.-%-%->", "")
    
    local pos = 1
    while pos <= #text do
        -- Find next tag
        local tag_start = text:find("<", pos)
        if not tag_start then break end
        
        -- Text before tag
        if tag_start > pos then
            local content = text:sub(pos, tag_start - 1):match("^%s*(.-)%s*$")
            if content ~= "" then
                local parent = stack[#stack]
                parent.children[#parent.children + 1] = content
            end
        end
        
        local tag_end = text:find(">", tag_start)
        local tag = text:sub(tag_start + 1, tag_end - 1)
        
        if tag:match("^/") then
            -- Closing tag
            table.remove(stack)
        elseif tag:match("/$") then
            -- Self-closing tag
            local name = tag:match("^([%w_]+)")
            local elem = {name = name, attrs = {}, children = {}}
            for attr, value in tag:gmatch('([%w_]+)="([^"]*)"') do
                elem.attrs[attr] = value
            end
            local parent = stack[#stack]
            parent.children[#parent.children + 1] = elem
        else
            -- Opening tag
            local name = tag:match("^([%w_]+)")
            local elem = {name = name, attrs = {}, children = {}}
            for attr, value in tag:gmatch('([%w_]+)="([^"]*)"') do
                elem.attrs[attr] = value
            end
            local parent = stack[#stack]
            parent.children[#parent.children + 1] = elem
            stack[#stack + 1] = elem
        end
        
        pos = tag_end + 1
    end
    
    return stack[1].children[1]
end

function XML.stringify(elem, indent)
    indent = indent or 0
    local prefix = string.rep("  ", indent)
    
    if type(elem) == "string" then
        return prefix .. elem
    end
    
    local lines = {}
    local attrs = ""
    for k, v in pairs(elem.attrs) do
        attrs = attrs .. string.format(' %s="%s"', k, v)
    end
    
    if #elem.children == 0 then
        lines[#lines + 1] = string.format("%s<%s%s/>", prefix, elem.name, attrs)
    else
        lines[#lines + 1] = string.format("%s<%s%s>", prefix, elem.name, attrs)
        for _, child in ipairs(elem.children) do
            lines[#lines + 1] = XML.stringify(child, indent + 1)
        end
        lines[#lines + 1] = string.format("%s</%s>", prefix, elem.name)
    end
    
    return table.concat(lines, "\n")
end
```

---

## Practice Exercises

1. **TSV Parser**: Handle tab-separated values
2. **Config File**: Parse Apache/Nginx-style configs
3. **Binary Reader**: Read structured binary files

---

## Next Lesson

[Lesson 7.3: Custom Serialization](lesson-7.3-custom-serialization.md)
