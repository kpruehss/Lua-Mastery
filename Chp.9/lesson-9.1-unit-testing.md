# Lesson 9.1: Unit Testing with Busted

**Duration:** 60 minutes  
**Prerequisites:** Module 8

---

## Learning Objectives

By the end of this lesson, you will:

1. Set up and configure Busted test framework
2. Write effective unit tests
3. Use assertions and matchers
4. Organize tests with describe/it blocks
5. Handle setup and teardown

---

## Installing Busted

```bash
luarocks install busted
```

Verify installation:

```bash
busted --version
```

---

## Your First Test

### Project Structure

```
myproject/
├── src/
│   └── calculator.lua
├── spec/
│   └── calculator_spec.lua
└── .busted
```

### Module Under Test

```lua
-- src/calculator.lua
local Calculator = {}

function Calculator.add(a, b)
    return a + b
end

function Calculator.subtract(a, b)
    return a - b
end

function Calculator.multiply(a, b)
    return a * b
end

function Calculator.divide(a, b)
    if b == 0 then
        error("division by zero")
    end
    return a / b
end

return Calculator
```

### Test File

```lua
-- spec/calculator_spec.lua
describe("Calculator", function()
    local Calculator = require("src.calculator")
    
    describe("add", function()
        it("adds two positive numbers", function()
            assert.are.equal(5, Calculator.add(2, 3))
        end)
        
        it("adds negative numbers", function()
            assert.are.equal(-5, Calculator.add(-2, -3))
        end)
        
        it("adds with zero", function()
            assert.are.equal(5, Calculator.add(5, 0))
        end)
    end)
    
    describe("divide", function()
        it("divides two numbers", function()
            assert.are.equal(2, Calculator.divide(10, 5))
        end)
        
        it("handles decimal results", function()
            assert.are.near(3.33, Calculator.divide(10, 3), 0.01)
        end)
        
        it("throws error on division by zero", function()
            assert.has_error(function()
                Calculator.divide(10, 0)
            end, "division by zero")
        end)
    end)
end)
```

### Running Tests

```bash
# Run all tests
busted

# Run specific file
busted spec/calculator_spec.lua

# Verbose output
busted --verbose

# With coverage
busted --coverage

# Run specific tests by pattern
busted --pattern="add"
```

---

## Busted Configuration

```lua
-- .busted
return {
    _all = {
        coverage = false,
        lpath = "src/?.lua;src/?/init.lua",
        pattern = "_spec",
    },
    default = {
        verbose = true,
        output = "utfTerminal",
    },
    ci = {
        output = "junit",
        coverage = true,
    },
}
```

---

## Assertions

### Equality

```lua
-- Exact equality
assert.are.equal(expected, actual)
assert.are.same({a = 1}, {a = 1})  -- Deep comparison

-- Not equal
assert.are_not.equal(1, 2)
assert.are_not.same({a = 1}, {a = 2})

-- Aliases
assert.equals(expected, actual)
assert.same(expected, actual)
```

### Truthiness

```lua
-- Boolean
assert.is_true(value)
assert.is_false(value)

-- Truthy/Falsy (Lua truthiness)
assert.truthy(value)    -- Not nil and not false
assert.falsy(value)     -- nil or false

-- Nil
assert.is_nil(value)
assert.is_not_nil(value)
```

### Types

```lua
assert.is_string(value)
assert.is_number(value)
assert.is_boolean(value)
assert.is_table(value)
assert.is_function(value)
assert.is_thread(value)
assert.is_userdata(value)
```

### Numeric

```lua
-- Approximate equality (for floating point)
assert.are.near(expected, actual, tolerance)
assert.are.near(3.14, math.pi, 0.01)

-- Comparisons
assert.is.truthy(5 > 3)
```

### Strings

```lua
-- Pattern matching
assert.matches("pattern", string)
assert.has.match("hello", "hello world")

-- No match
assert.has_no.match("xyz", "hello world")
```

### Tables

```lua
-- Contains key
assert.has.key("name")({name = "Alice"})

-- Contains value
assert.has.value("Alice")({name = "Alice"})

-- Same contents (deep)
assert.same({1, 2, 3}, {1, 2, 3})

-- Table length
assert.equals(3, #my_table)
```

### Errors

