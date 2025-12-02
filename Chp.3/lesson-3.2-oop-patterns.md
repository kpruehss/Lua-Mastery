# Lesson 3.2: Object-Oriented Patterns

**Duration:** 60 minutes  
**Prerequisites:** Lesson 3.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Understand metatables and metamethods
2. Implement classes using metatables
3. Create inheritance hierarchies
4. Use mixins for composition
5. Apply common OOP patterns in Lua

---

## Metatables Basics

Every table can have a metatable that defines its behavior:

```lua
local t = {value = 10}

-- Set metatable
local mt = {}
setmetatable(t, mt)

-- Get metatable
print(getmetatable(t) == mt)  -- true

-- Shorthand: setmetatable returns the table
local t2 = setmetatable({value = 20}, mt)
```

### Common Metamethods

```lua
local Vector = {}
Vector.__index = Vector

function Vector.new(x, y)
    return setmetatable({x = x, y = y}, Vector)
end

-- __tostring: string representation
function Vector:__tostring()
    return string.format("Vector(%g, %g)", self.x, self.y)
end

-- __add: + operator
function Vector:__add(other)
    return Vector.new(self.x + other.x, self.y + other.y)
end

-- __sub: - operator
function Vector:__sub(other)
    return Vector.new(self.x - other.x, self.y - other.y)
end

-- __mul: * operator (scalar)
function Vector:__mul(scalar)
    return Vector.new(self.x * scalar, self.y * scalar)
end

-- __eq: == operator
function Vector:__eq(other)
    return self.x == other.x and self.y == other.y
end

-- __len: # operator
function Vector:__len()
    return math.sqrt(self.x^2 + self.y^2)
end

-- __call: function call
function Vector:__call(...)
    return self.x, self.y
end

-- Usage
local v1 = Vector.new(3, 4)
local v2 = Vector.new(1, 2)

print(v1)           -- Vector(3, 4)
print(v1 + v2)      -- Vector(4, 6)
print(v1 - v2)      -- Vector(2, 2)
print(v1 * 2)       -- Vector(6, 8)
print(v1 == Vector.new(3, 4))  -- true
print(#v1)          -- 5 (length)
print(v1())         -- 3, 4
```

### __index and __newindex

```lua
-- __index: called when key not found
local defaults = {x = 0, y = 0, z = 0}
local point = setmetatable({x = 10}, {__index = defaults})

print(point.x)  -- 10 (from point)
print(point.y)  -- 0 (from defaults)
print(point.z)  -- 0 (from defaults)

-- __index can be a function
local dynamic = setmetatable({}, {
    __index = function(t, key)
        return "Value for " .. key
    end
})

print(dynamic.anything)  -- "Value for anything"

-- __newindex: called when setting new key
local protected = setmetatable({}, {
    __newindex = function(t, key, value)
        error("Cannot set " .. key)
    end
})

-- protected.x = 10  -- Error: Cannot set x

-- Use rawset to bypass __newindex
local logged = setmetatable({}, {
    __newindex = function(t, key, value)
        print(string.format("Setting %s = %s", key, tostring(value)))
        rawset(t, key, value)
    end
})

logged.x = 10  -- "Setting x = 10"
print(logged.x)  -- 10
```

---

## Basic Class Pattern

```lua
-- Simple class pattern
local Animal = {}
Animal.__index = Animal

function Animal.new(name)
    local self = setmetatable({}, Animal)
    self.name = name
    return self
end

function Animal:speak()
    return self.name .. " makes a sound"
end

function Animal:__tostring()
    return "Animal: " .. self.name
end

-- Usage
local animal = Animal.new("Generic")
print(animal:speak())  -- "Generic makes a sound"
print(animal)          -- "Animal: Generic"
```

### Class with Default Values

```lua
local Config = {}
Config.__index = Config

-- Default values
Config.defaults = {
    host = "localhost",
    port = 8080,
    timeout = 30,
    debug = false,
}

function Config.new(options)
    local self = setmetatable({}, Config)
    
    -- Copy defaults
    for k, v in pairs(Config.defaults) do
        self[k] = v
    end
    
    -- Override with options
    if options then
        for k, v in pairs(options) do
            self[k] = v
        end
    end
    
    return self
end

function Config:validate()
    assert(self.port > 0 and self.port < 65536, "Invalid port")
    assert(self.timeout >= 0, "Timeout must be non-negative")
    return true
end

-- Usage
local config = Config.new({port = 3000, debug = true})
print(config.host)   -- "localhost" (default)
print(config.port)   -- 3000 (overridden)
print(config.debug)  -- true (overridden)
```

