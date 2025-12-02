# Lesson 8.1: Sockets & Low-Level Networking

**Duration:** 60 minutes  
**Prerequisites:** Module 7

---

## Learning Objectives

By the end of this lesson, you will:

1. Understand TCP and UDP socket fundamentals
2. Create clients and servers with LuaSocket
3. Handle blocking and non-blocking I/O
4. Implement connection multiplexing
5. Build a simple chat server

---

## LuaSocket Installation

```bash
luarocks install luasocket
```

```lua
local socket = require("socket")
print(socket._VERSION)  -- LuaSocket 3.x
```

---

## TCP Sockets

### TCP Client

```lua
local socket = require("socket")

-- Create TCP socket
local tcp = socket.tcp()

-- Connect to server
local success, err = tcp:connect("example.com", 80)
if not success then
    print("Connection failed:", err)
    return
end

-- Send HTTP request
tcp:send("GET / HTTP/1.1\r\n")
tcp:send("Host: example.com\r\n")
tcp:send("Connection: close\r\n")
tcp:send("\r\n")

-- Receive response
local response, err, partial = tcp:receive("*a")
if response then
    print("Received", #response, "bytes")
    print(response:sub(1, 500))
elseif partial then
    print("Partial response:", #partial, "bytes")
end

-- Close connection
tcp:close()
```

### Receive Patterns

```lua
local socket = require("socket")

local tcp = socket.tcp()
tcp:connect("localhost", 8080)

-- Receive exactly n bytes
local data = tcp:receive(1024)

-- Receive until newline (line mode)
local line = tcp:receive("*l")

-- Receive all data until connection closes
local all = tcp:receive("*a")

-- Receive with timeout
tcp:settimeout(5)  -- 5 seconds
local data, err = tcp:receive("*l")
if err == "timeout" then
    print("Operation timed out")
end

tcp:close()
```

### TCP Server

```lua
local socket = require("socket")

-- Create server socket
local server = socket.tcp()

-- Allow address reuse (important for development)
server:setoption("reuseaddr", true)

-- Bind to address and port
local success, err = server:bind("*", 8080)
if not success then
    print("Bind failed:", err)
    return
end

-- Start listening (backlog of 5 connections)
server:listen(5)
print("Server listening on port 8080...")

-- Accept connections
while true do
    local client, err = server:accept()
    if client then
        -- Get client address
        local ip, port = client:getpeername()
        print(string.format("Connection from %s:%d", ip, port))
        
        -- Handle client
        local request = client:receive("*l")
        print("Request:", request)
        
        -- Send response
        client:send("Hello from server!\n")
        
        -- Close client connection
        client:close()
    end
end
```

---

## UDP Sockets

### UDP Client

```lua
local socket = require("socket")

-- Create UDP socket
local udp = socket.udp()

-- Set destination (doesn't actually connect)
udp:setpeername("127.0.0.1", 9000)

-- Send data
udp:send("Hello, UDP!")

-- Receive response (with timeout)
udp:settimeout(2)
local response, err = udp:receive()
if response then
    print("Response:", response)
else
    print("No response:", err)
end

udp:close()
```

### UDP Server

```lua
local socket = require("socket")

local udp = socket.udp()
udp:setsockname("*", 9000)

print("UDP server listening on port 9000...")

while true do
    -- Receive data and sender info
    local data, ip, port = udp:receivefrom()
    if data then
        print(string.format("From %s:%d: %s", ip, port, data))
        
        -- Send response back to sender
        udp:sendto("ACK: " .. data, ip, port)
    end
end
```

### UDP vs TCP Comparison

| Feature | TCP | UDP |
|---------|-----|-----|
| Connection | Connection-oriented | Connectionless |
| Reliability | Guaranteed delivery | No guarantee |
| Order | Ordered | May arrive out of order |
| Speed | Slower (overhead) | Faster |
| Use case | HTTP, file transfer | DNS, streaming, games |

---

## Non-Blocking I/O

### Setting Timeouts

```lua
local socket = require("socket")

local tcp = socket.tcp()

-- Blocking (waits forever)
tcp:settimeout(nil)

-- Non-blocking (returns immediately)
tcp:settimeout(0)

-- Timed (waits up to n seconds)
tcp:settimeout(5)

-- Separate timeouts for send/receive
tcp:settimeout(5, "t")  -- total timeout
tcp:settimeout(5, "b")  -- block timeout
```

