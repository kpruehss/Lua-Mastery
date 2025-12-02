# Lesson 10.1: Coroutines & Async Patterns

**Duration:** 75 minutes  
**Prerequisites:** Module 9

---

## Learning Objectives

By the end of this lesson, you will:

1. Understand coroutine fundamentals
2. Create and manage coroutines
3. Implement producer-consumer patterns
4. Build async/await abstractions
5. Create cooperative schedulers

---

## What Are Coroutines?

Coroutines are **collaborative** (non-preemptive) threads:

- They yield control voluntarily
- Only one coroutine runs at a time
- State is preserved between yields
- Much lighter than OS threads

```lua
-- Create a coroutine
local co = coroutine.create(function()
    print("Hello from coroutine!")
end)

print(type(co))  -- "thread"
print(coroutine.status(co))  -- "suspended"

-- Run it
coroutine.resume(co)  -- prints: Hello from coroutine!
print(coroutine.status(co))  -- "dead"
```

---

## Coroutine Lifecycle

### States

| State | Description |
|-------|-------------|
| suspended | Created but not started, or yielded |
| running | Currently executing |
| normal | Resumed another coroutine |
| dead | Finished execution |

### Basic Operations

```lua
-- Create
local co = coroutine.create(function(x)
    print("Received:", x)
    local y = coroutine.yield(x * 2)
    print("Received after yield:", y)
    return x + y
end)

-- Resume with argument
local ok, result = coroutine.resume(co, 10)
print(ok, result)  -- true, 20 (yielded value)

-- Resume again
ok, result = coroutine.resume(co, 5)
print(ok, result)  -- true, 15 (return value)

-- Status is now dead
print(coroutine.status(co))  -- "dead"

-- Resuming dead coroutine
ok, result = coroutine.resume(co)
print(ok, result)  -- false, "cannot resume dead coroutine"
```

---

## Yield and Resume Communication

```lua
local co = coroutine.create(function()
    local sum = 0
    while true do
        local value = coroutine.yield(sum)
        if value == nil then break end
        sum = sum + value
    end
    return sum
end)

-- First resume starts the coroutine
coroutine.resume(co)

-- Subsequent resumes pass values
coroutine.resume(co, 10)  -- sum = 10
coroutine.resume(co, 20)  -- sum = 30
coroutine.resume(co, 30)  -- sum = 60

-- Get final result
local ok, final = coroutine.resume(co, nil)
print(final)  -- 60
```

---

## Coroutine Wrap

`coroutine.wrap` creates a function that resumes automatically:

```lua
-- Using create/resume
local co = coroutine.create(function()
    for i = 1, 3 do
        coroutine.yield(i)
    end
end)

print(coroutine.resume(co))  -- true, 1
print(coroutine.resume(co))  -- true, 2
print(coroutine.resume(co))  -- true, 3

-- Using wrap (cleaner)
local iterator = coroutine.wrap(function()
    for i = 1, 3 do
        coroutine.yield(i)
    end
end)

print(iterator())  -- 1
print(iterator())  -- 2
print(iterator())  -- 3
print(iterator())  -- nil (or error if no return)
```

---

## Iterators with Coroutines

### Generator Pattern

```lua
local function range(start, stop, step)
    step = step or 1
    return coroutine.wrap(function()
        for i = start, stop, step do
            coroutine.yield(i)
        end
    end)
end

for n in range(1, 10, 2) do
    print(n)  -- 1, 3, 5, 7, 9
end
```

### Tree Traversal

```lua
local function tree_iterator(tree)
    return coroutine.wrap(function()
        local function traverse(node)
            if node == nil then return end
            traverse(node.left)
            coroutine.yield(node.value)
            traverse(node.right)
        end
        traverse(tree)
    end)
end

local tree = {
    value = 5,
    left = {value = 3, left = {value = 1}, right = {value = 4}},
    right = {value = 7, left = {value = 6}, right = {value = 9}},
}

for value in tree_iterator(tree) do
    print(value)  -- 1, 3, 4, 5, 6, 7, 9 (in-order)
end
```

### Permutations Generator