---

## Inheritance

### Single Inheritance

```lua
-- Base class
local Animal = {}
Animal.__index = Animal

function Animal.new(name)
    return setmetatable({name = name}, Animal)
end

function Animal:speak()
    return self.name .. " makes a sound"
end

function Animal:move()
    return self.name .. " moves"
end

-- Derived class
local Dog = setmetatable({}, {__index = Animal})
Dog.__index = Dog

function Dog.new(name, breed)
    local self = Animal.new(name)
    setmetatable(self, Dog)
    self.breed = breed
    return self
end

function Dog:speak()  -- Override
    return self.name .. " barks!"
end

function Dog:fetch()  -- New method
    return self.name .. " fetches the ball"
end

-- Usage
local dog = Dog.new("Rex", "German Shepherd")
print(dog:speak())  -- "Rex barks!" (overridden)
print(dog:move())   -- "Rex moves" (inherited)
print(dog:fetch())  -- "Rex fetches the ball"
print(dog.breed)    -- "German Shepherd"
```

### Calling Parent Methods

```lua
local Cat = setmetatable({}, {__index = Animal})
Cat.__index = Cat

function Cat.new(name, indoor)
    local self = Animal.new(name)
    setmetatable(self, Cat)
    self.indoor = indoor or false
    return self
end

function Cat:speak()
    -- Call parent method
    local parent_sound = Animal.speak(self)
    return parent_sound .. " (meow!)"
end

local cat = Cat.new("Whiskers", true)
print(cat:speak())  -- "Whiskers makes a sound (meow!)"
```

### Class Factory

```lua
local function class(parent)
    local cls = {}
    
    if parent then
        setmetatable(cls, {__index = parent})
    end
    
    cls.__index = cls
    
    function cls.new(...)
        local self = setmetatable({}, cls)
        if cls.init then
            cls.init(self, ...)
        end
        return self
    end
    
    function cls:is_a(klass)
        local mt = getmetatable(self)
        while mt do
            if mt == klass then return true end
            mt = getmetatable(mt)
            if mt then mt = mt.__index end
        end
        return false
    end
    
    return cls
end

-- Usage
local Entity = class()

function Entity:init(id)
    self.id = id
end

function Entity:__tostring()
    return string.format("Entity(%s)", self.id)
end

local Player = class(Entity)

function Player:init(id, name)
    Entity.init(self, id)
    self.name = name
    self.health = 100
end

function Player:take_damage(amount)
    self.health = math.max(0, self.health - amount)
    return self.health
end

local player = Player.new(1, "Hero")
print(player.id, player.name, player.health)  -- 1, Hero, 100
print(player:is_a(Player))  -- true
print(player:is_a(Entity))  -- true
```

---

## Composition Over Inheritance

### Mixins

```lua
-- Mixin modules
local Serializable = {
    serialize = function(self)
        local parts = {}
        for k, v in pairs(self) do
            if type(v) ~= "function" then
                parts[#parts + 1] = string.format("%s=%s", k, tostring(v))
            end
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end,
    
    deserialize = function(cls, str)
        -- Simplified deserialization
        local obj = cls.new()
        for k, v in str:gmatch("(%w+)=([^,}]+)") do
            obj[k] = tonumber(v) or v
        end
        return obj
    end,
}

local Observable = {
    _init_observable = function(self)
        self._observers = {}
    end,
    
    subscribe = function(self, event, callback)
        if not self._observers[event] then
            self._observers[event] = {}
        end
        table.insert(self._observers[event], callback)
    end,
    
    emit = function(self, event, ...)
        if self._observers and self._observers[event] then
            for _, callback in ipairs(self._observers[event]) do
                callback(...)
            end
        end
    end,
}

local Comparable = {
    __lt = function(self, other)
        return self:compare(other) < 0
    end,
    
    __le = function(self, other)
        return self:compare(other) <= 0
    end,
    
    __eq = function(self, other)
        return self:compare(other) == 0
    end,
}

-- Apply mixins
local function mixin(cls, ...)
    for _, mix in ipairs({...}) do
        for k, v in pairs(mix) do
            if cls[k] == nil then
                cls[k] = v
            end
        end
    end
    return cls
end

-- Usage
local User = {}
User.__index = User

mixin(User, Serializable, Observable, Comparable)

function User.new(name, age)
    local self = setmetatable({}, User)
    self.name = name
    self.age = age
    self:_init_observable()
    return self
end

function User:compare(other)
    return self.age - other.age
end

local user = User.new("Alice", 30)
print(user:serialize())  -- {name=Alice, age=30, ...}

user:subscribe("change", function(field, value)
    print(string.format("Changed %s to %s", field, value))
end)

user:emit("change", "name", "Alicia")  -- "Changed name to Alicia"
```

