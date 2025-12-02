# Lesson 5.2: Directory Traversal

**Duration:** 45 minutes  
**Prerequisites:** Lesson 5.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Traverse directory trees recursively
2. Filter files by patterns and attributes
3. Implement file search utilities
4. Handle symbolic links and special files

---

## LuaFileSystem Basics

```lua
local lfs = require("lfs")

-- Get current directory
print(lfs.currentdir())

-- Change directory
lfs.chdir("/tmp")

-- Create directory
lfs.mkdir("new_folder")

-- Remove empty directory
lfs.rmdir("empty_folder")

-- File/directory attributes
local attr = lfs.attributes("file.txt")
if attr then
    print("Mode:", attr.mode)           -- "file" or "directory"
    print("Size:", attr.size)           -- bytes
    print("Modified:", attr.modification)
    print("Access:", attr.access)
    print("Permissions:", attr.permissions)
end
```

---

## Directory Iteration

```lua
-- Basic directory listing
for entry in lfs.dir(".") do
    if entry ~= "." and entry ~= ".." then
        print(entry)
    end
end

-- With attributes
for entry in lfs.dir(".") do
    if entry ~= "." and entry ~= ".." then
        local attr = lfs.attributes(entry)
        print(string.format("%-30s %s %10d", 
            entry, attr.mode, attr.size or 0))
    end
end
```

---

## Recursive Directory Walk

```lua
local function walk(dir, callback, depth)
    depth = depth or 0
    
    for entry in lfs.dir(dir) do
        if entry ~= "." and entry ~= ".." then
            local path = dir .. "/" .. entry
            local attr = lfs.attributes(path)
            
            if attr then
                callback(path, attr, depth)
                
                if attr.mode == "directory" then
                    walk(path, callback, depth + 1)
                end
            end
        end
    end
end

-- Usage: List all files
walk(".", function(path, attr, depth)
    local indent = string.rep("  ", depth)
    local icon = attr.mode == "directory" and "📁" or "📄"
    print(indent .. icon .. " " .. path)
end)
```

---

## File Finder

```lua
local FileFinder = {}

function FileFinder.new()
    return setmetatable({
        results = {},
        filters = {},
    }, {__index = FileFinder})
end

function FileFinder:in_directory(dir)
    self.root = dir
    return self
end

function FileFinder:with_extension(ext)
    self.filters[#self.filters + 1] = function(path, attr)
        return path:match("%." .. ext .. "$")
    end
    return self
end

function FileFinder:with_name_pattern(pattern)
    self.filters[#self.filters + 1] = function(path, attr)
        local name = path:match("([^/]+)$")
        return name:match(pattern)
    end
    return self
end

function FileFinder:larger_than(bytes)
    self.filters[#self.filters + 1] = function(path, attr)
        return attr.size and attr.size > bytes
    end
    return self
end

function FileFinder:modified_after(timestamp)
    self.filters[#self.filters + 1] = function(path, attr)
        return attr.modification and attr.modification > timestamp
    end
    return self
end

function FileFinder:files_only()
    self.filters[#self.filters + 1] = function(path, attr)
        return attr.mode == "file"
    end
    return self
end

function FileFinder:directories_only()
    self.filters[#self.filters + 1] = function(path, attr)
        return attr.mode == "directory"
    end
    return self
end

function FileFinder:matches_all(path, attr)
    for _, filter in ipairs(self.filters) do
        if not filter(path, attr) then
            return false
        end
    end
    return true
end

function FileFinder:find()
    self.results = {}
    
    local function search(dir)
        for entry in lfs.dir(dir) do
            if entry ~= "." and entry ~= ".." then
                local path = dir .. "/" .. entry
                local attr = lfs.attributes(path)
                
                if attr then
                    if self:matches_all(path, attr) then
                        self.results[#self.results + 1] = {
                            path = path,
                            attr = attr,
                        }
                    end
                    
                    if attr.mode == "directory" then
                        search(path)
                    end
                end
            end
        end
    end
    
    search(self.root or ".")
    return self.results
end

-- Usage
local finder = FileFinder.new()
local lua_files = finder
    :in_directory("./src")
    :files_only()
    :with_extension("lua")
    :find()

for _, file in ipairs(lua_files) do
    print(file.path, file.attr.size)
end
```

