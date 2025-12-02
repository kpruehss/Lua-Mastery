# Lesson 11.3: Game Scripting

**Duration:** 60 minutes  
**Prerequisites:** Lessons 11.1, 11.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Script games with LÖVE2D
2. Implement game entities and components
3. Handle input and physics
4. Build a complete mini-game

---

## LÖVE2D Basics

### Project Structure

```
mygame/
├── main.lua
├── conf.lua
├── entities/
│   ├── player.lua
│   └── enemy.lua
└── lib/
    └── utils.lua
```

### Configuration

```lua
-- conf.lua
function love.conf(t)
    t.window.title = "My Game"
    t.window.width = 800
    t.window.height = 600
    t.version = "11.4"
end
```

### Main Loop

```lua
-- main.lua
function love.load()
    -- Initialize game state
    player = {
        x = 400,
        y = 300,
        speed = 200,
        radius = 20,
    }
    
    enemies = {}
    score = 0
end

function love.update(dt)
    -- Handle input
    if love.keyboard.isDown("left") or love.keyboard.isDown("a") then
        player.x = player.x - player.speed * dt
    end
    if love.keyboard.isDown("right") or love.keyboard.isDown("d") then
        player.x = player.x + player.speed * dt
    end
    if love.keyboard.isDown("up") or love.keyboard.isDown("w") then
        player.y = player.y - player.speed * dt
    end
    if love.keyboard.isDown("down") or love.keyboard.isDown("s") then
        player.y = player.y + player.speed * dt
    end
    
    -- Keep player in bounds
    player.x = math.max(player.radius, math.min(800 - player.radius, player.x))
    player.y = math.max(player.radius, math.min(600 - player.radius, player.y))
end

function love.draw()
    -- Draw player
    love.graphics.setColor(0, 1, 0)
    love.graphics.circle("fill", player.x, player.y, player.radius)
    
    -- Draw score
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Score: " .. score, 10, 10)
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    end
end
```

---

## Entity System

```lua
-- entities/entity.lua
local Entity = {}
Entity.__index = Entity

function Entity.new(x, y)
    return setmetatable({
        x = x or 0,
        y = y or 0,
        vx = 0,
        vy = 0,
        width = 32,
        height = 32,
        active = true,
    }, Entity)
end

function Entity:update(dt)
    self.x = self.x + self.vx * dt
    self.y = self.y + self.vy * dt
end

function Entity:draw()
    love.graphics.rectangle("fill", self.x, self.y, self.width, self.height)
end

function Entity:collides_with(other)
    return self.x < other.x + other.width and
           self.x + self.width > other.x and
           self.y < other.y + other.height and
           self.y + self.height > other.y
end

return Entity
```

### Player Entity

```lua
-- entities/player.lua
local Entity = require("entities.entity")

local Player = setmetatable({}, {__index = Entity})
Player.__index = Player

function Player.new(x, y)
    local self = Entity.new(x, y)
    setmetatable(self, Player)
    self.speed = 200
    self.health = 100
    self.max_health = 100
    return self
end

function Player:update(dt)
    local dx, dy = 0, 0
    
    if love.keyboard.isDown("left", "a") then dx = -1 end
    if love.keyboard.isDown("right", "d") then dx = 1 end
    if love.keyboard.isDown("up", "w") then dy = -1 end
    if love.keyboard.isDown("down", "s") then dy = 1 end
    
    -- Normalize diagonal movement
    if dx ~= 0 and dy ~= 0 then
        dx = dx * 0.707
        dy = dy * 0.707
    end
    
    self.vx = dx * self.speed
    self.vy = dy * self.speed
    
    Entity.update(self, dt)
end

function Player:draw()
    love.graphics.setColor(0, 1, 0)
    Entity.draw(self)
    
    -- Health bar
    love.graphics.setColor(1, 0, 0)
    love.graphics.rectangle("fill", self.x, self.y - 10, self.width, 5)
    love.graphics.setColor(0, 1, 0)
    love.graphics.rectangle("fill", self.x, self.y - 10, 
        self.width * (self.health / self.max_health), 5)
end

function Player:take_damage(amount)
    self.health = math.max(0, self.health - amount)
    return self.health <= 0
end

return Player
```

---

## Complete Mini-Game

```lua
-- main.lua - Dodge Game
local Player = require("entities.player")

local game = {
    state = "menu",
    score = 0,
    high_score = 0,
    player = nil,
    enemies = {},
    spawn_timer = 0,
    spawn_rate = 1,
}

function love.load()
    love.graphics.setBackgroundColor(0.1, 0.1, 0.2)
    game.player = Player.new(400, 500)
end

function love.update(dt)
    if game.state == "playing" then
        game.player:update(dt)
        
        -- Spawn enemies
        game.spawn_timer = game.spawn_timer + dt
        if game.spawn_timer >= game.spawn_rate then
            game.spawn_timer = 0
            spawn_enemy()
            -- Speed up over time
            game.spawn_rate = math.max(0.3, game.spawn_rate - 0.01)
        end
        
        -- Update enemies
        for i = #game.enemies, 1, -1 do
            local enemy = game.enemies[i]
            enemy:update(dt)
            
            -- Remove off-screen
            if enemy.y > 650 then
                table.remove(game.enemies, i)
                game.score = game.score + 10
            -- Check collision
            elseif enemy:collides_with(game.player) then
                if game.player:take_damage(25) then
                    game_over()
                end
                table.remove(game.enemies, i)
            end
        end
    end
end

function love.draw()
    if game.state == "menu" then
        draw_menu()
    elseif game.state == "playing" then
        draw_game()
    elseif game.state == "gameover" then
        draw_game_over()
    end
end

function draw_menu()
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("DODGE GAME", 0, 200, 800, "center")
    love.graphics.printf("Press SPACE to start", 0, 300, 800, "center")
    love.graphics.printf("High Score: " .. game.high_score, 0, 400, 800, "center")
end

function draw_game()
    -- Draw enemies
    love.graphics.setColor(1, 0, 0)
    for _, enemy in ipairs(game.enemies) do
        enemy:draw()
    end
    
    -- Draw player
    game.player:draw()
    
    -- UI
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Score: " .. game.score, 10, 10)
    love.graphics.print("Health: " .. game.player.health, 10, 30)
end

function draw_game_over()
    draw_game()
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, 800, 600)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("GAME OVER", 0, 200, 800, "center")
    love.graphics.printf("Score: " .. game.score, 0, 280, 800, "center")
    love.graphics.printf("Press SPACE to restart", 0, 360, 800, "center")
end

function spawn_enemy()
    local enemy = Entity.new(math.random(50, 750), -50)
    enemy.vy = math.random(100, 300)
    table.insert(game.enemies, enemy)
end

function game_over()
    game.state = "gameover"
    game.high_score = math.max(game.high_score, game.score)
end

function start_game()
    game.state = "playing"
    game.score = 0
    game.spawn_rate = 1
    game.spawn_timer = 0
    game.enemies = {}
    game.player = Player.new(400, 500)
end

function love.keypressed(key)
    if key == "space" then
        if game.state == "menu" or game.state == "gameover" then
            start_game()
        end
    elseif key == "escape" then
        love.event.quit()
    end
end
```

---

## Module Complete!

You've completed Module 11: Embedded Scripting!

**Next Module:** [Module 12: Real-World Projects](../module12/lesson-12.1-task-runner.md)