---

## Real-World Problem: Entity Component System

**Problem:** Implement an Entity Component System for game development.

```lua
#!/usr/bin/env lua
-- ecs.lua - Entity Component System

---------------------------------------------------------
-- Component Base
---------------------------------------------------------

local Component = {}
Component.__index = Component

function Component.new(name)
    local cls = setmetatable({}, Component)
    cls.__index = cls
    cls.component_name = name
    return cls
end

function Component:init()
    -- Override in subclass
end

---------------------------------------------------------
-- Entity
---------------------------------------------------------

local Entity = {}
Entity.__index = Entity

local next_entity_id = 0

function Entity.new()
    next_entity_id = next_entity_id + 1
    local self = setmetatable({}, Entity)
    self.id = next_entity_id
    self.components = {}
    self.active = true
    return self
end

function Entity:add_component(component)
    local name = component.component_name
    if self.components[name] then
        error("Entity already has component: " .. name)
    end
    self.components[name] = component
    return self
end

function Entity:remove_component(name)
    self.components[name] = nil
    return self
end

function Entity:get_component(name)
    return self.components[name]
end

function Entity:has_component(name)
    return self.components[name] ~= nil
end

function Entity:has_components(...)
    for _, name in ipairs({...}) do
        if not self.components[name] then
            return false
        end
    end
    return true
end

---------------------------------------------------------
-- System Base
---------------------------------------------------------

local System = {}
System.__index = System

function System.new(name, required_components)
    local cls = setmetatable({}, System)
    cls.__index = cls
    cls.system_name = name
    cls.required_components = required_components or {}
    return cls
end

function System:matches(entity)
    return entity:has_components(table.unpack(self.required_components))
end

function System:update(entities, dt)
    for _, entity in ipairs(entities) do
        if entity.active and self:matches(entity) then
            self:process(entity, dt)
        end
    end
end

function System:process(entity, dt)
    -- Override in subclass
end

---------------------------------------------------------
-- World (Container)
---------------------------------------------------------

local World = {}
World.__index = World

function World.new()
    local self = setmetatable({}, World)
    self.entities = {}
    self.systems = {}
    return self
end

function World:add_entity(entity)
    self.entities[#self.entities + 1] = entity
    return entity
end

function World:remove_entity(entity)
    for i, e in ipairs(self.entities) do
        if e.id == entity.id then
            table.remove(self.entities, i)
            return true
        end
    end
    return false
end

function World:add_system(system)
    self.systems[#self.systems + 1] = system
    return system
end

function World:update(dt)
    for _, system in ipairs(self.systems) do
        system:update(self.entities, dt)
    end
end

function World:query(...)
    local required = {...}
    local result = {}
    for _, entity in ipairs(self.entities) do
        if entity.active and entity:has_components(table.unpack(required)) then
            result[#result + 1] = entity
        end
    end
    return result
end

---------------------------------------------------------
-- Example Components
---------------------------------------------------------

local Position = Component.new("position")
function Position:init(x, y)
    self.x = x or 0
    self.y = y or 0
end

local Velocity = Component.new("velocity")
function Velocity:init(vx, vy)
    self.vx = vx or 0
    self.vy = vy or 0
end

local Health = Component.new("health")
function Health:init(max_hp)
    self.max_hp = max_hp or 100
    self.current_hp = self.max_hp
end
function Health:damage(amount)
    self.current_hp = math.max(0, self.current_hp - amount)
    return self.current_hp
end
function Health:heal(amount)
    self.current_hp = math.min(self.max_hp, self.current_hp + amount)
    return self.current_hp
end
function Health:is_alive()
    return self.current_hp > 0
end

local Renderable = Component.new("renderable")
function Renderable:init(sprite, layer)
    self.sprite = sprite or "?"
    self.layer = layer or 0
end

local AI = Component.new("ai")
function AI:init(behavior)
    self.behavior = behavior or "idle"
    self.target = nil
end

---------------------------------------------------------
-- Example Systems
---------------------------------------------------------

local MovementSystem = System.new("movement", {"position", "velocity"})

function MovementSystem:process(entity, dt)
    local pos = entity:get_component("position")
    local vel = entity:get_component("velocity")
    
    pos.x = pos.x + vel.vx * dt
    pos.y = pos.y + vel.vy * dt
end

local RenderSystem = System.new("render", {"position", "renderable"})

function RenderSystem:process(entity, dt)
    local pos = entity:get_component("position")
    local render = entity:get_component("renderable")
    
    -- Simulate rendering
    print(string.format("  Render %s at (%.1f, %.1f)", 
        render.sprite, pos.x, pos.y))
end

local AISystem = System.new("ai", {"position", "ai"})

function AISystem:process(entity, dt)
    local pos = entity:get_component("position")
    local ai = entity:get_component("ai")
    
    if ai.behavior == "wander" then
        -- Random movement
        pos.x = pos.x + (math.random() - 0.5) * 10 * dt
        pos.y = pos.y + (math.random() - 0.5) * 10 * dt
    end
end

---------------------------------------------------------
-- Component Factory
---------------------------------------------------------

local function create_component(name, ...)
    local cls
    if name == "position" then cls = Position
    elseif name == "velocity" then cls = Velocity
    elseif name == "health" then cls = Health
    elseif name == "renderable" then cls = Renderable
    elseif name == "ai" then cls = AI
    else error("Unknown component: " .. name)
    end
    
    local instance = setmetatable({}, cls)
    instance:init(...)
    return instance
end

---------------------------------------------------------
-- Demo
---------------------------------------------------------

local function main()
    math.randomseed(os.time())
    
    -- Create world
    local world = World.new()
    
    -- Add systems
    world:add_system(MovementSystem)
    world:add_system(AISystem)
    world:add_system(RenderSystem)
    
    -- Create player
    local player = Entity.new()
    player:add_component(create_component("position", 0, 0))
    player:add_component(create_component("velocity", 5, 3))
    player:add_component(create_component("health", 100))
    player:add_component(create_component("renderable", "@", 1))
    world:add_entity(player)
    
    -- Create enemies
    for i = 1, 3 do
        local enemy = Entity.new()
        enemy:add_component(create_component("position", math.random(10, 50), math.random(10, 50)))
        enemy:add_component(create_component("health", 50))
        enemy:add_component(create_component("renderable", "E", 0))
        enemy:add_component(create_component("ai", "wander"))
        world:add_entity(enemy)
    end
    
    -- Create static object (no velocity, no AI)
    local chest = Entity.new()
    chest:add_component(create_component("position", 25, 25))
    chest:add_component(create_component("renderable", "$", 0))
    world:add_entity(chest)
    
    -- Simulate game loop
    print("=== Entity Component System Demo ===\n")
    
    for frame = 1, 3 do
        print(string.format("--- Frame %d ---", frame))
        world:update(0.16)  -- ~60 FPS
        print()
    end
    
    -- Query example
    print("=== Entities with Health ===")
    for _, entity in ipairs(world:query("health")) do
        local health = entity:get_component("health")
        local pos = entity:get_component("position")
        print(string.format("Entity %d: %d/%d HP at (%.1f, %.1f)",
            entity.id, health.current_hp, health.max_hp, pos.x, pos.y))
    end
    
    return 0
end

os.exit(main())
```

