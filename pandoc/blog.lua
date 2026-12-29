-- Pandoc Lua filter for blog post transformations.
--
-- Transforms:
--   Image: Copies alt text to title, adds size and lazy loading
--   CodeBlock: Wraps in div with copy button (click handler in blog.js)
--   Div: Converts djot sections to <section> elements with anchor links
--   Link: Adds "external" class to external links, checks links to posts

local function html(s)
  return pandoc.RawBlock("html", s)
end

local function wrap(open, content, close)
  local blocks = {html(open)}
  for _, block in ipairs(content) do
    blocks[#blocks + 1] = block
  end
  blocks[#blocks + 1] = html(close)
  return blocks
end

local function file_exists(path)
  local f = io.open(path, "rb")
  if f then
    f:close()
  end
  return f ~= nil
end

-- Posts link each other by slug, (fast-zsh) or (fast-zsh#section), the URL
-- the site serves. Fails on a link through the .html redirect, or to a post
-- that does not exist. Anything else, https: or ../images/ say, is left alone.
local function check_post_link(target)
  local slug, rest = target:match("^([%w_-]+)(.*)$")
  if not slug then
    return
  end
  if rest:match("^%.html") then
    error("link to " .. target .. ", drop the .html, posts are served without it")
  end
  if (rest == "" or rest:match("^#")) and not file_exists("content/blog/" .. slug .. ".dj") then
    error("link to a post that does not exist: " .. target)
  end
end

-- Adds "external" class to links pointing outside the blog.
function Link(el)
  if el.target:match("^https?://") then
    el.classes:insert("external")
  else
    check_post_link(el.target)
  end
  return el
end

-- Posts link images as ../images/..., copied from static/images/ (make runs
-- from the repository root)
local function image_file(src)
  local rest = src:match("^%.%./images/(.+)$") or src:match("^/images/(.+)$")
  return rest and ("static/images/" .. rest)
end

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then
    error("image not found: " .. path)
  end
  local data = f:read("a")
  f:close()
  return data
end

-- Width and height of an image. Pandoc misreads lossless WebP files, whose
-- header holds both, less one, in 14 bits each after a 0x2f signature byte.
local function image_size(data)
  if data:sub(1, 4) == "RIFF" and data:sub(9, 16) == "WEBPVP8L" then
    local bits = string.unpack("<I4", data, 22)
    return (bits & 0x3fff) + 1, (bits >> 14 & 0x3fff) + 1
  end
  local size = pandoc.image.size(data)
  return size.width, size.height
end

-- Images seen so far, the first one is usually above the fold
local image_count = 0

-- Sets image title from alt text so it shows on hover, and the image's
-- own size so the page does not shift as it loads. All but the first
-- image load lazily.
function Image(el)
  local alt = pandoc.utils.stringify(el.caption)
  if alt ~= "" then
    el.title = alt
  end

  local path = image_file(el.src)
  if path and not el.attributes.width and not el.attributes.height then
    local width, height = image_size(read_file(path))
    el.attributes.width = tostring(width)
    el.attributes.height = tostring(height)
  end

  image_count = image_count + 1
  if image_count > 1 and not el.attributes.loading then
    el.attributes.loading = "lazy"
  end
  return el
end

-- Wraps code blocks in a div with a copy button.
-- Click handler is in blog.js.
function CodeBlock(el)
  return {
    html('<div class="pre-wrapper">'),
    el,
    html('<button type="button" class="copy-btn" aria-live="polite">copy</button>'),
    html('</div>')
  }
end

-- Lowercases header identifiers so TOC and anchor links match.
function Header(el)
  if el.identifier ~= "" then
    el.identifier = el.identifier:lower()
  end
  return el
end

-- Converts djot section divs to HTML <section> elements.
-- Adds anchor links to headings and restores header IDs for TOC.
function Div(el)
  if not el.classes:includes("section") or el.identifier == "" then
    return el
  end

  local id = el.identifier:lower()

  local header = el.content[1]
  if header and header.t == "Header" then
    header.identifier = id
    header.content = {pandoc.Link(header.content, "#" .. id)}
  end

  return wrap('<section id="' .. id .. '">', el.content, '</section>')
end