```lua
-- Has error
assert.has_error(function()
    error("something went wrong")
end)

-- Has specific error
assert.has_error(function()
    error("division by zero")
end, "division by zero")

-- Error matches pattern
assert.error_matches(function()
    error("invalid input: 42")
end, "invalid input")

-- No error
assert.has_no_errors(function()
    return 1 + 1
end)
```

---

## Test Organization

### Describe Blocks

```lua
describe("ModuleName", function()
    describe("function_name", function()
        describe("when condition X", function()
            it("should do Y", function()
                -- test
            end)
        end)
        
        describe("when condition Z", function()
            it("should do W", function()
                -- test
            end)
        end)
    end)
end)
```

### Context (Alias for Describe)

```lua
describe("User", function()
    context("when logged in", function()
        it("can access dashboard", function()
            -- test
        end)
    end)
    
    context("when logged out", function()
        it("redirects to login", function()
            -- test
        end)
    end)
end)
```

### Pending Tests

```lua
describe("Future features", function()
    pending("should support markdown")
    
    it("is not implemented yet", function()
        pending("waiting for API")
    end)
end)
```

### Skipping Tests

```lua
describe("Slow tests", function()
    -- Skip entire block
    insulate("database tests", function()
        -- these won't run
    end)
end)

-- Or use tags
-- busted --exclude-tags=slow
it("slow operation #slow", function()
    -- test
end)
```

---

## Setup and Teardown

### Before/After Each

```lua
describe("Database operations", function()
    local db
    
    before_each(function()
        -- Run before each test
        db = Database.new()
        db:connect()
        db:begin_transaction()
    end)
    
    after_each(function()
        -- Run after each test
        db:rollback()
        db:disconnect()
    end)
    
    it("inserts record", function()
        db:insert("users", {name = "Alice"})
        assert.equals(1, db:count("users"))
    end)
    
    it("updates record", function()
        db:insert("users", {name = "Alice"})
        db:update("users", {name = "Bob"}, {name = "Alice"})
        local user = db:find("users", {name = "Bob"})
        assert.is_not_nil(user)
    end)
end)
```

### Setup/Teardown (Once per Block)

```lua
describe("Integration tests", function()
    local server
    
    setup(function()
        -- Run once before all tests in this block
        server = TestServer.new()
        server:start()
    end)
    
    teardown(function()
        -- Run once after all tests in this block
        server:stop()
    end)
    
    it("handles requests", function()
        local response = server:request("/api/health")
        assert.equals(200, response.status)
    end)
end)
```

### Lazy Setup

```lua
describe("Expensive setup", function()
    local expensive_resource
    
    lazy_setup(function()
        -- Only runs if any test in this block runs
        expensive_resource = create_expensive_resource()
    end)
    
    lazy_teardown(function()
        expensive_resource:destroy()
    end)
    
    it("uses resource", function()
        assert.is_not_nil(expensive_resource)
    end)
end)
```

---

## Isolation with Insulate

```lua
-- Tests in insulate blocks are isolated
insulate("Module A tests", function()
    -- Changes to package.loaded are reverted after
    package.loaded["mymodule"] = nil
    
    _G.SPECIAL_FLAG = true
    
    it("tests with special flag", function()
        assert.is_true(SPECIAL_FLAG)
    end)
end)

-- SPECIAL_FLAG is nil here, package.loaded restored
```

---

## Real-World Example: Testing a User Service

