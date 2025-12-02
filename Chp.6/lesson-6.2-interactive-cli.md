# Lesson 6.2: Interactive CLI Applications

**Duration:** 45 minutes  
**Prerequisites:** Lesson 6.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Handle user input and prompts
2. Build interactive menus
3. Create progress indicators
4. Implement REPL interfaces

---

## User Input Functions

```lua
-- Basic prompt
local function prompt(message)
    io.write(message)
    io.flush()
    return io.read("*l")
end

-- Prompt with default value
local function prompt_default(message, default)
    local display = default and string.format("%s [%s]: ", message, default)
                              or message .. ": "
    local input = prompt(display)
    if input == "" then
        return default
    end
    return input
end

-- Yes/No confirmation
local function confirm(message, default)
    local suffix = default and " [Y/n]: " or " [y/N]: "
    local input = prompt(message .. suffix):lower()
    
    if input == "" then
        return default
    end
    return input == "y" or input == "yes"
end

-- Password input (no echo - requires stty on Unix)
local function prompt_password(message)
    io.write(message)
    io.flush()
    os.execute("stty -echo")
    local password = io.read("*l")
    os.execute("stty echo")
    io.write("\n")
    return password
end

-- Validated input
local function prompt_validated(message, validator, error_msg)
    while true do
        local input = prompt(message)
        local valid, err = validator(input)
        if valid then
            return input
        end
        print(err or error_msg or "Invalid input, try again")
    end
end

-- Usage
local name = prompt_default("Enter name", "Anonymous")
local proceed = confirm("Continue?", true)
local email = prompt_validated("Email: ", function(s)
    if s:match("^[^@]+@[^@]+%.[^@]+$") then
        return true
    end
    return false, "Invalid email format"
end)
```

---

## Menu System

```lua
local Menu = {}
Menu.__index = Menu

function Menu.new(title)
    return setmetatable({
        title = title,
        items = {},
    }, Menu)
end

function Menu:add(key, label, action)
    self.items[#self.items + 1] = {
        key = key,
        label = label,
        action = action,
    }
    return self
end

function Menu:separator()
    self.items[#self.items + 1] = {separator = true}
    return self
end

function Menu:display()
    print("\n" .. string.rep("=", 40))
    print(self.title)
    print(string.rep("=", 40))
    
    for _, item in ipairs(self.items) do
        if item.separator then
            print(string.rep("-", 40))
        else
            print(string.format("  [%s] %s", item.key, item.label))
        end
    end
    
    print(string.rep("=", 40))
end

function Menu:prompt()
    return prompt("Choice: ")
end

function Menu:handle(choice)
    for _, item in ipairs(self.items) do
        if item.key == choice then
            if item.action then
                return item.action()
            end
            return true
        end
    end
    print("Invalid choice")
    return nil
end

function Menu:run()
    while true do
        self:display()
        local choice = self:prompt()
        
        if choice == "q" or choice == "quit" then
            return
        end
        
        self:handle(choice)
    end
end

-- Usage
local menu = Menu.new("Main Menu")
    :add("1", "List files", function()
        os.execute("ls -la")
    end)
    :add("2", "Show date", function()
        print(os.date())
    end)
    :separator()
    :add("h", "Help", function()
        print("This is a demo menu")
    end)
    :add("q", "Quit")

menu:run()
```

---

## Progress Indicators

```lua
-- Simple progress bar
local function progress_bar(current, total, width)
    width = width or 40
    local percent = current / total
    local filled = math.floor(percent * width)
    local empty = width - filled
    
    local bar = string.rep("█", filled) .. string.rep("░", empty)
    io.write(string.format("\r[%s] %3d%% (%d/%d)", 
        bar, math.floor(percent * 100), current, total))
    io.flush()
    
    if current >= total then
        io.write("\n")
    end
end

-- Spinner
local function spinner()
    local frames = {"⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"}
    local i = 0
    
    return function(message)
        i = (i % #frames) + 1
        io.write(string.format("\r%s %s", frames[i], message or ""))
        io.flush()
    end
end

-- Usage
local spin = spinner()
for i = 1, 50 do
    spin("Loading...")
    os.execute("sleep 0.1")
end
print("\rDone!          ")

-- Progress tracker
local Progress = {}

function Progress.new(total, opts)
    opts = opts or {}
    return {
        total = total,
        current = 0,
        start_time = os.clock(),
        width = opts.width or 40,
        show_eta = opts.show_eta ~= false,
    }
end

function Progress:update(current)
    self.current = current or (self.current + 1)
    
    local percent = self.current / self.total
    local filled = math.floor(percent * self.width)
    local bar = string.rep("█", filled) .. string.rep("░", self.width - filled)
    
    local eta = ""
    if self.show_eta and self.current > 0 then
        local elapsed = os.clock() - self.start_time
        local remaining = (elapsed / self.current) * (self.total - self.current)
        eta = string.format(" ETA: %.0fs", remaining)
    end
    
    io.write(string.format("\r[%s] %3d%% %d/%d%s", 
        bar, math.floor(percent * 100), self.current, self.total, eta))
    io.flush()
end

function Progress:done()
    self:update(self.total)
    io.write("\n")
end
```

---

## REPL (Read-Eval-Print Loop)

