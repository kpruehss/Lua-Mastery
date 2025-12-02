# Lesson 10.3: C Integration & FFI

**Duration:** 60 minutes  
**Prerequisites:** Lessons 10.1, 10.2

---

## Learning Objectives

By the end of this lesson, you will:

1. Use LuaJIT FFI to call C functions
2. Define C structures in Lua
3. Create Lua modules in C
4. Handle memory management across boundaries

---

## LuaJIT FFI Basics

### Declaring C Functions

```lua
local ffi = require("ffi")

ffi.cdef[[
    // Standard library functions
    int printf(const char *fmt, ...);
    void *malloc(size_t size);
    void free(void *ptr);
    void *memcpy(void *dest, const void *src, size_t n);
    size_t strlen(const char *s);
    int strcmp(const char *s1, const char *s2);
    
    // Math functions
    double sin(double x);
    double cos(double x);
    double sqrt(double x);
    double pow(double base, double exp);
]]

-- Call C functions directly
ffi.C.printf("Hello from C! %d\n", 42)
print(ffi.C.sin(math.pi / 2))  -- 1.0
print(ffi.C.sqrt(2))           -- 1.4142...
```

### Defining Structures

```lua
ffi.cdef[[
    typedef struct {
        double x, y;
    } Point2D;
    
    typedef struct {
        double x, y, z;
    } Point3D;
    
    typedef struct {
        char name[64];
        int age;
        double salary;
    } Employee;
]]

-- Create instances
local p = ffi.new("Point2D", {10, 20})
print(p.x, p.y)  -- 10, 20

local emp = ffi.new("Employee")
ffi.copy(emp.name, "Alice")
emp.age = 30
emp.salary = 75000.0
```

### Arrays

```lua
-- Fixed-size array
local arr = ffi.new("int[10]")
for i = 0, 9 do
    arr[i] = i * i
end

-- Variable-length array
local n = 1000
local data = ffi.new("double[?]", n)
for i = 0, n - 1 do
    data[i] = math.random()
end
```

---

## Loading Shared Libraries

```lua
local ffi = require("ffi")

-- Load a shared library
ffi.cdef[[
    // Declare functions from the library
    int my_add(int a, int b);
    double my_calculate(double x, double y);
]]

-- Load library (platform-specific naming)
local mylib
if ffi.os == "Windows" then
    mylib = ffi.load("mylib.dll")
elseif ffi.os == "OSX" then
    mylib = ffi.load("libmylib.dylib")
else
    mylib = ffi.load("libmylib.so")
end

-- Call functions
print(mylib.my_add(2, 3))
print(mylib.my_calculate(1.5, 2.5))
```

---

## C API (Standard Lua)

### Creating a Module in C

```c
// mymodule.c
#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>

// A simple function
static int l_add(lua_State *L) {
    double a = luaL_checknumber(L, 1);
    double b = luaL_checknumber(L, 2);
    lua_pushnumber(L, a + b);
    return 1;  // number of return values
}

// Function with string parameter
static int l_greet(lua_State *L) {
    const char *name = luaL_checkstring(L, 1);
    lua_pushfstring(L, "Hello, %s!", name);
    return 1;
}

// Function returning multiple values
static int l_divmod(lua_State *L) {
    int a = luaL_checkinteger(L, 1);
    int b = luaL_checkinteger(L, 2);
    luaL_argcheck(L, b != 0, 2, "divisor cannot be zero");
    lua_pushinteger(L, a / b);  // quotient
    lua_pushinteger(L, a % b);  // remainder
    return 2;
}

// Module function table
static const struct luaL_Reg mymodule[] = {
    {"add", l_add},
    {"greet", l_greet},
    {"divmod", l_divmod},
    {NULL, NULL}
};

// Module entry point
int luaopen_mymodule(lua_State *L) {
    luaL_newlib(L, mymodule);
    return 1;
}
```

### Compiling

```bash
# Linux
gcc -shared -o mymodule.so -fPIC mymodule.c -I/usr/include/lua5.4

# macOS
gcc -bundle -undefined dynamic_lookup -o mymodule.so mymodule.c -I/usr/local/include/lua

# Windows (MinGW)
gcc -shared -o mymodule.dll mymodule.c -I/path/to/lua/include -L/path/to/lua -llua54
```

### Using in Lua

```lua
local mymodule = require("mymodule")

print(mymodule.add(2, 3))       -- 5
print(mymodule.greet("World"))  -- Hello, World!

local q, r = mymodule.divmod(17, 5)
print(q, r)  -- 3, 2
```

---

## Memory Management

### Garbage Collection with FFI

```lua
local ffi = require("ffi")

ffi.cdef[[
    void *malloc(size_t size);
    void free(void *ptr);
]]

-- Manual memory management
local ptr = ffi.C.malloc(1024)
-- ... use memory ...
ffi.C.free(ptr)

-- Automatic cleanup with ffi.gc
local function allocate_buffer(size)
    local ptr = ffi.C.malloc(size)
    if ptr == nil then
        error("malloc failed")
    end
    return ffi.gc(ptr, ffi.C.free)  -- auto-free when garbage collected
end

local buf = allocate_buffer(1024)
-- buf will be freed automatically when no longer referenced
```

---

## Module Complete!

You've completed Module 10: Advanced Topics!

**Next Module:** [Module 11: Embedded Scripting](../module11/lesson-11.1-embedding-lua.md)