```lua
local function permutations(arr)
    return coroutine.wrap(function()
        local function permute(a, n)
            n = n or #a
            if n == 1 then
                coroutine.yield(a)
            else
                for i = 1, n do
                    a[i], a[n] = a[n], a[i]
                    permute(a, n - 1)
                    a[i], a[n] = a[n], a[i]
                end
            end
        end
        
        -- Work on a copy
        local copy = {}
        for i, v in ipairs(arr) do copy[i] = v end
        permute(copy)
    end)
end

for perm in permutations({1, 2, 3}) do
    print(table.concat(perm, ", "))
end
```

---

## Producer-Consumer Pattern

```lua
local function producer()
    return coroutine.create(function()
        for i = 1, 10 do
            print("Producing:", i)
            coroutine.yield(i)
        end
    end)
end

local function consumer(prod)
    while true do
        local ok, value = coroutine.resume(prod)
        if not ok or value == nil then
            break
        end
        print("Consuming:", value)
    end
end

local prod = producer()
consumer(prod)
```

### Filtered Pipeline

```lua
local function numbers(n)
    return coroutine.wrap(function()
        for i = 1, n do
            coroutine.yield(i)
        end
    end)
end

local function filter(input, predicate)
    return coroutine.wrap(function()
        for value in input do
            if predicate(value) then
                coroutine.yield(value)
            end
        end
    end)
end

local function map(input, transform)
    return coroutine.wrap(function()
        for value in input do
            coroutine.yield(transform(value))
        end
    end)
end

-- Pipeline: numbers -> filter evens -> square
local pipeline = map(
    filter(numbers(10), function(n) return n % 2 == 0 end),
    function(n) return n * n end
)

for value in pipeline do
    print(value)  -- 4, 16, 36, 64, 100
end
```

---

## Async/Await Pattern

```lua
local Async = {}

-- Create an async function
function Async.async(fn)
    return function(...)
        local co = coroutine.create(fn)
        local args = {...}
        
        local function step(...)
            local ok, result = coroutine.resume(co, ...)
            if not ok then
                error(result)
            end
            
            if coroutine.status(co) == "dead" then
                return result
            end
            
            -- result is a "promise" (callback function)
            if type(result) == "function" then
                result(step)
            else
                step(result)
            end
        end
        
        return step(table.unpack(args))
    end
end

-- Await a promise
function Async.await(promise)
    return coroutine.yield(promise)
end

-- Create a promise that resolves after delay
function Async.delay(seconds)
    return function(callback)
        -- In real code, this would use an event loop
        os.execute("sleep " .. seconds)
        callback()
    end
end

-- Simulated async HTTP request
function Async.fetch(url)
    return function(callback)
        -- Simulate network delay
        os.execute("sleep 0.5")
        callback({
            status = 200,
            body = "Response from " .. url,
        })
    end
end

-- Usage
local main = Async.async(function()
    print("Starting...")
    
    Async.await(Async.delay(1))
    print("After 1 second")
    
    local response = Async.await(Async.fetch("http://example.com"))
    print("Got response:", response.body)
    
    print("Done!")
end)

main()
```

---

## Cooperative Scheduler

```lua
local Scheduler = {}
Scheduler.__index = Scheduler

function Scheduler.new()
    return setmetatable({
        tasks = {},
        current = nil,
    }, Scheduler)
end

function Scheduler:spawn(fn, ...)
    local task = {
        co = coroutine.create(fn),
        args = {...},
        status = "ready",
    }
    table.insert(self.tasks, task)
    return task
end

function Scheduler:yield()
    coroutine.yield()
end

function Scheduler:sleep(seconds)
    local task = self.current
    task.wake_time = os.clock() + seconds
    task.status = "sleeping"
    coroutine.yield()
end

function Scheduler:run()
    while #self.tasks > 0 do
        local now = os.clock()
        local ran_any = false
        
        for i = #self.tasks, 1, -1 do
            local task = self.tasks[i]
            
            -- Check if task can run
            local can_run = task.status == "ready" or
                (task.status == "sleeping" and now >= task.wake_time)
            
            if can_run then
                task.status = "running"
                self.current = task
                
                local ok, err
                if task.args then
                    ok, err = coroutine.resume(task.co, table.unpack(task.args))
                    task.args = nil
                else
                    ok, err = coroutine.resume(task.co)
                end
                
                if not ok then
                    print("Task error:", err)
                    table.remove(self.tasks, i)
                elseif coroutine.status(task.co) == "dead" then
                    table.remove(self.tasks, i)
                else
                    if task.status == "running" then
                        task.status = "ready"
                    end
                end
                
                ran_any = true
            end
        end
        
        if not ran_any then
            -- All tasks sleeping, wait a bit
            os.execute("sleep 0.01")
        end
    end
end

-- Usage
local scheduler = Scheduler.new()

scheduler:spawn(function()
    for i = 1, 5 do
        print("Task A:", i)
        scheduler:yield()
    end
end)

scheduler:spawn(function()
    for i = 1, 3 do
        print("Task B:", i)
        scheduler:sleep(0.1)
    end
end)

scheduler:spawn(function()
    for i = 1, 4 do
        print("Task C:", i)
        scheduler:yield()
    end
end)

scheduler:run()
```

