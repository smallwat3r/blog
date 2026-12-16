-- Map the CV's djot classes onto the helpers defined in cv.typ

local function raw(s)
  return pandoc.RawInline("typst", s)
end

local function has_class(el, class)
  return el.classes and el.classes:includes(class)
end

local function wrap(el, open)
  local out = pandoc.Inlines({ raw(open) })
  out:extend(el.content)
  out:insert(raw("]"))
  return out
end

-- Projects sit closer together, as on the web page
local function Div(el)
  if has_class(el, "projects") then
    local out = pandoc.Blocks({ pandoc.RawBlock("typst", "#[\n#set par(spacing: gap * 0.5em)") })
    out:extend(el.content)
    out:insert(pandoc.RawBlock("typst", "]"))
    return out
  end
end

-- Keep each role on one page
local function Para(el)
  local first = el.content[1]
  if first ~= nil and first.t == "Span" and has_class(first, "title") then
    return {
      pandoc.RawBlock("typst", "#entry["),
      el,
      pandoc.RawBlock("typst", "]"),
    }
  end
end

local function Span(el)
  if has_class(el, "title") then
    return wrap(el, "#cvtitle[")
  end
  if has_class(el, "date") then
    return wrap(el, "#cvdate[")
  end
end

-- Para must run before Span rewrites the class it looks for
return {
  { Div = Div, Para = Para },
  { Span = Span },
}
