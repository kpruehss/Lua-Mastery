# Lesson 5.3: Process Execution & Pipes

**Duration:** 45 minutes  
**Prerequisites:** Lessons 5.1, 5.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Execute external commands
2. Capture command output
3. Pipe data between processes
4. Handle process errors and exit codes

---

## os.execute

Run commands and get exit status:

```lua
-- Simple execution
os.execute("echo 'Hello, World!'")

-- Check exit status
local exit_code = os.execute("ls -la")
print("Exit code:", exit_code)

-- Lua 5.2+ returns: ok, reason, code
local ok, reason, code = os.execute("some_command")
if not ok then
    if reason == "exit" then
        print("Exited with code:", code)
    elseif reason == "signal" then
        print("Killed by signal:", code)
    end
end

-- Conditional execution
if os.execute("which git > /dev/null 2>&1") then
    print("Git is installed")
else
    print("Git is not installed")
end
```

---

## io.popen - Capturing Output

```lua
-- Capture command output
local handle = io.popen("ls -la")
local output = handle:read("*a")
handle:close()
print(output)

-- Read line by line
local handle = io.popen("ps aux")
for line in handle:lines() do
    if line:match("lua") then
        print(line)
    end
end
handle:close()

-- Helper function
local function capture(cmd)
    local handle = io.popen(cmd)
    if not handle then return nil end
    local result = handle:read("*a")
    local success, reason, code = handle:close()
    return result, success, code
end

local output, ok, code = capture("git status")
if ok then
    print(output)
else
    print("Command failed with code:", code)
end
```

---

## Writing to Process stdin

```lua
-- Write to command's stdin
local handle = io.popen("sort", "w")
handle:write("banana\n")
handle:write("apple\n")
handle:write("cherry\n")
handle:close()
-- Output: apple, banana, cherry (sorted)

-- Pipe data through a command
local function pipe_through(cmd, input)
    local handle = io.popen(cmd, "w")
    if not handle then return nil end
    handle:write(input)
    return handle:close()
end

pipe_through("mail -s 'Subject' user@example.com", "Email body here")
```

---

## Process Wrapper

```lua
local Process = {}

function Process.run(cmd, opts)
    opts = opts or {}
    
    local result = {
        stdout = nil,
        stderr = nil,
        exit_code = nil,
        success = false,
    }
    
    -- Create temp file for stderr if needed
    local stderr_file = os.tmpname()
    local full_cmd = cmd .. " 2>" .. stderr_file
    
    -- Execute and capture stdout
    local handle = io.popen(full_cmd)
    if handle then
        result.stdout = handle:read("*a")
        local ok, reason, code = handle:close()
        result.success = ok
        result.exit_code = code or 0
    end
    
    -- Read stderr
    local stderr_handle = io.open(stderr_file, "r")
    if stderr_handle then
        result.stderr = stderr_handle:read("*a")
        stderr_handle:close()
    end
    os.remove(stderr_file)
    
    -- Trim output
    if result.stdout then
        result.stdout = result.stdout:gsub("%s+$", "")
    end
    if result.stderr then
        result.stderr = result.stderr:gsub("%s+$", "")
    end
    
    return result
end

function Process.check_output(cmd)
    local result = Process.run(cmd)
    if not result.success then
        error(string.format("Command failed: %s\n%s", cmd, result.stderr or ""))
    end
    return result.stdout
end

function Process.call(cmd)
    local result = Process.run(cmd)
    return result.exit_code
end

-- Usage
local result = Process.run("git status")
if result.success then
    print(result.stdout)
else
    print("Error:", result.stderr)
end

-- Or with check (raises on error)
local output = Process.check_output("git branch --show-current")
print("Current branch:", output)
```

---

## Command Builder

```lua
local Command = {}
Command.__index = Command

function Command.new(program)
    return setmetatable({
        program = program,
        args = {},
        env = {},
        cwd = nil,
        stdin_data = nil,
    }, Command)
end

function Command:arg(...)
    for _, a in ipairs({...}) do
        self.args[#self.args + 1] = a
    end
    return self
end

function Command:args(list)
    for _, a in ipairs(list) do
        self.args[#self.args + 1] = a
    end
    return self
end

function Command:env_var(key, value)
    self.env[key] = value
    return self
end

function Command:stdin(data)
    self.stdin_data = data
    return self
end

function Command:current_dir(dir)
    self.cwd = dir
    return self
end

function Command:build()
    local parts = {}
    
    -- Environment variables
    for k, v in pairs(self.env) do
        parts[#parts + 1] = string.format("%s=%q", k, v)
    end
    
    -- Change directory if needed
    if self.cwd then
        parts[#parts + 1] = string.format("cd %q &&", self.cwd)
    end
    
    -- Program and arguments
    parts[#parts + 1] = self.program
    for _, arg in ipairs(self.args) do
        -- Quote arguments with spaces
        if arg:match("%s") then
            parts[#parts + 1] = string.format("%q", arg)
        else
            parts[#parts + 1] = arg
        end
    end
    
    return table.concat(parts, " ")
end

function Command:run()
    local cmd = self:build()
    
    if self.stdin_data then
        local handle = io.popen(cmd, "w")
        handle:write(self.stdin_data)
        return handle:close()
    else
        return Process.run(cmd)
    end
end

-- Usage
local result = Command.new("git")
    :arg("commit")
    :arg("-m", "Initial commit")
    :current_dir("/path/to/repo")
    :run()

local result = Command.new("docker")
    :args({"run", "-it", "--rm"})
    :arg("-v", "/host:/container")
    :arg("ubuntu:latest")
    :arg("bash")
    :build()
print(result)
-- docker run -it --rm -v /host:/container ubuntu:latest bash
```

