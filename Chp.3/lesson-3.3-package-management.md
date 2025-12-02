# Lesson 3.3: Package Management & Dependencies

**Duration:** 45 minutes  
**Prerequisites:** Lessons 3.1, 3.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Use LuaRocks to manage packages
2. Create a rockspec file
3. Handle dependencies in projects
4. Publish packages to LuaRocks
5. Set up local development environments

---

## LuaRocks Basics

LuaRocks is Lua's package manager, similar to npm or pip.

### Installation

```bash
# macOS
brew install luarocks

# Ubuntu/Debian
sudo apt install luarocks

# From source
wget https://luarocks.org/releases/luarocks-3.11.0.tar.gz
tar zxf luarocks-3.11.0.tar.gz
cd luarocks-3.11.0
./configure && make && sudo make install
```

### Basic Commands

```bash
# Search for packages
luarocks search json
luarocks search http

# Install a package (system-wide)
sudo luarocks install dkjson

# Install locally (user)
luarocks install --local dkjson

# Install specific version
luarocks install dkjson 2.5

# List installed packages
luarocks list

# Show package info
luarocks show dkjson

# Remove package
luarocks remove dkjson

# Update all packages
luarocks-admin make_manifest
```

### Using Local Packages

```bash
# Set up local tree
luarocks install --local mypackage

# Add to your shell config (.bashrc, .zshrc)
eval $(luarocks path --bin)

# Or manually:
export LUA_PATH="$HOME/.luarocks/share/lua/5.4/?.lua;$HOME/.luarocks/share/lua/5.4/?/init.lua;$LUA_PATH"
export LUA_CPATH="$HOME/.luarocks/lib/lua/5.4/?.so;$LUA_CPATH"
```

---

## Popular Packages

### JSON (dkjson)

```lua
local json = require("dkjson")

-- Encode
local data = {name = "Alice", age = 30, hobbies = {"coding", "reading"}}
local str = json.encode(data, {indent = true})
print(str)

-- Decode
local decoded, pos, err = json.decode(str)
if err then
    print("Error:", err)
else
    print(decoded.name)  -- Alice
end
```

### HTTP (lua-requests or luasocket)

```lua
-- Using luasocket + ssl
local http = require("socket.http")
local ltn12 = require("ltn12")

local response = {}
local result, status = http.request{
    url = "https://api.example.com/data",
    sink = ltn12.sink.table(response),
}

if status == 200 then
    print(table.concat(response))
end
```

### File System (luafilesystem)

```lua
local lfs = require("lfs")

-- Current directory
print(lfs.currentdir())

-- List directory
for file in lfs.dir(".") do
    if file ~= "." and file ~= ".." then
        local attr = lfs.attributes(file)
        print(file, attr.mode, attr.size)
    end
end

-- Create directory
lfs.mkdir("new_folder")

-- File attributes
local attr = lfs.attributes("file.txt")
print(attr.size, attr.modification)
```

### Argument Parsing (argparse)

```lua
local argparse = require("argparse")

local parser = argparse("myapp", "My application")
parser:argument("input", "Input file")
parser:option("-o --output", "Output file", "out.txt")
parser:flag("-v --verbose", "Verbose mode")
parser:option("-n --count", "Number of items"):convert(tonumber):default(10)

local args = parser:parse()
print(args.input)
print(args.output)
print(args.verbose)
print(args.count)
```

### Testing (busted)

```bash
luarocks install busted
```

```lua
-- spec/mymodule_spec.lua
describe("MyModule", function()
    local mymodule = require("mymodule")
    
    it("should add numbers", function()
        assert.equals(4, mymodule.add(2, 2))
    end)
    
    it("should handle errors", function()
        assert.has_error(function()
            mymodule.divide(1, 0)
        end)
    end)
end)
```

```bash
busted spec/
```

---

## Creating a Rockspec

A rockspec defines your package metadata and build instructions.

### Basic Rockspec

```lua
-- mypackage-1.0.0-1.rockspec
package = "mypackage"
version = "1.0.0-1"

source = {
    url = "git://github.com/username/mypackage.git",
    tag = "v1.0.0",
}

description = {
    summary = "A brief description",
    detailed = [[
        A more detailed description of what
        the package does.
    ]],
    homepage = "https://github.com/username/mypackage",
    license = "MIT",
}

dependencies = {
    "lua >= 5.1",
    "dkjson >= 2.5",
    "luafilesystem >= 1.8",
}

build = {
    type = "builtin",
    modules = {
        mypackage = "src/mypackage.lua",
        ["mypackage.utils"] = "src/utils.lua",
        ["mypackage.http"] = "src/http.lua",
    },
    copy_directories = {"doc"},
}
```

### Rockspec with C Modules