```lua
-- spec/user_service_spec.lua
describe("UserService", function()
    local UserService
    local mock_repository
    local mock_validator
    local service
    
    setup(function()
        UserService = require("services.user_service")
    end)
    
    before_each(function()
        -- Create fresh mocks for each test
        mock_repository = {
            find_by_id = function(id)
                if id == 1 then
                    return {id = 1, name = "Alice", email = "alice@example.com"}
                end
                return nil
            end,
            find_by_email = function(email)
                if email == "alice@example.com" then
                    return {id = 1, name = "Alice", email = "alice@example.com"}
                end
                return nil
            end,
            create = function(data)
                return {id = 2, name = data.name, email = data.email}
            end,
            update = function(id, data)
                return {id = id, name = data.name, email = data.email}
            end,
            delete = function(id)
                return id == 1
            end,
        }
        
        mock_validator = {
            validate_email = function(email)
                return email:match("^[^@]+@[^@]+%.[^@]+$") ~= nil
            end,
            validate_name = function(name)
                return name and #name >= 2 and #name <= 50
            end,
        }
        
        service = UserService.new(mock_repository, mock_validator)
    end)
    
    describe("get_user", function()
        it("returns user when found", function()
            local user = service:get_user(1)
            
            assert.is_not_nil(user)
            assert.equals("Alice", user.name)
            assert.equals("alice@example.com", user.email)
        end)
        
        it("returns nil when not found", function()
            local user = service:get_user(999)
            
            assert.is_nil(user)
        end)
        
        it("throws error for invalid id", function()
            assert.has_error(function()
                service:get_user(-1)
            end, "Invalid user ID")
        end)
    end)
    
    describe("create_user", function()
        it("creates user with valid data", function()
            local user = service:create_user({
                name = "Bob",
                email = "bob@example.com",
            })
            
            assert.is_not_nil(user)
            assert.equals("Bob", user.name)
            assert.equals("bob@example.com", user.email)
        end)
        
        it("fails with invalid email", function()
            local user, err = service:create_user({
                name = "Bob",
                email = "invalid-email",
            })
            
            assert.is_nil(user)
            assert.equals("Invalid email", err)
        end)
        
        it("fails with short name", function()
            local user, err = service:create_user({
                name = "A",
                email = "a@example.com",
            })
            
            assert.is_nil(user)
            assert.equals("Invalid name", err)
        end)
        
        it("fails when email already exists", function()
            local user, err = service:create_user({
                name = "Another Alice",
                email = "alice@example.com",
            })
            
            assert.is_nil(user)
            assert.equals("Email already registered", err)
        end)
    end)
    
    describe("update_user", function()
        context("when user exists", function()
            it("updates name", function()
                local user = service:update_user(1, {name = "Alicia"})
                
                assert.equals("Alicia", user.name)
            end)
            
            it("updates email", function()
                local user = service:update_user(1, {email = "alicia@example.com"})
                
                assert.equals("alicia@example.com", user.email)
            end)
        end)
        
        context("when user does not exist", function()
            it("returns nil", function()
                local user = service:update_user(999, {name = "Nobody"})
                
                assert.is_nil(user)
            end)
        end)
    end)
    
    describe("delete_user", function()
        it("returns true when deleted", function()
            local result = service:delete_user(1)
            
            assert.is_true(result)
        end)
        
        it("returns false when not found", function()
            local result = service:delete_user(999)
            
            assert.is_false(result)
        end)
    end)
end)
```

---

## Running Tests with Options

```bash
# Show test names
busted --list

# Run tests matching pattern
busted --filter="create"

# Run tagged tests
busted --tags="unit"

# Exclude tags
busted --exclude-tags="slow,integration"

# Stop on first failure
busted --stop-on-first-error

# Shuffle test order (find order dependencies)
busted --shuffle

# Repeat tests (find flaky tests)
busted --repeat=10

# Output formats
busted --output=TAP
busted --output=junit --output-file=results.xml
```

---

## Practice Exercises

### Exercise 1: String Utilities
Write tests for a string utility module:

```lua
-- Test: trim, capitalize, slugify, truncate
describe("StringUtils", function()
    -- Your tests here
end)
```

### Exercise 2: Stack Implementation
Test a stack data structure:

```lua
describe("Stack", function()
    it("pushes and pops in LIFO order", function() end)
    it("returns nil when popping empty stack", function() end)
    it("reports correct size", function() end)
    it("peeks without removing", function() end)
end)
```

### Exercise 3: Async Testing
Test code with callbacks or coroutines.

---

## Key Takeaways

1. **describe/it structure** - Organize tests hierarchically
2. **Use appropriate assertions** - equal, same, truthy, has_error
3. **Setup/teardown** - before_each, after_each, setup, teardown
4. **Isolate tests** - Each test should be independent
5. **Name tests clearly** - Describe behavior, not implementation
6. **Run often** - Fast feedback loop

---

## Next Lesson

[Lesson 9.2: Test Patterns & Mocking](lesson-9.2-test-patterns.md)

Next, you'll learn advanced testing techniques including mocks, stubs, and spies.
