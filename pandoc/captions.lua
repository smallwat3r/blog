-- Pandoc Lua filter that shows a caption below an image, for the posts and
-- their feeds. A caption is short, and separate from the alt text:
--
--   ![Alt text](../images/slug/file.webp){caption="Short caption"}

local MAX_WORDS = 10

-- The caption as djot, so it can hold `code` or a link
local function parse(caption)
  local content = pandoc.utils.blocks_to_inlines(pandoc.read(caption, "djot").blocks)
  local _, words = pandoc.utils.stringify(content):gsub("%S+", "")
  if words == 0 or words > MAX_WORDS then
    error("caption of " .. words .. " words, use 1 to " .. MAX_WORDS .. ": " .. caption)
  end
  return content
end

local function figure(el)
  local image = el.content[1]
  if #el.content ~= 1 or image.t ~= "Image" or not image.attributes.caption then
    return
  end
  local caption = parse(image.attributes.caption)
  image.attributes.caption = nil
  return pandoc.Figure(pandoc.Plain({image}), {pandoc.Plain(caption)})
end

-- Fails on a caption that would not show: the image shares its paragraph, or
-- the braces do not directly follow it.
local function check(el)
  local caption = el.attributes.caption
  if caption then
    error("caption not on an image alone in its paragraph: " .. caption)
  end
end

return {
  {Para = figure},
  {Image = check, Span = check, Div = check},
}
