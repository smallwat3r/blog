-- Pandoc Lua filter that keeps apostrophes straight, djot's smart
-- punctuation curls them.

function Str(el)
  if el.text:find("\u{2019}", 1, true) then
    el.text = el.text:gsub("\u{2019}", "'")
    return el
  end
end