### Non-Blocking Server

```lua
local socket = require("socket")

local server = socket.tcp()
server:setoption("reuseaddr", true)
server:bind("*", 8080)
server:listen(5)
server:settimeout(0)  -- Non-blocking

local clients = {}

print("Non-blocking server on port 8080...")

while true do
    -- Try to accept new connection (non-blocking)
    local client = server:accept()
    if client then
        client:settimeout(0)
        local ip, port = client:getpeername()
        print(string.format("New client: %s:%d", ip, port))
        clients[client] = {
            ip = ip,
            port = port,
            buffer = "",
        }
    end
    
    -- Process existing clients
    for client, info in pairs(clients) do
        -- Try to receive (non-blocking)
        local data, err, partial = client:receive("*l")
        
        if data then
            print(string.format("[%s:%d] %s", info.ip, info.port, data))
            
            -- Echo back
            client:send("Echo: " .. data .. "\n")
        elseif err == "closed" then
            print(string.format("Client disconnected: %s:%d", info.ip, info.port))
            clients[client] = nil
            client:close()
        elseif partial and #partial > 0 then
            -- Partial data received, buffer it
            info.buffer = info.buffer .. partial
        end
    end
    
    -- Small sleep to prevent CPU spinning
    socket.sleep(0.01)
end
```

---

## Select for Multiplexing

```lua
local socket = require("socket")

local server = socket.tcp()
server:setoption("reuseaddr", true)
server:bind("*", 8080)
server:listen(5)

local clients = {server}

print("Select-based server on port 8080...")

while true do
    -- Wait for readable sockets (timeout 1 second)
    local readable, _, err = socket.select(clients, nil, 1)
    
    if readable then
        for _, sock in ipairs(readable) do
            if sock == server then
                -- Server socket readable = new connection
                local client = server:accept()
                if client then
                    local ip, port = client:getpeername()
                    print(string.format("New client: %s:%d", ip, port))
                    table.insert(clients, client)
                end
            else
                -- Client socket readable = data available
                local data, err = sock:receive("*l")
                if data then
                    local ip, port = sock:getpeername()
                    print(string.format("[%s:%d] %s", ip, port, data))
                    
                    -- Broadcast to all clients
                    for _, client in ipairs(clients) do
                        if client ~= server and client ~= sock then
                            client:send(data .. "\n")
                        end
                    end
                else
                    -- Error or closed
                    local ip, port = sock:getpeername()
                    print(string.format("Client left: %s:%d", ip or "?", port or 0))
                    sock:close()
                    
                    -- Remove from clients list
                    for i, c in ipairs(clients) do
                        if c == sock then
                            table.remove(clients, i)
                            break
                        end
                    end
                end
            end
        end
    end
end
```

---

## Socket Options

```lua
local socket = require("socket")
local tcp = socket.tcp()

-- Address reuse (bind to recently used port)
tcp:setoption("reuseaddr", true)

-- Keep-alive (detect dead connections)
tcp:setoption("keepalive", true)

-- TCP no delay (disable Nagle's algorithm)
tcp:setoption("tcp-nodelay", true)

-- Linger (control close behavior)
tcp:setoption("linger", {on = true, timeout = 5})

-- Receive/send buffer sizes
tcp:setoption("rcvbuf", 65536)
tcp:setoption("sndbuf", 65536)

-- Get socket info
local ip, port = tcp:getsockname()  -- Local address
local ip, port = tcp:getpeername()  -- Remote address
```

---

## Real-World Example: Chat Server