---

## Pipeline Pattern

```lua
local Pipeline = {}

function Pipeline.new()
    return setmetatable({
        commands = {},
    }, {__index = Pipeline})
end

function Pipeline:pipe(cmd)
    self.commands[#self.commands + 1] = cmd
    return self
end

function Pipeline:run()
    local cmd = table.concat(self.commands, " | ")
    return Process.run(cmd)
end

-- Usage
local result = Pipeline.new()
    :pipe("cat /var/log/syslog")
    :pipe("grep error")
    :pipe("head -20")
    :run()

print(result.stdout)
```

---

## Real-World Example: Git Wrapper

```lua
local Git = {}

function Git.new(repo_path)
    return setmetatable({
        path = repo_path,
    }, {__index = Git})
end

function Git:cmd(...)
    local args = {...}
    local cmd = "git -C " .. self.path .. " " .. table.concat(args, " ")
    return Process.run(cmd)
end

function Git:status()
    local result = self:cmd("status", "--porcelain")
    if not result.success then
        return nil, result.stderr
    end
    
    local files = {
        modified = {},
        added = {},
        deleted = {},
        untracked = {},
    }
    
    for line in result.stdout:gmatch("[^\n]+") do
        local status, file = line:match("^(..)%s+(.+)$")
        if status then
            status = status:gsub("%s", "")
            if status == "M" then
                files.modified[#files.modified + 1] = file
            elseif status == "A" then
                files.added[#files.added + 1] = file
            elseif status == "D" then
                files.deleted[#files.deleted + 1] = file
            elseif status == "??" then
                files.untracked[#files.untracked + 1] = file
            end
        end
    end
    
    return files
end

function Git:branch()
    local result = self:cmd("branch", "--show-current")
    if result.success then
        return result.stdout
    end
    return nil
end

function Git:commit(message)
    return self:cmd("commit", "-m", string.format("%q", message))
end

function Git:add(...)
    local files = {...}
    if #files == 0 then
        return self:cmd("add", "-A")
    end
    return self:cmd("add", table.concat(files, " "))
end

function Git:log(count)
    count = count or 10
    local result = self:cmd("log", "--oneline", "-n", count)
    if not result.success then
        return nil, result.stderr
    end
    
    local commits = {}
    for line in result.stdout:gmatch("[^\n]+") do
        local hash, message = line:match("^(%w+)%s+(.+)$")
        if hash then
            commits[#commits + 1] = {hash = hash, message = message}
        end
    end
    
    return commits
end

function Git:diff(file)
    if file then
        return self:cmd("diff", file)
    end
    return self:cmd("diff")
end

-- Usage
local repo = Git.new("/path/to/repo")

local branch = repo:branch()
print("On branch:", branch)

local status = repo:status()
print("Modified files:", #status.modified)
print("Untracked files:", #status.untracked)

local commits = repo:log(5)
for _, commit in ipairs(commits) do
    print(commit.hash, commit.message)
end
```

---

## Practice Exercises

### Exercise 1: Process Monitor
Create a process monitor that tracks resource usage:

```lua
local monitor = ProcessMonitor.new()
monitor:watch("nginx", function(stats)
    print(string.format("CPU: %.1f%%, MEM: %.1f%%", stats.cpu, stats.mem))
end)
monitor:start()
```

### Exercise 2: Shell Script Runner
Execute shell scripts with variable substitution:

```lua
local script = ShellScript.new([[
    echo "Hello, ${NAME}!"
    echo "Working in ${PWD}"
]])
script:set("NAME", "World")
script:run()
```

### Exercise 3: Parallel Command Executor
Run multiple commands in parallel:

```lua
local results = parallel_run({
    "curl http://api1.example.com",
    "curl http://api2.example.com",
    "curl http://api3.example.com",
}, {max_concurrent = 2})
```

---

## Key Takeaways

1. **os.execute for simple commands** - When you don't need output
2. **io.popen for capturing output** - Read stdout line by line or all at once
3. **Handle stderr separately** - Redirect to temp file if needed
4. **Check exit codes** - Commands can fail silently
5. **Quote arguments properly** - Prevent shell injection
6. **Build command wrappers** - Cleaner than string concatenation

---

## Module Complete!

You've completed Module 5: File I/O & System Interaction!

**Next Module:** [Module 6: Building CLI Tools](../module6/lesson-6.1-argument-parsing.md)