---

## Practice Exercises

### Exercise 1: Observable Property
Create a class with observable properties:

```lua
local user = Observable.new({name = "", age = 0})
user:watch("name", function(old, new)
    print("Name changed from", old, "to", new)
end)
user.name = "Alice"  -- triggers callback
```

### Exercise 2: Builder Pattern
Implement a builder for complex objects:

```lua
local query = QueryBuilder.new()
    :select("name", "email")
    :from("users")
    :where("active", true)
    :orderBy("name")
    :limit(10)
    :build()
-- "SELECT name, email FROM users WHERE active = true ORDER BY name LIMIT 10"
```

### Exercise 3: State Machine
Create a state machine class:

```lua
local door = StateMachine.new({
    initial = "closed",
    states = {
        closed = {open = "opened"},
        opened = {close = "closed", lock = "locked"},
        locked = {unlock = "closed"},
    }
})
door:transition("open")  -- closed -> opened
door:transition("lock")  -- opened -> locked
```

---

## Key Takeaways

1. **Metatables define behavior** - `__index`, `__newindex`, operators
2. **`__index` enables inheritance** - Chain to parent class
3. **setmetatable returns the table** - Enables fluent construction
4. **Prefer composition** - Mixins over deep inheritance
5. **rawget/rawset bypass metamethods** - For internal implementation
6. **Classes are just tables** - No special class syntax needed

---

## Next Lesson

[Lesson 3.3: Package Management & Dependencies](lesson-3.3-package-management.md)

Next, you'll learn to use LuaRocks and manage dependencies in Lua projects.