---

## Real-World Example: Event-Driven Server

```lua
local socket = require("socket")

local Server = {}
Server.__index = Server

function Server.new(port)
    local self = setmetatable({
        port = port,
        handlers = {},
        tasks = {},
    }, Server)
    return self
end

function Server:on(event, handler)
    self.handlers[event] = handler
end

function Server:emit(event, ...)
    local handler = self.handlers[event]
    if handler then
        -- Spawn handler as coroutine
        local co = coroutine.create(handler)
        table.insert(self.tasks, {
            co = co,
            args = {...},
        })
    end
end

function Server:process_tasks()
    for i = #self.tasks, 1, -1 do
        local task = self.tasks[i]
        
        local ok, err
        if task.args then
            ok, err = coroutine.resume(task.co, table.unpack(task.args))
            task.args = nil
        else
            ok, err = coroutine.resume(task.co)
        end
        
        if not ok then
            print("Handler error:", err)
        end
        
        if coroutine.status(task.co) == "dead" then
            table.remove(self.tasks, i)
        end
    end
end

function Server:start()
    local server = socket.tcp()
    server:setoption("reuseaddr", true)
    server:bind("*", self.port)
    server:listen(32)
    server:settimeout(0)
    
    print("Server listening on port", self.port)
    self:emit("start")
    
    local clients = {}
    
    while true do
        -- Accept new connections
        local client = server:accept()
        if client then
            client:settimeout(0)
            clients[client] = true
            self:emit("connection", client)
        end
        
        -- Check for data on clients
        for client in pairs(clients) do
            local data, err = client:receive("*l")
            if data then
                self:emit("data", client, data)
            elseif err == "closed" then
                clients[client] = nil
                self:emit("disconnect", client)
                client:close()
            end
        end
        
        -- Process coroutine tasks
        self:process_tasks()
        
        socket.sleep(0.01)
    end
end

-- Usage
local server = Server.new(8080)

server:on("start", function()
    print("Server started!")
end)

server:on("connection", function(client)
    local ip, port = client:getpeername()
    print(string.format("Client connected: %s:%d", ip, port))
    client:send("Welcome!\n")
end)

server:on("data", function(client, data)
    print("Received:", data)
    -- Can yield here for async operations
    client:send("Echo: " .. data .. "\n")
end)

server:on("disconnect", function(client)
    print("Client disconnected")
end)

server:start()
```

---

## Practice Exercises

### Exercise 1: Fibonacci Generator
Create a coroutine that generates Fibonacci numbers:

```lua
for n in fibonacci() do
    if n > 1000 then break end
    print(n)
end
```

### Exercise 2: Rate Limiter
Implement a rate limiter using coroutines:

```lua
local limiter = RateLimiter.new(5, 1)  -- 5 requests per second
for i = 1, 20 do
    limiter:acquire()  -- yields if rate exceeded
    print("Request", i)
end
```

### Exercise 3: Promise.all
Implement Promise.all that waits for multiple async operations:

```lua
local results = Async.all({
    Async.fetch("http://api1.example.com"),
    Async.fetch("http://api2.example.com"),
    Async.fetch("http://api3.example.com"),
})
```

---

## Key Takeaways

1. **Coroutines are cooperative** - They yield voluntarily
2. **Lightweight** - Much cheaper than OS threads
3. **Perfect for generators** - Lazy iteration patterns
4. **Enable async patterns** - Without callback hell
5. **State preserved** - Local variables survive yields
6. **One at a time** - No need for locks/synchronization

---

## Next Lesson

[Lesson 10.2: Performance Optimization](lesson-10.2-performance.md)

Next, you'll learn to profile and optimize Lua code for maximum performance.