---

## Glob Pattern Matching

```lua
local function glob_to_pattern(glob)
    local pattern = glob
    pattern = pattern:gsub("%.", "%%.")
    pattern = pattern:gsub("%*%*", "\0")  -- placeholder
    pattern = pattern:gsub("%*", "[^/]*")
    pattern = pattern:gsub("\0", ".*")
    pattern = pattern:gsub("%?", ".")
    return "^" .. pattern .. "$"
end

local function glob(pattern, dir)
    dir = dir or "."
    local lua_pattern = glob_to_pattern(pattern)
    local results = {}
    
    local function search(current_dir, rel_path)
        for entry in lfs.dir(current_dir) do
            if entry ~= "." and entry ~= ".." then
                local full_path = current_dir .. "/" .. entry
                local relative = rel_path .. "/" .. entry
                local attr = lfs.attributes(full_path)
                
                if attr then
                    if relative:match(lua_pattern) then
                        results[#results + 1] = full_path
                    end
                    
                    if attr.mode == "directory" then
                        search(full_path, relative)
                    end
                end
            end
        end
    end
    
    search(dir, "")
    return results
end

-- Usage
local files = glob("**/*.lua")      -- all Lua files
local tests = glob("**/test_*.lua") -- all test files
local configs = glob("*.json")      -- JSON in current dir
```

---

## Real-World Example: Disk Usage Calculator

```lua
local function calculate_size(path)
    local attr = lfs.attributes(path)
    if not attr then return 0 end
    
    if attr.mode == "file" then
        return attr.size
    elseif attr.mode == "directory" then
        local total = 0
        for entry in lfs.dir(path) do
            if entry ~= "." and entry ~= ".." then
                total = total + calculate_size(path .. "/" .. entry)
            end
        end
        return total
    end
    
    return 0
end

local function format_size(bytes)
    local units = {"B", "KB", "MB", "GB", "TB"}
    local unit = 1
    local size = bytes
    
    while size >= 1024 and unit < #units do
        size = size / 1024
        unit = unit + 1
    end
    
    return string.format("%.2f %s", size, units[unit])
end

local function disk_usage(dir, depth)
    depth = depth or 1
    local entries = {}
    
    for entry in lfs.dir(dir) do
        if entry ~= "." and entry ~= ".." then
            local path = dir .. "/" .. entry
            local size = calculate_size(path)
            entries[#entries + 1] = {
                name = entry,
                path = path,
                size = size,
                attr = lfs.attributes(path),
            }
        end
    end
    
    -- Sort by size descending
    table.sort(entries, function(a, b)
        return a.size > b.size
    end)
    
    -- Display
    local total = 0
    for _, entry in ipairs(entries) do
        total = total + entry.size
        local icon = entry.attr.mode == "directory" and "📁" or "📄"
        print(string.format("%s %10s  %s", 
            icon, format_size(entry.size), entry.name))
    end
    
    print(string.rep("-", 40))
    print(string.format("   %10s  Total", format_size(total)))
end

-- Usage
disk_usage(".")
```

---

## Practice Exercises

### Exercise 1: Duplicate Finder
Find duplicate files by comparing sizes and contents:

```lua
local duplicates = find_duplicates("./documents")
for hash, files in pairs(duplicates) do
    if #files > 1 then
        print("Duplicates:")
        for _, f in ipairs(files) do print("  " .. f) end
    end
end
```

### Exercise 2: Directory Sync
Implement one-way directory synchronization:

```lua
sync_directories("./source", "./backup", {
    delete = false,  -- don't delete extra files in dest
    dry_run = true,  -- just show what would happen
})
```

### Exercise 3: File Watcher
Watch a directory for changes:

```lua
watch("./src", function(event, path)
    print(event, path)  -- "created", "modified", "deleted"
end)
```

---

## Key Takeaways

1. **LuaFileSystem is essential** - Core library for file operations
2. **Always check for . and ..** - Skip these in directory iteration
3. **Handle errors gracefully** - Files may not exist or be accessible
4. **Use recursion for trees** - Natural fit for directory structures
5. **Cache attributes** - Avoid repeated lfs.attributes calls

---

## Next Lesson

[Lesson 5.3: Process Execution & Pipes](lesson-5.3-process-execution.md)
