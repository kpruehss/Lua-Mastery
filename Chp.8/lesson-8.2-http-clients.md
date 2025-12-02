# Lesson 8.2: HTTP Clients

**Duration:** 45 minutes  
**Prerequisites:** Lesson 8.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Make HTTP requests with LuaSocket
2. Handle responses and errors
3. Work with JSON APIs
4. Implement retry logic

---

## LuaSocket HTTP

```lua
local http = require("socket.http")
local ltn12 = require("ltn12")

-- Simple GET
local body, code, headers = http.request("http://httpbin.org/get")
print(code, body)

-- GET with response capture
local response = {}
local result, code, headers = http.request{
    url = "http://httpbin.org/get",
    sink = ltn12.sink.table(response),
}
local body = table.concat(response)

-- POST request
local request_body = '{"name":"Alice"}'
local response_body = {}

local result, code = http.request{
    url = "http://httpbin.org/post",
    method = "POST",
    headers = {
        ["Content-Type"] = "application/json",
        ["Content-Length"] = #request_body,
    },
    source = ltn12.source.string(request_body),
    sink = ltn12.sink.table(response_body),
}
```

---

## HTTP Client Wrapper

```lua
local json = require("dkjson")

local HTTP = {}

function HTTP.request(method, url, opts)
    opts = opts or {}
    
    local response_body = {}
    local request_body = opts.body
    
    local request_opts = {
        url = url,
        method = method,
        sink = ltn12.sink.table(response_body),
        headers = opts.headers or {},
    }
    
    if request_body then
        request_opts.source = ltn12.source.string(request_body)
        request_opts.headers["Content-Length"] = #request_body
    end
    
    local result, code, headers = http.request(request_opts)
    
    return {
        status = code,
        headers = headers,
        body = table.concat(response_body),
        ok = code >= 200 and code < 300,
    }
end

function HTTP.get(url, headers)
    return HTTP.request("GET", url, {headers = headers})
end

function HTTP.post(url, body, headers)
    return HTTP.request("POST", url, {body = body, headers = headers})
end

function HTTP.put(url, body, headers)
    return HTTP.request("PUT", url, {body = body, headers = headers})
end

function HTTP.delete(url, headers)
    return HTTP.request("DELETE", url, {headers = headers})
end

function HTTP.json(method, url, data)
    local headers = {["Content-Type"] = "application/json"}
    local body = data and json.encode(data) or nil
    
    local response = HTTP.request(method, url, {
        body = body,
        headers = headers,
    })
    
    if response.ok and response.body ~= "" then
        response.data = json.decode(response.body)
    end
    
    return response
end
```

---

## Retry Logic

```lua
local function with_retry(fn, opts)
    opts = opts or {}
    local max_attempts = opts.attempts or 3
    local delay = opts.delay or 1
    local backoff = opts.backoff or 2
    
    local attempt = 0
    local last_error
    
    while attempt < max_attempts do
        attempt = attempt + 1
        
        local ok, result = pcall(fn)
        if ok then
            return result
        end
        
        last_error = result
        
        if attempt < max_attempts then
            os.execute("sleep " .. delay)
            delay = delay * backoff
        end
    end
    
    error("Max retries exceeded: " .. tostring(last_error))
end

-- Usage
local response = with_retry(function()
    local resp = HTTP.get("http://api.example.com/data")
    if not resp.ok then
        error("Request failed: " .. resp.status)
    end
    return resp
end, {attempts = 3, delay = 1})
```

---

## Next Lesson

[Lesson 8.3: Building HTTP Servers](lesson-8.3-http-servers.md)