```lua
-- mylib-1.0.0-1.rockspec
package = "mylib"
version = "1.0.0-1"

source = {
    url = "git://github.com/username/mylib.git",
}

dependencies = {
    "lua >= 5.1",
}

build = {
    type = "builtin",
    modules = {
        mylib = {
            sources = {"src/mylib.c"},
            libraries = {"m"},  -- link with libm
            incdirs = {"include"},
        },
    },
}
```

### Development Rockspec

```lua
-- mypackage-dev-1.rockspec
package = "mypackage"
version = "dev-1"

source = {
    url = "git://github.com/username/mypackage.git",
    branch = "main",
}

description = {
    summary = "Development version",
    license = "MIT",
}

dependencies = {
    "lua >= 5.4",
}

build = {
    type = "builtin",
    modules = {
        mypackage = "src/mypackage.lua",
    },
}
```

---

## Project Structure

### Recommended Layout

```
myproject/
├── myproject-1.0.0-1.rockspec
├── README.md
├── LICENSE
├── src/
│   ├── myproject/
│   │   ├── init.lua
│   │   ├── core.lua
│   │   └── utils.lua
│   └── myproject.lua
├── spec/
│   ├── core_spec.lua
│   └── utils_spec.lua
├── doc/
│   └── manual.md
└── examples/
    └── basic.lua
```

### Main Module (src/myproject.lua)

```lua
-- Re-export from package
return require("myproject.init")
```

### Init Module (src/myproject/init.lua)

```lua
local M = {}

M.VERSION = "1.0.0"

M.core = require("myproject.core")
M.utils = require("myproject.utils")

-- Re-export common functions
M.process = M.core.process
M.validate = M.core.validate

return M
```

---

## Local Development

### Installing from Local Rockspec

```bash
# Install in development mode (creates symlink)
luarocks make --local

# Or install normally from rockspec
luarocks build myproject-dev-1.rockspec --local
```

### Development Script

```lua
#!/usr/bin/env lua
-- dev.lua - Development helper

local function run_tests()
    os.execute("busted spec/")
end

local function lint()
    os.execute("luacheck src/ spec/")
end

local function build()
    os.execute("luarocks make --local")
end

local function clean()
    os.execute("rm -rf .luarocks")
end

local commands = {
    test = run_tests,
    lint = lint,
    build = build,
    clean = clean,
}

local cmd = arg[1] or "test"
if commands[cmd] then
    commands[cmd]()
else
    print("Unknown command:", cmd)
    print("Available: test, lint, build, clean")
    os.exit(1)
end
```

---

## Publishing to LuaRocks

### Create Account

1. Go to https://luarocks.org
2. Create an account
3. Get API key from settings

### Upload Package

```bash
# Login
luarocks upload --api-key=<your-key> mypackage-1.0.0-1.rockspec

# Or save API key
echo "api_key = 'your-key'" > ~/.luarocks/upload_config.lua
luarocks upload mypackage-1.0.0-1.rockspec
```

### Versioning

Follow semantic versioning:

```
package-MAJOR.MINOR.PATCH-REVISION.rockspec

Examples:
mypackage-1.0.0-1.rockspec  -- Initial release
mypackage-1.0.1-1.rockspec  -- Bug fix
mypackage-1.1.0-1.rockspec  -- New feature
mypackage-2.0.0-1.rockspec  -- Breaking change
mypackage-1.0.0-2.rockspec  -- Rockspec fix (same code)
```

---

## Real-World Problem: CLI Tool Project

**Problem:** Set up a complete CLI tool project with proper structure.

```lua
-- cli-tool-1.0.0-1.rockspec
package = "cli-tool"
version = "1.0.0-1"

source = {
    url = "git://github.com/username/cli-tool.git",
    tag = "v1.0.0",
}

description = {
    summary = "A powerful CLI tool for data processing",
    detailed = [[
        CLI Tool provides commands for processing JSON and CSV data,
        with filtering, transformation, and export capabilities.
    ]],
    homepage = "https://github.com/username/cli-tool",
    license = "MIT",
    maintainer = "Your Name <your@email.com>",
}

dependencies = {
    "lua >= 5.4",
    "argparse >= 0.7",
    "dkjson >= 2.5",
    "luafilesystem >= 1.8",
    "inspect >= 3.1",
}

build = {
    type = "builtin",
    modules = {
        ["cli_tool"] = "src/cli_tool/init.lua",
        ["cli_tool.commands"] = "src/cli_tool/commands.lua",
        ["cli_tool.parsers"] = "src/cli_tool/parsers.lua",
        ["cli_tool.formatters"] = "src/cli_tool/formatters.lua",
        ["cli_tool.utils"] = "src/cli_tool/utils.lua",
    },
    install = {
        bin = {
            ["cli-tool"] = "bin/cli-tool",
        },
    },
}
```

### Executable Script (bin/cli-tool)