```lua
local REPL = {}
REPL.__index = REPL

function REPL.new(opts)
    opts = opts or {}
    return setmetatable({
        prompt = opts.prompt or "> ",
        commands = {},
        history = {},
        context = opts.context or {},
        running = false,
    }, REPL)
end

function REPL:command(name, fn, help)
    self.commands[name] = {
        fn = fn,
        help = help or "No description",
    }
    return self
end

function REPL:builtin_commands()
    self:command("help", function()
        print("Available commands:")
        for name, cmd in pairs(self.commands) do
            print(string.format("  %-15s %s", name, cmd.help))
        end
    end, "Show this help")
    
    self:command("quit", function()
        self.running = false
    end, "Exit the REPL")
    
    self:command("exit", function()
        self.running = false
    end, "Exit the REPL")
    
    self:command("history", function()
        for i, cmd in ipairs(self.history) do
            print(string.format("%3d  %s", i, cmd))
        end
    end, "Show command history")
    
    self:command("clear", function()
        os.execute("clear")
    end, "Clear the screen")
    
    return self
end

function REPL:parse_input(input)
    local parts = {}
    for part in input:gmatch("%S+") do
        parts[#parts + 1] = part
    end
    return parts[1], {table.unpack(parts, 2)}
end

function REPL:execute(input)
    if input == "" then return end
    
    self.history[#self.history + 1] = input
    
    local cmd, args = self:parse_input(input)
    
    if self.commands[cmd] then
        local ok, err = pcall(self.commands[cmd].fn, args, self.context)
        if not ok then
            print("Error: " .. tostring(err))
        end
    else
        -- Try to evaluate as Lua expression
        local chunk, err = load("return " .. input, "=input", "t", self.context)
        if chunk then
            local ok, result = pcall(chunk)
            if ok and result ~= nil then
                print(result)
            elseif not ok then
                print("Error: " .. tostring(result))
            end
        else
            print("Unknown command: " .. cmd)
        end
    end
end

function REPL:run()
    self.running = true
    
    while self.running do
        io.write(self.prompt)
        io.flush()
        
        local input = io.read("*l")
        if not input then
            break
        end
        
        self:execute(input)
    end
end

-- Usage
local repl = REPL.new({prompt = "lua> "})
    :builtin_commands()
    :command("echo", function(args)
        print(table.concat(args, " "))
    end, "Echo arguments")
    :command("add", function(args)
        local sum = 0
        for _, n in ipairs(args) do
            sum = sum + (tonumber(n) or 0)
        end
        print(sum)
    end, "Add numbers")

repl:run()
```

---

## Real-World Example: Interactive Task Manager

```lua
local TaskManager = {}

function TaskManager.new()
    return setmetatable({
        tasks = {},
        next_id = 1,
    }, {__index = TaskManager})
end

function TaskManager:add(description)
    local task = {
        id = self.next_id,
        description = description,
        done = false,
        created = os.date(),
    }
    self.tasks[#self.tasks + 1] = task
    self.next_id = self.next_id + 1
    return task
end

function TaskManager:complete(id)
    for _, task in ipairs(self.tasks) do
        if task.id == id then
            task.done = true
            return true
        end
    end
    return false
end

function TaskManager:delete(id)
    for i, task in ipairs(self.tasks) do
        if task.id == id then
            table.remove(self.tasks, i)
            return true
        end
    end
    return false
end

function TaskManager:list(show_done)
    local count = 0
    for _, task in ipairs(self.tasks) do
        if show_done or not task.done then
            local status = task.done and "✓" or "○"
            print(string.format("[%d] %s %s", task.id, status, task.description))
            count = count + 1
        end
    end
    if count == 0 then
        print("No tasks")
    end
end

function TaskManager:interactive()
    local menu = Menu.new("Task Manager")
        :add("l", "List pending tasks", function()
            self:list(false)
        end)
        :add("a", "List all tasks", function()
            self:list(true)
        end)
        :add("n", "New task", function()
            local desc = prompt("Description: ")
            if desc ~= "" then
                local task = self:add(desc)
                print("Created task #" .. task.id)
            end
        end)
        :add("d", "Mark done", function()
            self:list(false)
            local id = tonumber(prompt("Task ID: "))
            if id and self:complete(id) then
                print("Task completed!")
            else
                print("Task not found")
            end
        end)
        :add("x", "Delete task", function()
            self:list(true)
            local id = tonumber(prompt("Task ID: "))
            if id and confirm("Delete task #" .. id .. "?", false) then
                if self:delete(id) then
                    print("Task deleted")
                else
                    print("Task not found")
                end
            end
        end)
        :separator()
        :add("q", "Quit")
    
    menu:run()
end

-- Run it
local tm = TaskManager.new()
tm:interactive()
```

---

## Practice Exercises

### Exercise 1: Wizard Interface
Create a step-by-step wizard:

```lua
local wizard = Wizard.new("Project Setup")
    :step("name", "Project name:", {required = true})
    :step("version", "Version:", {default = "1.0.0"})
    :step("license", "License:", {choices = {"MIT", "GPL", "Apache"}})
    :confirm()
    :run()
```

### Exercise 2: Table Display
Format and display tabular data:

```lua
print_table(data, {
    columns = {"Name", "Age", "City"},
    widths = {20, 5, 15},
})
```

### Exercise 3: Autocomplete
Implement command autocompletion:

```lua
local input = readline_with_complete("> ", function(partial)
    return get_completions(partial)
end)
```

---

## Key Takeaways

1. **Always flush stdout** - Use io.flush() after io.write()
2. **Handle empty input** - Users press Enter without typing
3. **Provide defaults** - Make common choices easy
4. **Show progress** - Give feedback for long operations
5. **Use carriage return** - `\r` for in-place updates

---

## Next Lesson

[Lesson 6.3: Configuration Management](lesson-6.3-configuration-management.md)
