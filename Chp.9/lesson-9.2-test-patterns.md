# Lesson 9.2: Test Patterns & Mocking

**Duration:** 45 minutes  
**Prerequisites:** Lesson 9.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Create mocks and stubs
2. Implement dependency injection for testing
3. Use test doubles effectively
4. Write integration tests

---

## Mocking with Busted

```lua
describe("UserService", function()
    local UserService = require("user_service")
    local mock_db
    
    before_each(function()
        mock_db = {
            find = spy.new(function() return nil end),
            insert = spy.new(function(data) return {id = 1, unpack(data)} end),
        }
    end)
    
    it("creates user", function()
        local service = UserService.new(mock_db)
        service:create_user({name = "Alice"})
        
        assert.spy(mock_db.insert).was_called()
        assert.spy(mock_db.insert).was_called_with({name = "Alice"})
    end)
    
    it("finds user by id", function()
        mock_db.find = spy.new(function() return {id = 1, name = "Alice"} end)
        
        local service = UserService.new(mock_db)
        local user = service:get_user(1)
        
        assert.equals("Alice", user.name)
        assert.spy(mock_db.find).was_called_with(1)
    end)
end)
```

---

## Manual Mocks

```lua
local function create_mock(interface)
    local mock = {
        _calls = {},
        _returns = {},
    }
    
    for name, _ in pairs(interface) do
        mock[name] = function(...)
            mock._calls[name] = mock._calls[name] or {}
            mock._calls[name][#mock._calls[name] + 1] = {...}
            
            local ret = mock._returns[name]
            if type(ret) == "function" then
                return ret(...)
            end
            return ret
        end
    end
    
    function mock:when(method)
        return {
            returns = function(value)
                mock._returns[method] = value
            end,
            calls = function(fn)
                mock._returns[method] = fn
            end,
        }
    end
    
    function mock:verify(method)
        return {
            was_called = function()
                return mock._calls[method] and #mock._calls[method] > 0
            end,
            was_called_with = function(...)
                local expected = {...}
                for _, call in ipairs(mock._calls[method] or {}) do
                    local match = true
                    for i, v in ipairs(expected) do
                        if call[i] ~= v then match = false end
                    end
                    if match then return true end
                end
                return false
            end,
            call_count = function()
                return mock._calls[method] and #mock._calls[method] or 0
            end,
        }
    end
    
    return mock
end

-- Usage
local db_interface = {find = true, insert = true, update = true}
local mock_db = create_mock(db_interface)

mock_db:when("find"):returns({id = 1, name = "Alice"})
mock_db:when("insert"):calls(function(data)
    return {id = 2, name = data.name}
end)

-- Test
local result = mock_db.find(1)
assert(result.name == "Alice")
assert(mock_db:verify("find"):was_called())
```

---

## Dependency Injection

```lua
-- Production code
local UserService = {}

function UserService.new(deps)
    return setmetatable({
        db = deps.db,
        logger = deps.logger,
        mailer = deps.mailer,
    }, {__index = UserService})
end

function UserService:create_user(data)
    self.logger:info("Creating user: " .. data.name)
    
    local user = self.db:insert("users", data)
    
    self.mailer:send(user.email, "Welcome!", "Welcome to our service!")
    
    return user
end

-- Test with mocks
describe("UserService", function()
    local mock_deps
    
    before_each(function()
        mock_deps = {
            db = {
                insert = spy.new(function(_, data)
                    return {id = 1, name = data.name, email = data.email}
                end),
            },
            logger = {
                info = spy.new(function() end),
                error = spy.new(function() end),
            },
            mailer = {
                send = spy.new(function() return true end),
            },
        }
    end)
    
    it("creates user and sends welcome email", function()
        local service = UserService.new(mock_deps)
        
        local user = service:create_user({
            name = "Alice",
            email = "alice@example.com",
        })
        
        assert.spy(mock_deps.db.insert).was_called()
        assert.spy(mock_deps.mailer.send).was_called_with(
            "alice@example.com", "Welcome!", match._
        )
    end)
end)
```

---

## Next Lesson

[Lesson 9.3: Code Quality & Static Analysis](lesson-9.3-code-quality.md)