```lua
#!/usr/bin/env lua
-- bin/cli-tool

local argparse = require("argparse")
local cli_tool = require("cli_tool")

local parser = argparse()
    :name("cli-tool")
    :description("A powerful CLI tool for data processing")
    :epilog("For more info, visit https://github.com/username/cli-tool")
    :add_complete()

parser:flag("-v --version")
    :description("Print version and exit")
    :action(function()
        print("cli-tool version " .. cli_tool.VERSION)
        os.exit(0)
    end)

-- Parse command
local parse_cmd = parser:command("parse")
    :description("Parse data files")
    
parse_cmd:argument("input")
    :description("Input file")
    
parse_cmd:option("-f --format")
    :description("Input format (json, csv)")
    :default("json")
    
parse_cmd:option("-o --output")
    :description("Output file (default: stdout)")

-- Transform command
local transform_cmd = parser:command("transform")
    :description("Transform data")
    
transform_cmd:argument("input")
    :description("Input file")
    
transform_cmd:option("-q --query")
    :description("JQ-like query")
    :default(".")

transform_cmd:option("-o --output")
    :description("Output file")

-- Main
local args = parser:parse()

if args.parse then
    cli_tool.commands.parse(args)
elseif args.transform then
    cli_tool.commands.transform(args)
end
```

### Main Module (src/cli_tool/init.lua)

```lua
local M = {}

M.VERSION = "1.0.0"

M.commands = require("cli_tool.commands")
M.parsers = require("cli_tool.parsers")
M.formatters = require("cli_tool.formatters")
M.utils = require("cli_tool.utils")

return M
```

### Commands Module (src/cli_tool/commands.lua)

```lua
local M = {}

local parsers = require("cli_tool.parsers")
local formatters = require("cli_tool.formatters")
local utils = require("cli_tool.utils")

function M.parse(args)
    local content, err = utils.read_file(args.input)
    if not content then
        io.stderr:write("Error: " .. err .. "\n")
        os.exit(1)
    end
    
    local data
    if args.format == "json" then
        data, err = parsers.parse_json(content)
    elseif args.format == "csv" then
        data, err = parsers.parse_csv(content)
    else
        io.stderr:write("Unknown format: " .. args.format .. "\n")
        os.exit(1)
    end
    
    if not data then
        io.stderr:write("Parse error: " .. err .. "\n")
        os.exit(1)
    end
    
    local output = formatters.to_json(data, {indent = true})
    
    if args.output then
        utils.write_file(args.output, output)
    else
        print(output)
    end
end

function M.transform(args)
    local content, err = utils.read_file(args.input)
    if not content then
        io.stderr:write("Error: " .. err .. "\n")
        os.exit(1)
    end
    
    local data, err = parsers.parse_json(content)
    if not data then
        io.stderr:write("Parse error: " .. err .. "\n")
        os.exit(1)
    end
    
    local result = utils.query(data, args.query)
    local output = formatters.to_json(result, {indent = true})
    
    if args.output then
        utils.write_file(args.output, output)
    else
        print(output)
    end
end

return M
```

### Test Spec (spec/commands_spec.lua)

```lua
describe("Commands", function()
    local commands = require("cli_tool.commands")
    local utils = require("cli_tool.utils")
    
    describe("parse", function()
        it("should parse JSON files", function()
            -- Create temp file
            local path = os.tmpname()
            utils.write_file(path, '{"name": "test"}')
            
            -- Capture output
            local old_print = print
            local output = {}
            print = function(s) output[#output + 1] = s end
            
            commands.parse({
                input = path,
                format = "json",
            })
            
            print = old_print
            os.remove(path)
            
            assert.is_true(#output > 0)
            assert.matches("test", output[1])
        end)
    end)
end)
```

---

## Practice Exercises

### Exercise 1: Create a Rockspec
Create a rockspec for a utility library with:
- At least 3 modules
- 2 dependencies
- Proper metadata

### Exercise 2: Local Development
Set up a project with:
- Development rockspec
- Test suite
- Makefile for common tasks

### Exercise 3: Dependency Injection
Create a module that allows swapping dependencies:

```lua
local mymodule = require("mymodule")
mymodule.set_json(require("cjson"))  -- Use faster JSON lib
mymodule.set_http(require("lua-resty-http"))  -- Different HTTP
```

---

## Key Takeaways

1. **LuaRocks manages packages** - Install, update, remove dependencies
2. **Rockspec defines metadata** - Version, dependencies, build instructions
3. **Use local installs for development** - `--local` flag
4. **Structure projects properly** - src/, spec/, doc/, bin/
5. **Semantic versioning matters** - MAJOR.MINOR.PATCH-REVISION
6. **Test before publishing** - Use busted and luacheck

---

## Module Complete!

You've completed Module 3: Modules & Code Organization!

**What you learned:**
- Lua's module system and require()
- OOP patterns with metatables
- LuaRocks and dependency management
- Project structure best practices

**Next Module:**
[Module 4: String Processing & Pattern Matching](../module4/lesson-4.1-string-manipulation.md)

You'll learn powerful text processing techniques using Lua's pattern matching.