```lua
#!/usr/bin/env lua
-- chat_server.lua

local socket = require("socket")

local ChatServer = {}
ChatServer.__index = ChatServer

function ChatServer.new(port)
    local self = setmetatable({}, ChatServer)
    self.port = port or 8080
    self.server = nil
    self.clients = {}
    self.nicknames = {}
    return self
end

function ChatServer:start()
    self.server = socket.tcp()
    self.server:setoption("reuseaddr", true)
    self.server:bind("*", self.port)
    self.server:listen(32)
    self.server:settimeout(0)
    
    print(string.format("Chat server started on port %d", self.port))
    
    self:run()
end

function ChatServer:broadcast(message, exclude)
    for client, info in pairs(self.clients) do
        if client ~= exclude then
            client:send(message .. "\n")
        end
    end
end

function ChatServer:handle_message(client, message)
    local info = self.clients[client]
    
    -- Check for commands
    if message:match("^/nick%s+(%S+)$") then
        local new_nick = message:match("^/nick%s+(%S+)$")
        local old_nick = info.nickname
        info.nickname = new_nick
        self.nicknames[client] = new_nick
        
        if old_nick then
            self:broadcast(string.format("* %s is now known as %s", old_nick, new_nick))
        else
            self:broadcast(string.format("* %s joined the chat", new_nick))
        end
        return
    end
    
    if message == "/users" then
        local users = {}
        for _, i in pairs(self.clients) do
            users[#users + 1] = i.nickname or "anonymous"
        end
        client:send("Users: " .. table.concat(users, ", ") .. "\n")
        return
    end
    
    if message == "/quit" then
        self:remove_client(client)
        return
    end
    
    -- Regular message
    local nick = info.nickname or "anonymous"
    self:broadcast(string.format("<%s> %s", nick, message), nil)
end

function ChatServer:remove_client(client)
    local info = self.clients[client]
    if info then
        local nick = info.nickname or "anonymous"
        self:broadcast(string.format("* %s left the chat", nick), client)
        self.clients[client] = nil
        self.nicknames[client] = nil
    end
    client:close()
end

function ChatServer:run()
    while true do
        -- Accept new connections
        local client = self.server:accept()
        if client then
            client:settimeout(0)
            local ip, port = client:getpeername()
            
            self.clients[client] = {
                ip = ip,
                port = port,
                nickname = nil,
                buffer = "",
            }
            
            client:send("Welcome to the chat!\n")
            client:send("Commands: /nick <name>, /users, /quit\n")
            print(string.format("New connection from %s:%d", ip, port))
        end
        
        -- Process clients
        for client, info in pairs(self.clients) do
            local data, err, partial = client:receive("*l")
            
            if data then
                self:handle_message(client, data)
            elseif err == "closed" then
                self:remove_client(client)
            elseif partial and #partial > 0 then
                info.buffer = info.buffer .. partial
            end
        end
        
        socket.sleep(0.01)
    end
end

-- Run server
local server = ChatServer.new(8080)
server:start()
```

### Chat Client

```lua
#!/usr/bin/env lua
-- chat_client.lua

local socket = require("socket")

local tcp = socket.tcp()
tcp:connect("localhost", 8080)
tcp:settimeout(0)

print("Connected to chat server. Type messages or commands:")

while true do
    -- Check for server messages
    local data, err = tcp:receive("*l")
    if data then
        print(data)
    elseif err == "closed" then
        print("Disconnected from server")
        break
    end
    
    -- Check for user input (non-blocking)
    io.input():setvbuf("no")
    local input = io.read("*l")
    if input then
        tcp:send(input .. "\n")
        if input == "/quit" then
            break
        end
    end
    
    socket.sleep(0.01)
end

tcp:close()
```

---

## Practice Exercises

### Exercise 1: Port Scanner
Build a simple port scanner:

```lua
local open_ports = scan_ports("localhost", 1, 1024)
for _, port in ipairs(open_ports) do
    print("Port", port, "is open")
end
```

### Exercise 2: Echo Server
Create a multi-client echo server that prefixes each response with a timestamp.

### Exercise 3: File Transfer
Implement a simple file transfer protocol:

```lua
-- Server
file_server:share("myfile.txt")

-- Client
file_client:download("localhost", 9000, "myfile.txt", "downloaded.txt")
```

---

## Key Takeaways

1. **LuaSocket is essential** - Standard library for networking
2. **TCP for reliability** - Connection-oriented, ordered delivery
3. **UDP for speed** - Connectionless, no overhead
4. **Use select() for multiplexing** - Handle multiple clients efficiently
5. **Set timeouts appropriately** - Avoid blocking forever
6. **Handle errors gracefully** - Check return values

---

## Next Lesson

[Lesson 8.2: HTTP Clients](lesson-8.2-http-clients.md)

Next, you'll learn to make HTTP requests and build API clients.
