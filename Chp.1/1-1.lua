local function process(value)
  if type(value) == "string" then
    return value:upper()
  elseif type(value) == "number" then
    return value * 2
  elseif type(value) == "table" then
    return #value -- length
  else
    return "Unsupported type"
  end
end

-- print(process("hello"))
-- print(process(42))
-- print(process({ 1, 2, 3 }))

-- local sparse = { [1] = 1, [3] = 3 }
-- print(#sparse)

-- io.write("Enter a number: ")
-- local num = io.read("*n") -- reads a number. defaults to nil if not a number

-- local all = io.read("*a") -- reads all input until EOF

-- local chars = io.read(5) -- reads up to 5 bytes

-- How to write to a file
-- local file = io.open("1-1_file.txt", "w")
-- if file then
--   file:write("Hello, World!")
--   file:close()
-- else
--   print("File not found")
-- end

-- -- How to read files
-- local content = io.open("1-1_file.txt", "r")
-- if content then
--   local data = content:read("*a")
--   content:close()
--   print(data)
-- else
--   print("File not found")
-- end

-- Error Handling
-- Protected Calls (handles errors without crashing)
local function risky_op(x)
  if x < 0 then
    error("negative value not allowed")
  end
  return x * 2
end

-- pcall returns: true if successful, false if error occurred
local success, result = pcall(risky_op, 10)
if success then
  print("Result:", result)
else
  print("Error:", result)
end

local success2, result2 = pcall(risky_op, -5)
if success then
  print("Result:", result2)
else
  print("Error:", result2)
end

local function error_handler(err)
  return debug.traceback(err, 2)
end

local function dangerous()
  error('kabooom')
end

local success3, result3 = xpcall(dangerous, error_handler)
if not success3 then
  print("Caught error with traceback:")
  print(result3)
end
