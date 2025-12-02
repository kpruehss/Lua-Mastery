# Lesson 8.3: Building HTTP Servers

**Duration:** 60 minutes  
**Prerequisites:** Lessons 8.1, 8.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Build a basic HTTP server
2. Implement routing
3. Handle request/response lifecycle
4. Serve static files

---

## Basic HTTP Server

```lua
local socket = require("socket")

local function create_server(port)
    local server = socket.tcp()
    server:setoption("reuseaddr", true)
    server:bind("*", port)
    server:listen(32)
    return server
end

local function parse_request(client)
    local request_line = client:receive("*l")
    if not request_line then return nil end
    
    local method, path, version = request_line:match("^(%w+)%s+(%S+)%s+(%S+)")
    
    local headers = {}
    while true do
        local line = client:receive("*l")
        if not line or line == "" then break end
        local key, value = line:match("^([^:]+):%s*(.+)$")
        if key then
            headers[key:lower()] = value
        end
    end
    
    local body = nil
    local content_length = tonumber(headers["content-length"])
    if content_length and content_length > 0 then
        body = client:receive(content_length)
    end
    
    return {
        method = method,
        path = path,
        version = version,
        headers = headers,
        body = body,
    }
end

local function send_response(client, status, headers, body)
    local status_text = {
        [200] = "OK",
        [201] = "Created",
        [204] = "No Content",
        [400] = "Bad Request",
        [404] = "Not Found",
        [500] = "Internal Server Error",
    }
    
    client:send(string.format("HTTP/1.1 %d %s\r\n", status, status_text[status] or "OK"))
    
    headers = headers or {}
    if body then
        headers["Content-Length"] = #body
    end
    
    for key, value in pairs(headers) do
        client:send(string.format("%s: %s\r\n", key, value))
    end
    
    client:send("\r\n")
    
    if body then
        client:send(body)
    end
end
```

---

## Router

```lua
local Router = {}
Router.__index = Router

function Router.new()
    return setmetatable({routes = {}}, Router)
end

function Router:add(method, pattern, handler)
    self.routes[#self.routes + 1] = {
        method = method,
        pattern = "^" .. pattern:gsub(":(%w+)", "([^/]+)") .. "$",
        params = {},
        handler = handler,
    }
    
    -- Extract parameter names
    for param in pattern:gmatch(":(%w+)") do
        self.routes[#self.routes].params[#self.routes[#self.routes].params + 1] = param
    end
    
    return self
end

function Router:get(pattern, handler)
    return self:add("GET", pattern, handler)
end

function Router:post(pattern, handler)
    return self:add("POST", pattern, handler)
end

function Router:match(method, path)
    for _, route in ipairs(self.routes) do
        if route.method == method then
            local captures = {path:match(route.pattern)}
            if #captures > 0 then
                local params = {}
                for i, name in ipairs(route.params) do
                    params[name] = captures[i]
                end
                return route.handler, params
            elseif path:match(route.pattern) then
                return route.handler, {}
            end
        end
    end
    return nil
end
```

---

## Complete Server

```lua
local json = require("dkjson")

local App = {}
App.__index = App

function App.new()
    return setmetatable({
        router = Router.new(),
        middleware = {},
    }, App)
end

function App:use(fn)
    self.middleware[#self.middleware + 1] = fn
    return self
end

function App:get(pattern, handler)
    self.router:get(pattern, handler)
    return self
end

function App:post(pattern, handler)
    self.router:post(pattern, handler)
    return self
end

function App:handle(req)
    local res = {
        status = 200,
        headers = {},
        body = nil,
    }
    
    function res:set_status(code)
        self.status = code
        return self
    end
    
    function res:set_header(key, value)
        self.headers[key] = value
        return self
    end
    
    function res:send(body)
        self.body = body
    end
    
    function res:json(data)
        self.headers["Content-Type"] = "application/json"
        self.body = json.encode(data)
    end
    
    -- Run middleware
    for _, mw in ipairs(self.middleware) do
        local stop = mw(req, res)
        if stop then return res end
    end
    
    -- Route
    local handler, params = self.router:match(req.method, req.path)
    if handler then
        req.params = params
        handler(req, res)
    else
        res:set_status(404)
        res:send("Not Found")
    end
    
    return res
end

function App:listen(port)
    local server = create_server(port)
    print(string.format("Server running on http://localhost:%d", port))
    
    while true do
        local client = server:accept()
        local req = parse_request(client)
        
        if req then
            local res = self:handle(req)
            send_response(client, res.status, res.headers, res.body)
        end
        
        client:close()
    end
end

-- Usage
local app = App.new()

app:use(function(req, res)
    print(string.format("[%s] %s %s", os.date(), req.method, req.path))
end)

app:get("/", function(req, res)
    res:send("<h1>Hello, World!</h1>")
end)

app:get("/api/users/:id", function(req, res)
    res:json({id = req.params.id, name = "User " .. req.params.id})
end)

app:post("/api/users", function(req, res)
    local data = json.decode(req.body)
    res:set_status(201)
    res:json({created = true, name = data.name})
end)

app:listen(8080)
```

---

## Module Complete!

You've completed Module 8: Network & HTTP!

**Next Module:** [Module 9: Testing & Quality](../module9/lesson-9.1-unit-testing.md)
