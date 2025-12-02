# Module 5: File I/O & System Interaction

This module covers file operations, directory traversal, and process execution.

---

## Lesson 5.1: File Operations

### Reading Files

```lua
-- Read entire file
local function read_file(path)
    local file, err = io.open(path, "r")
    if not file then return nil, err end
    local content = file:read("*a")
    file:close()
    return content
end

-- Read lines
local function read_lines(path)
    local lines = {}
    for line in io.lines(path) do
        lines[#lines + 1] = line
    end
    return lines
end

-- Read with iterator (memory efficient)
for line in io.lines("large.txt") do
    process(line)
end
```

### Writing Files

```lua
-- Write file
local function write_file(path, content)
    local file, err = io.open(path, "w")
    if not file then return nil, err end
    file:write(content)
    file:close()
    return true
end

-- Append to file
local function append_file(path, content)
    local file = io.open(path, "a")
    if not file then return nil, "Cannot open file" end
    file:write(content)
    file:close()
    return true
end

-- Atomic write (write to temp, then rename)
local function atomic_write(path, content)
    local tmp = path .. ".tmp"
    local ok, err = write_file(tmp, content)
    if not ok then return nil, err end
    os.rename(tmp, path)
    return true
end
```

### File Modes

```lua
-- "r"  : read (default)
-- "w"  : write (truncate)
-- "a"  : append
-- "r+" : read/write
-- "w+" : read/write (truncate)
-- "a+" : read/append
-- "b"  : binary mode (e.g., "rb", "wb")
```

---

## Lesson 5.2: Directory Traversal

### Using LuaFileSystem

```lua
local lfs = require("lfs")

-- List directory
for file in lfs.dir(".") do
    if file ~= "." and file ~= ".." then
        print(file)
    end
end

-- File attributes
local attr = lfs.attributes("file.txt")
print(attr.mode)          -- "file" or "directory"
print(attr.size)          -- bytes
print(attr.modification)  -- timestamp

-- Create/remove directory
lfs.mkdir("new_folder")
lfs.rmdir("empty_folder")

-- Current directory
print(lfs.currentdir())
lfs.chdir("/tmp")
```

### Recursive Directory Walk

```lua
local function walk(dir, callback)
    for file in lfs.dir(dir) do
        if file ~= "." and file ~= ".." then
            local path = dir .. "/" .. file
            local attr = lfs.attributes(path)
            callback(path, attr)
            if attr.mode == "directory" then
                walk(path, callback)
            end
        end
    end
end

-- Find all Lua files
walk(".", function(path, attr)
    if attr.mode == "file" and path:match("%.lua$") then
        print(path)
    end
end)
```

---

## Lesson 5.3: Process Execution

### os.execute

```lua
-- Run command, get exit status
local status = os.execute("ls -la")
print(status)  -- 0 on success

-- With error checking
local ok, reason, code = os.execute("some_command")
if not ok then
    print("Failed:", reason, code)
end
```

### io.popen

```lua
-- Capture command output
local function exec(cmd)
    local handle = io.popen(cmd)
    local result = handle:read("*a")
    handle:close()
    return result
end

local files = exec("ls -1")
for file in files:gmatch("[^\n]+") do
    print(file)
end

-- Write to command stdin
local handle = io.popen("sort", "w")
handle:write("banana\napple\ncherry\n")
handle:close()
```

### Environment Variables

```lua
-- Read environment variable
local home = os.getenv("HOME")
local path = os.getenv("PATH")

-- Note: Lua has no built-in way to SET env vars
-- Use os.execute or external library
```

---

## Real-World Example: File Sync Utility

```lua
local lfs = require("lfs")

local function sync_directories(source, dest)
    lfs.mkdir(dest)
    
    for file in lfs.dir(source) do
        if file ~= "." and file ~= ".." then
            local src_path = source .. "/" .. file
            local dst_path = dest .. "/" .. file
            local src_attr = lfs.attributes(src_path)
            local dst_attr = lfs.attributes(dst_path)
            
            if src_attr.mode == "directory" then
                sync_directories(src_path, dst_path)
            else
                -- Copy if newer or doesn't exist
                if not dst_attr or src_attr.modification > dst_attr.modification then
                    local content = read_file(src_path)
                    write_file(dst_path, content)
                    print("Copied:", src_path)
                end
            end
        end
    end
end
```

## Practice Exercises

1. **Disk Usage**: Calculate total size of directory
2. **File Watcher**: Monitor directory for changes
3. **Log Rotator**: Rotate log files by size/date

---

**Next Module:** [Module 6: Building CLI Tools](../module6/lesson-6.1-argument-parsing.md)
