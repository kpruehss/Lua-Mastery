# Lesson 12.2: Build a Static Site Generator

**Duration:** 90 minutes  
**Prerequisites:** Lesson 12.1

---

## Learning Objectives

By the end of this lesson, you will:

1. Parse Markdown and frontmatter
2. Implement a template engine
3. Generate static HTML files
4. Build a complete SSG

---

## Project Structure

```
ssg/
├── ssg.lua              -- Main script
├── lib/
│   ├── markdown.lua     -- Markdown parser
│   ├── template.lua     -- Template engine
│   └── utils.lua        -- Utilities
├── content/
│   ├── index.md
│   └── posts/
│       └── hello.md
├── templates/
│   ├── base.html
│   └── post.html
└── public/              -- Output directory
```

---

## Markdown Parser

```lua
-- lib/markdown.lua
local Markdown = {}

function Markdown.parse(text)
    local html = text
    
    -- Code blocks (must come first)
    html = html:gsub("```(%w*)\n(.-)```", function(lang, code)
        return string.format('<pre><code class="language-%s">%s</code></pre>', 
            lang, code)
    end)
    
    -- Inline code
    html = html:gsub("`([^`]+)`", "<code>%1</code>")
    
    -- Headers
    html = html:gsub("^######%s+(.+)$", "<h6>%1</h6>")
    html = html:gsub("^#####%s+(.+)$", "<h5>%1</h5>")
    html = html:gsub("^####%s+(.+)$", "<h4>%1</h4>")
    html = html:gsub("^###%s+(.+)$", "<h3>%1</h3>")
    html = html:gsub("^##%s+(.+)$", "<h2>%1</h2>")
    html = html:gsub("^#%s+(.+)$", "<h1>%1</h1>")
    
    -- Bold and italic
    html = html:gsub("%*%*%*(.-)%*%*%*", "<strong><em>%1</em></strong>")
    html = html:gsub("%*%*(.-)%*%*", "<strong>%1</strong>")
    html = html:gsub("%*(.-)%*", "<em>%1</em>")
    
    -- Links and images
    html = html:gsub("!%[(.-)%]%((.-)%)", '<img src="%2" alt="%1">')
    html = html:gsub("%[(.-)%]%((.-)%)", '<a href="%2">%1</a>')
    
    -- Horizontal rule
    html = html:gsub("^%-%-%-+$", "<hr>")
    
    -- Line breaks (two spaces at end)
    html = html:gsub("  \n", "<br>\n")
    
    -- Paragraphs
    local paragraphs = {}
    local current = {}
    
    for line in (html .. "\n"):gmatch("([^\n]*)\n") do
        if line:match("^%s*$") then
            if #current > 0 then
                local text = table.concat(current, "\n")
                if not text:match("^<") then
                    text = "<p>" .. text .. "</p>"
                end
                paragraphs[#paragraphs + 1] = text
                current = {}
            end
        else
            current[#current + 1] = line
        end
    end
    
    if #current > 0 then
        local text = table.concat(current, "\n")
        if not text:match("^<") then
            text = "<p>" .. text .. "</p>"
        end
        paragraphs[#paragraphs + 1] = text
    end
    
    return table.concat(paragraphs, "\n\n")
end

function Markdown.parse_frontmatter(content)
    local frontmatter = {}
    local body = content
    
    if content:match("^%-%-%-\n") then
        local fm, rest = content:match("^%-%-%-\n(.-)%-%-%-\n(.*)$")
        if fm then
            for line in fm:gmatch("[^\n]+") do
                local key, value = line:match("^([%w_]+):%s*(.+)$")
                if key then
                    -- Parse value type
                    if value == "true" then
                        value = true
                    elseif value == "false" then
                        value = false
                    elseif value:match("^%d+$") then
                        value = tonumber(value)
                    elseif value:match("^%[.-%]$") then
                        -- Simple array parsing
                        local items = {}
                        for item in value:gmatch("[^%[%],]+") do
                            items[#items + 1] = item:match("^%s*(.-)%s*$")
                        end
                        value = items
                    end
                    frontmatter[key] = value
                end
            end
            body = rest
        end
    end
    
    return frontmatter, body
end

return Markdown
```

---

## Template Engine

```lua
-- lib/template.lua
local Template = {}

function Template.compile(source)
    local parts = {}
    local code = {"local __output = {}"}
    local last = 1
    
    -- Find template tags
    for start, tag_type, content, stop in source:gmatch("()({[{%%])(.-)([}%%]})()") do
        -- Literal text before tag
        if start > last then
            local text = source:sub(last, start - 1)
            code[#code + 1] = string.format("__output[#__output + 1] = %q", text)
        end
        
        if tag_type == "{{" then
            -- Variable output
            local expr = content:match("^%s*(.-)%s*$")
            code[#code + 1] = string.format("__output[#__output + 1] = tostring(%s or '')", expr)
        elseif tag_type == "{%" then
            -- Code block
            local stmt = content:match("^%s*(.-)%s*$")
            
            if stmt:match("^if%s") or stmt:match("^for%s") or stmt:match("^while%s") then
                code[#code + 1] = stmt .. " then" 
                if stmt:match("^for%s") then
                    code[#code] = stmt .. " do"
                end
            elseif stmt:match("^else$") then
                code[#code + 1] = "else"
            elseif stmt:match("^elseif%s") then
                code[#code + 1] = stmt .. " then"
            elseif stmt:match("^end$") then
                code[#code + 1] = "end"
            else
                code[#code + 1] = stmt
            end
        end
        
        last = stop
    end
    
    -- Remaining text
    if last <= #source then
        local text = source:sub(last)
        code[#code + 1] = string.format("__output[#__output + 1] = %q", text)
    end
    
    code[#code + 1] = "return table.concat(__output)"
    
    local compiled = table.concat(code, "\n")
    return compiled
end

function Template.render(source, context)
    local compiled = Template.compile(source)
    
    -- Create environment with context
    local env = setmetatable({}, {__index = function(_, k)
        return context[k] or _G[k]
    end})
    env.table = table
    env.tostring = tostring
    env.pairs = pairs
    env.ipairs = ipairs
    
    local chunk, err = load(compiled, "template", "t", env)
    if not chunk then
        return nil, "Compile error: " .. err
    end
    
    local ok, result = pcall(chunk)
    if not ok then
        return nil, "Runtime error: " .. result
    end
    
    return result
end

return Template
```

---

## Complete SSG

```lua
#!/usr/bin/env lua
-- ssg.lua

local lfs = require("lfs")
local Markdown = require("lib.markdown")
local Template = require("lib.template")

local SSG = {}

function SSG.new(config)
    return {
        content_dir = config.content or "content",
        template_dir = config.templates or "templates",
        output_dir = config.output or "public",
        site = config.site or {},
        templates = {},
        pages = {},
    }
end

function SSG:load_templates()
    for file in lfs.dir(self.template_dir) do
        if file:match("%.html$") then
            local path = self.template_dir .. "/" .. file
            local f = io.open(path, "r")
            if f then
                local content = f:read("*a")
                f:close()
                local name = file:gsub("%.html$", "")
                self.templates[name] = content
            end
        end
    end
end

function SSG:read_file(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local content = f:read("*a")
    f:close()
    return content
end

function SSG:write_file(path, content)
    -- Create directories
    local dir = path:match("(.+)/[^/]+$")
    if dir then
        os.execute("mkdir -p " .. dir)
    end
    
    local f = io.open(path, "w")
    if f then
        f:write(content)
        f:close()
        return true
    end
    return false
end

function SSG:process_content(dir, base_url)
    dir = dir or self.content_dir
    base_url = base_url or ""
    
    for file in lfs.dir(dir) do
        if file ~= "." and file ~= ".." then
            local path = dir .. "/" .. file
            local attr = lfs.attributes(path)
            
            if attr.mode == "directory" then
                self:process_content(path, base_url .. "/" .. file)
            elseif file:match("%.md$") then
                local content = self:read_file(path)
                if content then
                    local meta, body = Markdown.parse_frontmatter(content)
                    local html = Markdown.parse(body)
                    
                    local page = {
                        meta = meta,
                        content = html,
                        url = base_url .. "/" .. file:gsub("%.md$", ".html"),
                        source = path,
                    }
                    
                    self.pages[#self.pages + 1] = page
                end
            end
        end
    end
end

function SSG:render_page(page)
    local template_name = page.meta.template or "default"
    local template = self.templates[template_name]
    
    if not template then
        print("Warning: template not found:", template_name)
        return page.content
    end
    
    local context = {
        title = page.meta.title or "Untitled",
        content = page.content,
        date = page.meta.date,
        author = page.meta.author,
        tags = page.meta.tags or {},
        site = self.site,
        page = page,
        pages = self.pages,
    }
    
    local result, err = Template.render(template, context)
    if not result then
        print("Template error:", err)
        return page.content
    end
    
    return result
end

function SSG:build()
    print("Building site...")
    
    -- Load templates
    self:load_templates()
    print("Loaded templates:", table.concat(vim and {} or (function()
        local t = {}
        for k in pairs(self.templates) do t[#t+1] = k end
        return t
    end)(), ", "))
    
    -- Process content
    self:process_content()
    print("Found", #self.pages, "pages")
    
    -- Sort pages by date
    table.sort(self.pages, function(a, b)
        return (a.meta.date or "") > (b.meta.date or "")
    end)
    
    -- Render and write pages
    for _, page in ipairs(self.pages) do
        local html = self:render_page(page)
        local output_path = self.output_dir .. page.url
        
        if self:write_file(output_path, html) then
            print("  Generated:", output_path)
        else
            print("  Failed:", output_path)
        end
    end
    
    print("Build complete!")
end

-- CLI
local ssg = SSG.new({
    content = "content",
    templates = "templates",
    output = "public",
    site = {
        title = "My Site",
        url = "https://example.com",
    },
})

local cmd = arg[1] or "build"

if cmd == "build" then
    ssg:build()
elseif cmd == "new" then
    local name = arg[2] or "untitled"
    local template = string.format([[---
title: %s
date: %s
template: post
---

# %s

Write your content here.
]], name, os.date("%Y-%m-%d"), name)
    
    ssg:write_file("content/posts/" .. name .. ".md", template)
    print("Created: content/posts/" .. name .. ".md")
else
    print("Usage: lua ssg.lua [build|new <name>]")
end
```

---

## Next Lesson

[Lesson 12.3: Build a Configuration DSL](lesson-12.3-config-dsl.md)
