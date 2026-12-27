-- Pandoc Lua filter for the posts as the RSS feeds carry them.
--
-- A feed reader shows a post away from the site, without its CSS or JS, so
-- this leaves plain HTML that stands on its own. The page's URL comes from the
-- "url" metadata field.
--
-- Transforms:
--   Link, Image, RawBlock: Make URLs absolute
--   RawBlock: Stops videos from playing on their own
--   CodeBlock: Drops the language, so no highlighting markup is added
--   Header: Drops the identifier, which could clash with another post's
--   Div: Unwraps sections, turns notes into quotes and separators into rules

local page_url

-- Resolves a URL the way a browser does on the post's page.
local function absolute(url)
  if url:match("^%a[%w+.-]*:") then
    return url
  end
  if url:match("^#") then
    return page_url .. url
  end
  local origin, dir = page_url:match("^(%a+://[^/]+)(.*/)")
  if url:match("^/") then
    return origin .. url
  end
  while url:match("^%.%./") do
    url = url:sub(4)
    dir = dir:match("^(.*/)[^/]+/$") or "/"
  end
  return origin .. dir .. url
end

local function read_url(meta)
  if not meta.url then
    error("feed.lua needs the URL of the post, pass it with -M url=...")
  end
  page_url = pandoc.utils.stringify(meta.url)
end

local function link(el)
  el.target = absolute(el.target)
  return el
end

local function image(el)
  el.src = absolute(el.src)
  return el
end

local function raw_block(el)
  if el.format ~= "html" then
    return
  end
  for _, attribute in ipairs({"src", "href", "poster"}) do
    el.text = el.text:gsub("(%s" .. attribute .. '=")([^"]*)', function(before, url)
      return before .. absolute(url)
    end)
  end
  el.text = el.text:gsub("(<video[^>]-)%s+autoplay", "%1")
  return el
end

local function code_block(el)
  return pandoc.CodeBlock(el.text)
end

local function header(el)
  return pandoc.Header(el.level, el.content)
end

local function div(el)
  if el.classes:includes("section") then
    return el.content
  elseif el.classes:includes("sep") then
    return pandoc.HorizontalRule()
  elseif el.classes:includes("note") then
    -- The page adds this label with CSS
    el.content:insert(1, pandoc.Para({pandoc.Strong("Note")}))
    return pandoc.BlockQuote(el.content)
  end
end

return {
  {Meta = read_url},
  {
    Link = link,
    Image = image,
    RawBlock = raw_block,
    CodeBlock = code_block,
    Header = header,
    Div = div,
  },
}
