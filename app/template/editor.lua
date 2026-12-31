-- The Bloodplay editor. This file IS the interface: save it and the open editor changes at once.
-- It is drawn anew 60 times a second with rect, text, icon, line, shadow, outline and clip, on a screen that is 720 high.
-- The table `ed` reaches the engine. `bloodplay docs` lists everything.

-- Look -------------------------------------------------------------------------
local PANEL, RAISED, HOVER, EDGE = "#16171a", "#212226", "#2c2d33", "#ffffff"
local INK, SOFT, FAINT, ACCENT = "#f2f2f4", "#a3a4ab", "#6b6c74", "#f0304a"
local X, Y, Z = "#ff5a68", "#7ddc6a", "#5b9dff"
local GAP, LEFT, RIGHT, ROW = 12, 208, 256, 26

local tool = "move"         -- move, turn or size
local dock = nil            -- assets, timeline, console, or nil when it is folded
local typing = nil          -- the field that has the keyboard
local drag = nil            -- what the held mouse button changes
local popup = nil           -- "add", "color" and so on: { kind, x, y, .. }
local scroll = { tree = 0, inspect = 0, assets = 0, console = 0 }
local open = {}             -- sections that were opened or folded by hand
local find_text = ""
local through = false       -- look through the cameras of the film
local hold = nil            -- the editor's camera while something else has the view
local W, m, st, clock = 1280, nil, nil, 0
local blocked = false       -- the pointer is over a panel, so the view leaves it alone
local tip = nil

-- Small parts --------------------------------------------------------------------
local function num(x) local s = string.format(math.abs(x) < 0.1 and "%.4f" or "%.2f", x):gsub("0+$", ""):gsub("%.$", ""); return s == "-0" and "0" or s end
local function over(x, y, w, h) return (not popup or popup.inside) and hover(x, y, w, h) end
local function click(x, y, w, h) return over(x, y, w, h) and pressed("mouse1") end
local function fit(s, w, size) if text_width(s, size) <= w then return s end while #s > 1 and text_width(s .. "..", size) > w do s = s:sub(1, -2) end return s .. ".." end
local function label(s, x, y, size, color, align, bold) text(s, x, y, size or 12, color or INK, align, 1, bold) end

local function panel(x, y, w, h, r)
  if hover(x, y, w, h) then blocked = true end
  shadow(x, y + 5, w, h, r or 12, 16, 0.3)
  rect(x, y, w, h, PANEL, 0.96, r or 12)
  outline(x, y, w, h, EDGE, 0.07, r or 12, 1)
end

-- A square button with an icon. `on` lights it up.
local function tool_button(name, x, y, on, hint, size)
  size = size or 30
  local hot = over(x, y, size, size)
  if on then rect(x, y, size, size, ACCENT, 1, 8) elseif hot then rect(x, y, size, size, HOVER, 1, 8) end
  icon(name, x + size * 0.23, y + size * 0.23, size * 0.54, (on or hot) and "#ffffff" or SOFT)
  if hot and hint then tip = { hint, x + size / 2, y + size + 8 } end
  return hot and pressed("mouse1")
end

local SHIFTED = { ["-"] = "_", ["3"] = "#", [";"] = ":", ["9"] = "(", ["0"] = ")", ["1"] = "!", ["/"] = "?" }
local function take_keys()
  if not typing then return end
  local t = typing
  for _, k in ipairs(ed.typed()) do
    if k == "backspace" then t.text = t.fresh and "" or t.text:sub(1, -2)
    elseif k == "enter" or k == "tab" then typing = nil; t.done(t.text) return
    elseif k == "escape" then typing = nil return
    elseif k == "space" then t.text = (t.fresh and "" or t.text) .. " "
    elseif #k == 1 then
      if key("shift") then k = SHIFTED[k] or k:upper() end
      t.text = (t.fresh and "" or t.text) .. k
    end
    t.fresh = false
    if t.live then t.done(t.text) end
  end
end
local function type_in(id, value, done, live) typing = { id = id, text = value, done = done, fresh = true, live = live } end

-- A box to type in. The first key replaces what is there.
local function field(id, x, y, w, value, done, hint, live)
  local on = typing and typing.id == id
  rect(x, y, w, ROW - 4, RAISED, 1, 6)
  if on then outline(x, y, w, ROW - 4, ACCENT, 1, 6, 1.2) elseif over(x, y, w, ROW - 4) then rect(x, y, w, ROW - 4, HOVER, 1, 6) end
  local s = on and typing.text or value
  while text_width(s, 12) > w - 16 and #s > 1 do s = on and s:sub(2) or s:sub(1, -2) end
  if on and typing.fresh and s ~= "" then rect(x + 6, y + 4, text_width(s, 12) + 4, ROW - 12, ACCENT, 0.35, 3) end
  if s == "" and not on then label(hint or "", x + 8, y + 3.5, 12, FAINT) else label(s, x + 8, y + 3.5, 12) end
  if on and clock % 1 < 0.55 then rect(x + 9 + text_width(s, 12), y + 5, 1.3, 12, INK) end
  if click(x, y, w, ROW - 4) and not on then type_in(id, value, done, live) end
end

-- A number to drag, or to click and type. With `slider` it fills up from 0 to 1.
local function number(id, x, y, w, value, change, mark, color, slider)
  if typing and typing.id == id then field(id, x, y, w, "", function() end) return end
  local hot = over(x, y, w, ROW - 4) or (drag and drag.id == id)
  rect(x, y, w, ROW - 4, hot and HOVER or RAISED, 1, 6)
  if slider then
    local full = clamp(value, 0, 1) * w
    if full > 1 then clip(x, y, full, ROW); rect(x, y, w, ROW - 4, ACCENT, hot and 0.75 or 0.5, 6); clip() end
    ed.reclip()
  end
  if mark then label(mark, x + 7, y + 3.5, 12, color, nil, 0.6); label(num(value), x + w - 7, y + 3.5, 12, INK, "right")
  else label(num(value), x + 8, y + 3.5, 12) end
  if click(x, y, w, ROW - 4) then drag = { id = id, x = m.x, from = value }; typing = nil end
  if drag and drag.id == id then
    local d = m.x - drag.x
    if math.abs(d) > 2 and not drag.moved then drag.moved = true; ed.mark() end
    if drag.moved then
      if slider then change(clamp(math.floor((m.x - x) / w * 100 + 0.5) / 100, 0, 1))
      else change(drag.from + math.floor(d / 3) * (key("shift") and 0.01 or 0.1)) end
    end
    if not key("mouse1") then
      if not drag.moved then type_in(id, num(value), function(t) local n = tonumber(t); if n then ed.mark(); change(n) end end) end
      drag = nil
    end
  end
end

local function switch(x, y, on)
  rect(x, y, 34, 20, on and ACCENT or HOVER, 1, 10); rect(x + (on and 16 or 2), y + 2, 16, 16, "#ffffff", 1, 8)
  return click(x, y, 34, 20)
end

-- Clipping inside a scrolled panel, which parts such as sliders interrupt.
local area = nil
function ed.reclip() if area then clip(area[1], area[2], area[3], area[4]) end end
local function begin_area(x, y, w, h) area = { x, y, w, h }; ed.reclip() end
local function end_area() area = nil; clip() end
local function wheel(name, x, y, w, h, tall)
  if over(x, y, w, h) then scroll[name] = scroll[name] - m.wheel * 34 end
  scroll[name] = clamp(scroll[name], 0, math.max(0, tall - h))
  if tall > h then rect(x + w - 5, y + scroll[name] / tall * h, 3, h / tall * h, EDGE, 0.16, 1.5) end
end

-- What the editor knows about ----------------------------------------------------
local ADD = {
  { "cube", "Box", '{"name":"box","shape":"box","pos":[%s],"body":"static"}' },
  { "sphere", "Ball", '{"name":"ball","shape":"sphere","pos":[%s],"body":"dynamic","bounce":0.5}' },
  { "cube", "Crate", '{"name":"crate","shape":"box","pos":[%s],"body":"dynamic","color":"#c98f4e"}' },
  { "cylinder", "Cylinder", '{"name":"cylinder","shape":"cylinder","pos":[%s],"body":"static"}' },
  { "mesh", "Cone", '{"name":"cone","shape":"cone","pos":[%s],"body":"static"}' },
  { "sphere", "Capsule", '{"name":"capsule","shape":"capsule","pos":[%s],"body":"dynamic","lock":"rot"}' },
  { "scene", "Floor", '{"name":"floor","shape":"box","scale":[20,1,20],"pos":[%s],"body":"static","color":"#d8d5d0"}' },
  { "image", "Picture", '{"name":"picture","shape":"sprite","pos":[%s]}' },
  { "light", "Lamp", '{"name":"lamp","light":6,"range":12,"pos":[%s],"color":"#ffd9a0"}' },
  { "camera", "Camera", '{"name":"camera","camera":"persp","fov":50,"pos":[%s]}' },
  { "zone", "Trigger", '{"name":"trigger","shape":"box","alpha":0.25,"body":"trigger","pos":[%s],"color":"#40ff90"}' },
  { "empty", "Empty", '{"name":"empty","pos":[%s]}' },
}
local SWATCHES = { "#ffffff", "#c9cbd1", "#6b6c74", "#1d1e22", "#f0304a", "#ff7a45", "#ffc53d", "#7ddc6a", "#2fc6a4", "#5b9dff", "#8a6bff", "#ff7ac6", "#c98f4e", "#7a4a2b", "#d8d5d0", "#24456b" }
-- The parts of an entity, what is in them, and when they are in use.
local PARTS = {
  { "Transform", "move", { "pos", "rot", "scale" }, function() return true end },
  { "Look", "sphere", { "shape", "mesh", "color", "alpha", "metal", "rough", "glow", "texture", "tile", "unlit" }, function(g) return g("shape") ~= "none" end },
  { "Physics", "cube", { "body", "density", "friction", "bounce", "damping", "gravity", "lock" }, function(g) return g("body") ~= "none" end },
  { "Light", "light", { "light", "range" }, function(g) return g("light") > 0 end },
  { "Camera", "camera", { "camera", "fov" }, function(g) return g("camera") ~= "none" end },
  { "Script", "code", { "script" }, function(g) return g("script") ~= "" end },
  { "More", "sliders", { "tags", "parent", "visible" }, function() return false end },
}
local SLIDERS = { alpha = true, metal = true, rough = true, friction = true, bounce = true }
local NAMES = { pos = "Position", rot = "Rotation", scale = "Size", fov = "View angle", rough = "Roughness", metal = "Metal", sky_top = "Sky", sky_bottom = "Horizon", sun_color = "Sun color", sun_power = "Sun power", sun = "Sun from" }
local function pretty(n) return NAMES[n] or (n:sub(1, 1):upper() .. n:sub(2)):gsub("_", " ") end

local function icon_for(id, shape)
  if ed.get(id, "camera") ~= "none" then return "camera", "#5b9dff" end
  if ed.get(id, "light") > 0 then return "light", "#ffc53d" end
  if ed.get(id, "body") == "trigger" and ed.get(id, "script") == "" then return "zone", "#7ddc6a" end
  return ({ none = "empty", box = "cube", sphere = "sphere", capsule = "sphere", cylinder = "cylinder", cone = "mesh", plane = "scene", sprite = "image", mesh = "mesh" })[shape], SOFT
end

local film = nil                          -- the timeline as it is now
local function track_of(entity, prop)
  for _, t in ipairs(film.tracks) do if t.entity == entity and t.prop == prop then return t end end
end
local function key_at(t, at) if t then for _, k in ipairs(t.keys) do if math.abs(k.at - at) < 0.02 then return k end end end end

-- Sets a property. One that has keys gets its key at this time, as when recording.
local function change(id, prop, v)
  ed.set(id, prop, v)
  local name = ed.get(id, "name")
  if track_of(name, prop) then ed.key(name, prop, film.time) end
end

-- Panels --------------------------------------------------------------------------
local function top()
  -- The project, on the left.
  local w = 60 + text_width(st.scene, 12)
  panel(GAP, GAP, LEFT, 42)
  icon("drop", GAP + 11, GAP + 10, 22, ACCENT)
  label("Bloodplay", GAP + 39, GAP + 5, 13, INK, nil, 0.8)
  label(fit(st.scene:gsub("^scenes/", ""):gsub("%.json$", ""), 90, 11), GAP + 39, GAP + 21, 11, FAINT)
  if tool_button("undo", GAP + LEFT - 64, GAP + 7, false, "Undo  ctrl Z", 28) then ed.undo() end
  if tool_button("redo", GAP + LEFT - 35, GAP + 7, false, "Redo  ctrl shift Z", 28) then ed.redo() end

  -- The tools, in the middle.
  local x = W / 2 - 126
  panel(x, GAP, 252, 42, 14)
  if tool_button("move", x + 6, GAP + 6, tool == "move", "Move  W") then tool = "move" end
  if tool_button("turn", x + 40, GAP + 6, tool == "turn", "Turn  E") then tool = "turn" end
  if tool_button("size", x + 74, GAP + 6, tool == "size", "Size  R") then tool = "size" end
  rect(x + 111, GAP + 12, 1, 18, EDGE, 0.12)
  local adding = popup and popup.kind == "add"
  if tool_button("plus", x + 119, GAP + 6, adding, "Add  A") then popup = { kind = "add", x = x + 62, y = GAP + 50, w = 236, h = 248 } end
  local hot = over(x + 158, GAP + 6, 88, 30)
  rect(x + 158, GAP + 6, 88, 30, ACCENT, hot and 1 or 0.9, 9)
  icon("play", x + 173, GAP + 13, 16, "#ffffff"); label("Play", x + 196, GAP + 12, 13, "#ffffff", nil, 0.8)
  if hot then tip = { "Play  P", x + 202, GAP + 44 }; if pressed("mouse1") then ed.run("play") end end
end

local function tree(bottom)
  local x, y, h = GAP, GAP * 2 + 42, bottom - GAP * 2 - 42
  panel(x, y, LEFT, h)
  icon("search", x + 16, y + 14, 13, FAINT)
  field("find", x + 8, y + 9, LEFT - 16, find_text, function(t) find_text = t end, "      Search", true)
  if find_text == "" and not (typing and typing.id == "find") then icon("search", x + 16, y + 13.5, 13, FAINT) end
  local list = {}
  for _, e in ipairs(ed.entities()) do if find_text == "" or e.name:lower():find(find_text:lower(), 1, true) then list[#list + 1] = e end end
  local top_, tall = y + 40, h - 46
  wheel("tree", x, top_, LEFT, tall, #list * ROW)
  begin_area(x, top_, LEFT, tall)
  for i, e in ipairs(list) do
    local yy = top_ + (i - 1) * ROW - scroll.tree
    if yy > top_ - ROW and yy < top_ + tall then
      local on = e.id == st.selected
      local hot = over(x + 6, yy, LEFT - 12, ROW) and hover(x, top_, LEFT, tall)
      if on then rect(x + 6, yy, LEFT - 12, ROW - 2, ACCENT, 0.9, 7) elseif hot then rect(x + 6, yy, LEFT - 12, ROW - 2, HOVER, 1, 7) end
      local pic, color = icon_for(e.id, e.shape)
      local ix = x + 14 + (e.parent ~= "" and 14 or 0)
      local seen = ed.get(e.id, "visible")
      icon(pic, ix, yy + 4.5, 15, on and "#ffffff" or color, seen and 1 or 0.4)
      text(fit(e.name, LEFT - 74, 12.5), ix + 23, yy + 4, 12.5, on and "#ffffff" or INK, "left", seen and 1 or 0.45)
      if hot or not seen then
        icon(seen and "eye" or "eye_off", x + LEFT - 30, yy + 5, 14, on and "#ffffff" or SOFT)
        if hot and hover(x + LEFT - 34, yy, 24, ROW) and pressed("mouse1") then ed.mark(); ed.set(e.id, "visible", not seen); hot = false end
      end
      if hot and pressed("mouse1") then ed.select(e.id); typing = nil end
    end
  end
  end_area()
  if #list == 0 then label("Nothing here", x + LEFT / 2, top_ + 16, 12, FAINT, "center") end
end

-- One property. Gives back how high it was.
local function property(p, x, y, w, id, get, set, name)
  local v, slot = get(p.name), id .. "." .. p.name
  local fx, fw = x + 82, w - 82
  local hot = over(x, y, 80, ROW)
  -- A diamond for the timeline, once it is in use.
  if name and dock == "timeline" and p.name ~= "name" and p.name ~= "parent" and p.name ~= "script" then
    local t = track_of(name, p.name)
    local here = key_at(t, film.time)
    local on_key = over(x - 12, y + 2, 16, 18)
    icon("key", x - 11, y + 5, 11, (here or on_key) and ACCENT or t and SOFT or FAINT)
    if on_key then
      tip = { here and "Remove key" or "Add key at this time", x, y + 26 }
      if pressed("mouse1") then ed.mark(); if here then ed.unkey(name, p.name, film.time) else ed.key(name, p.name, film.time) end end
    end
    x = x + 6
  end
  label(fit(pretty(p.name), 74, 12), x, y + 3.5, 12, hot and INK or SOFT)
  if hot then tip = { p.doc, x - 14, y + 11, "right" } end
  if p.kind == "vec3" then
    local cw = (fw - 8) / 3
    for i = 1, 3 do
      number(slot .. i, fx + (i - 1) * (cw + 4), y, cw, v[i], function(n)
        local now = get(p.name)
        if p.name == "scale" and key("ctrl") and now[i] ~= 0 then local k = n / now[i]; now = { now[1] * k, now[2] * k, now[3] * k } else now[i] = n end
        set(p.name, now)
      end)
      rect(fx + (i - 1) * (cw + 4) + 2, y + 6, 2, ROW - 16, ({ X, Y, Z })[i], 1, 1)
    end
  elseif p.kind == "num" then number(slot, fx, y, fw, v, function(n) set(p.name, n) end, nil, nil, SLIDERS[p.name])
  elseif p.kind == "bool" then if switch(fx, y + 1, v) then ed.mark(); set(p.name, not v) end
  elseif p.kind == "choice" then
    local on = over(fx, y, fw, ROW - 4)
    rect(fx, y, fw, ROW - 4, on and HOVER or RAISED, 1, 6)
    label(pretty(v), fx + 8, y + 3.5, 12); icon("down", fx + fw - 18, y + 5, 12, SOFT)
    if on and pressed("mouse1") then popup = { kind = "choice", x = fx, y = y + ROW, w = fw, h = #p.choices * 24 + 8, choices = p.choices, now = v, pick = function(c) ed.mark(); set(p.name, c) end } end
  elseif p.kind == "color" then
    rect(fx, y, 22, ROW - 4, v, 1, 6); outline(fx, y, 22, ROW - 4, EDGE, 0.15, 6, 1)
    if click(fx, y, 22, ROW - 4) then popup = { kind = "color", x = fx - 40, y = y + ROW, w = 204, h = 108, pick = function(c) ed.mark(); set(p.name, c) end } end
    field(slot, fx + 27, y, fw - 27, v, function(t) ed.mark(); set(p.name, t) end)
  else
    local hint = ({ script = "scripts/name.lua", texture = "assets/name.png", mesh = "assets/name.obj", parent = "None", tags = "None" })[p.name]
    field(slot, fx, y, fw, v, function(t) ed.mark(); set(p.name, t) end, hint)
  end
end

local tall_inspect = 0
local function inspector()
  local x, y, h = W - RIGHT - GAP, GAP, 720 - GAP * 2
  panel(x, y, RIGHT, h)
  local id = st.selected
  local chosen = id ~= 0 and ed.get(id, "name")
  local props, parts, get, set = {}, {}, ed.setting, function(n, v) ed.setting(n, v) end
  if chosen then
    get, set = function(n) return ed.get(id, n) end, function(n, v) change(id, n, v) end
    for _, p in ipairs(ed.props()) do props[p.name] = p end
    parts = PARTS
    local pic, color = icon_for(id, ed.get(id, "shape"))
    rect(x + 12, y + 12, 32, 32, RAISED, 1, 9); icon(pic, x + 19, y + 19, 18, color)
    field(id .. ".name", x + 50, y + 17, RIGHT - 122, chosen, function(t) if t ~= "" then ed.mark(); ed.set(id, "name", t) end end)
    if tool_button("copy", x + RIGHT - 66, y + 15, false, "Copy  ctrl D", 26) then ed.run("copy") end
    if tool_button("trash", x + RIGHT - 38, y + 15, false, "Delete", 26) then ed.run("delete") return end
  else
    local order = {}
    for _, p in ipairs(ed.settings()) do
      props[p.name] = p
      if not order[p.group] then order[p.group] = { pretty(p.group), ({ world = "cube", light = "light", sky = "image", post = "camera" })[p.group] or "sliders", {}, function() return true end }; parts[#parts + 1] = order[p.group] end
      local names = order[p.group][3]; names[#names + 1] = p.name
    end
    rect(x + 12, y + 12, 32, 32, RAISED, 1, 9); icon("scene", x + 19, y + 19, 18, SOFT)
    label("Scene", x + 54, y + 13, 14, INK, nil, 0.8); label("Select something to edit it", x + 54, y + 31, 11, FAINT)
  end

  local top_, tall = y + 54, h - 62
  wheel("inspect", x, top_, RIGHT, tall, tall_inspect)
  begin_area(x, top_, RIGHT, tall)
  local yy = top_ - scroll.inspect
  for _, part in ipairs(parts) do
    local slot = (chosen and "e" or "s") .. part[1]
    local used = part[4](get)
    local shown = open[slot]
    if shown == nil then shown = used end
    rect(x + 12, yy, RIGHT - 24, 1, EDGE, 0.06)
    local hot = over(x + 6, yy + 2, RIGHT - 12, 28) and hover(x, top_, RIGHT, tall)
    icon(part[2], x + 14, yy + 8.5, 15, used and INK or FAINT)
    label(part[1], x + 37, yy + 8, 12.5, (used or hot) and INK or SOFT, nil, 0.6)
    icon(shown and "down" or "right", x + RIGHT - 28, yy + 10, 12, hot and INK or FAINT)
    if hot and pressed("mouse1") then open[slot] = not shown end
    yy = yy + 33
    if shown then
      for _, n in ipairs(part[3]) do
        -- What has no meaning yet stays out of sight.
        local skip = (n == "mesh" and get("shape") ~= "mesh") or (n == "tile" and get("texture") == "")
        if not skip then
          if yy > top_ - ROW and yy < top_ + tall then property(props[n], x + 16, yy, RIGHT - 30, id, get, set, chosen) end
          yy = yy + ROW
        end
      end
      yy = yy + 8
    end
  end
  end_area()
  tall_inspect = yy + scroll.inspect - top_
end

-- The dock ---------------------------------------------------------------------------
local function assets(x, y, w, h)
  local KIND = { json = { "scene", "#8a6bff" }, lua = { "code", "#7ddc6a" }, png = { "image", "#5b9dff" }, jpg = { "image", "#5b9dff" }, obj = { "mesh", "#ffc53d" }, wav = { "sound", "#ff7ac6" } }
  local list = {}
  for _, f in ipairs(ed.files()) do
    local ext = f:match("%.(%w+)$")
    if KIND[ext] and (ext ~= "json" or f:match("^scenes/")) and f ~= "editor.lua" then list[#list + 1] = { f, ext } end
  end
  local across = math.floor((w - 16) / 92)
  wheel("assets", x, y, w, h, math.ceil(#list / across) * 84 + 8)
  begin_area(x, y, w, h)
  for i, f in ipairs(list) do
    local tx, ty = x + 10 + ((i - 1) % across) * 92, y + 4 + math.floor((i - 1) / across) * 84 - scroll.assets
    local hot = over(tx, ty, 86, 78) and hover(x, y, w, h)
    local k = KIND[f[2]]
    rect(tx, ty, 86, 78, hot and HOVER or RAISED, 1, 9)
    if f[1] == st.scene then outline(tx, ty, 86, 78, ACCENT, 1, 9, 1.5) end
    icon(k[1], tx + 30, ty + 14, 26, k[2])
    label(fit(f[1]:match("([^/]+)%.%w+$"), 76, 11.5), tx + 43, ty + 53, 11.5, INK, "center")
    if hot then
      local target = st.selected ~= 0 and ed.get(st.selected, "name")
      local what = f[2] == "json" and "Open this scene" or f[2] == "wav" and "Listen" or f[2] == "lua" and (target and "Use as script of " .. target or "Open in your text editor")
        or target and "Use on " .. target or f[2] == "obj" and "Add to the scene" or "Select an entity to use it on"
      tip = { what, tx + 43, ty - 24 }
      if pressed("mouse1") then
        if f[2] == "json" then ed.run("open", f[1])
        elseif f[2] == "wav" then sound(f[1])
        elseif f[2] == "lua" then if target then ed.mark(); ed.set(st.selected, "script", f[1]) else ed.run("reveal", f[1]) end
        elseif f[2] == "obj" and not target then ed.run("add", '{"name":"model","shape":"mesh","mesh":"' .. f[1] .. '"}')
        elseif target then ed.mark(); if f[2] == "obj" then ed.set(st.selected, "shape", "mesh"); ed.set(st.selected, "mesh", f[1]) else ed.set(st.selected, "texture", f[1]) end end
      end
    end
  end
  end_area()
end

local function console(x, y, w, h)
  local rows = {}
  for _, e in ipairs(st.errors) do rows[#rows + 1] = { e, true } end
  for _, l in ipairs(st.log) do rows[#rows + 1] = { l, false } end
  if #rows == 0 then label("Nothing to report. print(..) in a script shows up here.", x + w / 2, y + h / 2 - 12, 12.5, FAINT, "center") return end
  wheel("console", x, y, w, h, #rows * 22 + 8)
  begin_area(x, y, w, h)
  for i, r in ipairs(rows) do
    local yy = y + (i - 1) * 22 - scroll.console
    if r[2] then icon("warning", x + 14, yy + 3, 13, ACCENT) end
    label(fit(r[1], w - 50, 12), x + 34, yy + 2, 12, r[2] and "#ff8c9a" or SOFT)
  end
  end_area()
end

local running = false                     -- the timeline plays in the editor
local function seek(t) ed.seek(clamp(t, 0, math.max(film.length, 0))) end

local function timeline(x, y, w, h)
  local names, span = 150, math.max(film.length, 1)
  local x0, x1 = x + names + 14, x + w - 18
  local function at_x(t) return x0 + t / span * (x1 - x0) end
  local function time_at(px) return clamp(math.floor((px - x0) / (x1 - x0) * span * 20 + 0.5) / 20, 0, span) end

  if tool_button(running and "pause" or "play", x + 10, y, running, "Play the film", 26) then
    if film.length == 0 then ed.length(5) end
    if film.time >= film.length - 0.01 then seek(0) end
    running = not running
  end
  if tool_button("camera", x + 40, y, through, "Look through its cameras", 26) then through = not through end
  if tool_button("film", x + 70, y, false, "Render to a video", 26) then ed.run("film") end
  label(string.format("%.2f", film.time), x + 104, y + 5, 12, INK)

  -- The ruler.
  local step = span <= 12 and 1 or span <= 40 and 5 or 10
  for t = 0, span, step do
    rect(at_x(t), y + 16, 1, 8, EDGE, 0.2)
    label(t .. "s", at_x(t), y, 10.5, FAINT, "center")
  end
  rect(x0, y + 24, x1 - x0, 1, EDGE, 0.1)
  if click(x0 - 6, y - 4, x1 - x0 + 24, 28) then drag = { id = "playhead" }; running = false end
  if drag and drag.id == "playhead" then seek(time_at(m.x)); if not key("mouse1") then drag = nil end end

  local top_ = y + 30
  local count = #film.tracks
  scroll.film = scroll.film or 0
  wheel("film", x, top_, w, h - 30, count * 24 + 30)
  begin_area(x, top_, w, h - 30)
  for i, t in ipairs(film.tracks) do
    local yy = top_ + (i - 1) * 24 - scroll.film
    label(fit(t.entity == "" and pretty(t.prop) or t.entity .. "  " .. pretty(t.prop):lower(), names - 14, 12), x + 14, yy + 3, 12, SOFT)
    rect(x0, yy + 3, x1 - x0, 17, RAISED, 1, 5)
    for n, k in ipairs(t.keys) do
      local kx = at_x(k.at)
      if k.value ~= "" and t.entity == "" then
        local till = at_x(t.keys[n + 1] and t.keys[n + 1].at or span)
        rect(kx, yy + 4, math.max(till - kx - 2, 4), 15, t.prop == "cut" and "#5b9dff" or "#8a6bff", 0.35, 4)
        label(fit(k.value, math.max(till - kx - 18, 6), 10.5), kx + 10, yy + 5, 10.5, INK)
      end
      local id = t.entity .. "/" .. t.prop
      local hot = over(kx - 7, yy + 2, 14, 19)
      local mine = drag and drag.id == id and math.abs(drag.at - k.at) < 0.001
      icon("key", kx - 6, yy + 5.5, 12, (hot or mine) and ACCENT or INK)
      if hot then
        tip = { "Drag to move, right click to remove", kx, yy - 24 }
        if pressed("mouse1") then ed.mark(); drag = { id = id, at = k.at, entity = t.entity, prop = t.prop }
        elseif pressed("mouse2") then ed.mark(); ed.unkey(t.entity, t.prop, k.at) end
      end
    end
  end
  if count == 0 then label("Select something and click the diamonds next to its properties to make keys.", (x0 + x1) / 2, top_ + 14, 12, FAINT, "center") end
  end_area()
  if drag and drag.prop then
    local to = time_at(m.x)
    if math.abs(to - drag.at) > 0.01 then ed.move_key(drag.entity, drag.prop, drag.at, to); drag.at = to end
    if not key("mouse1") then drag = nil end
  end
  local px = at_x(film.time)
  rect(px - 0.75, y + 14, 1.5, h - 16, ACCENT); rect(px - 5, y + 10, 10, 10, ACCENT, 1, 5)
end

local function dock_panel()
  local x, w = LEFT + GAP * 2, W - LEFT - RIGHT - GAP * 4
  local TABS = { { "assets", "folder", "Assets" }, { "timeline", "film", "Timeline" }, { "console", "console", "Console" } }
  local h = dock and 218 or 38
  local y = 720 - GAP - h
  if dock then panel(x, y, w, h) else x, w = x + w / 2 - 146, 292; panel(x, y, w, h) end
  for i, t in ipairs(TABS) do
    local tx = x + 6 + (i - 1) * 94
    local on, hot = dock == t[1], over(tx, y + 5, 92, 28)
    if on then rect(tx, y + 5, 92, 28, HOVER, 1, 8) elseif hot then rect(tx, y + 5, 92, 28, RAISED, 1, 8) end
    icon(t[2], tx + 10, y + 12, 14, on and ACCENT or SOFT)
    label(t[3], tx + 31, y + 10.5, 12, (on or hot) and INK or SOFT)
    if t[1] == "console" and #st.errors > 0 then rect(tx + 80, y + 9, 7, 7, ACCENT, 1, 3.5) end
    if hot and pressed("mouse1") then dock = not on and t[1] or nil; if dock ~= "timeline" then running, through = false, false end end
  end
  if dock == "timeline" then
    label("Length", x + w - 118, y + 10.5, 12, SOFT)
    number("length", x + w - 70, y + 8, 58, film.length, function(n) ed.length(n) end)
  elseif dock == "assets" then 
    for i, what in ipairs { "script", "scene" } do
      local bx = x + w - 178 + (i - 1) * 88
      local hot = over(bx, y + 7, 82, 24)
      rect(bx, y + 7, 82, 24, hot and HOVER or RAISED, 1, 7)
      icon("plus", bx + 9, y + 13, 12, hot and INK or SOFT); label(pretty(what), bx + 27, y + 10.5, 12, hot and INK or SOFT)
      if hot and pressed("mouse1") then ed.run("new", what) end
    end
  elseif dock == "console" and tool_button("trash", x + w - 34, y + 7, false, "Clear", 24) then ed.run("clear") end
  if dock then ({ assets = assets, timeline = timeline, console = console })[dock](x, y + 42, w, h - 50) end
  return y
end

-- Menus -------------------------------------------------------------------------------
local function place()
  local x, y, z, pitch, yaw = ed.camera()
  local r, q = math.rad(yaw), math.rad(pitch)
  local d = pitch < -5 and math.min(y / -math.sin(q), 16) or 9
  return math.floor((x - math.sin(r) * math.cos(q) * d) * 2) / 2, math.floor((z - math.cos(r) * math.cos(q) * d) * 2) / 2
end

local function menus()
  if not popup then return end
  local p = popup
  p.inside = true
  p.x, p.y = clamp(p.x, 8, W - p.w - 8), clamp(p.y, 8, 712 - p.h)
  panel(p.x, p.y, p.w, p.h, 12)
  if p.kind == "add" then
    for i, a in ipairs(ADD) do
      local x, y = p.x + 8 + ((i - 1) % 3) * 74, p.y + 8 + math.floor((i - 1) / 3) * 59
      local hot = over(x, y, 72, 56)
      if hot then rect(x, y, 72, 56, HOVER, 1, 9) end
      icon(a[1], x + 25, y + 8, 22, hot and ACCENT or SOFT); label(a[2], x + 36, y + 35, 11.5, INK, "center")
      if hot and pressed("mouse1") then
        local px, pz = place()
        ed.run("add", a[3]:format(string.format("%.1f, %.1f, %.1f", px, a[2] == "Floor" and -0.5 or 0.5, pz)))
        popup = nil return
      end
    end
  elseif p.kind == "choice" then
    for i, c in ipairs(p.choices) do
      local y = p.y + 4 + (i - 1) * 24
      local hot = over(p.x + 4, y, p.w - 8, 24)
      if hot then rect(p.x + 4, y, p.w - 8, 24, HOVER, 1, 7) end
      label(pretty(c), p.x + 13, y + 4, 12, c == p.now and ACCENT or INK)
      if hot and pressed("mouse1") then p.pick(c); popup = nil return end
    end
  elseif p.kind == "color" then
    for i, c in ipairs(SWATCHES) do
      local x, y = p.x + 10 + ((i - 1) % 8) * 23.4, p.y + 12 + math.floor((i - 1) / 8) * 25
      rect(x, y, 20, 20, c, 1, 6); outline(x, y, 20, 20, EDGE, over(x, y, 20, 20) and 1 or 0.12, 6, 1)
      if click(x, y, 20, 20) then p.pick(c); popup = nil return end
    end
    -- A strip with all hues.
    for i = 0, 45 do
      local h = i / 46 * 6
      local f = function(n) local k = (n + h) % 6; return clamp(math.floor(255 * (1 - 0.8 * math.max(0, math.min(k, 4 - k, 1)))), 0, 255) end
      local c = string.format("#%02x%02x%02x", f(5), f(3), f(1))
      rect(p.x + 10 + i * 4, p.y + 72, 4.4, 24, c)
      if click(p.x + 10 + i * 4, p.y + 72, 4, 24) then p.pick(c); popup = nil return end
    end
  end
  if pressed("escape") or (pressed("mouse1") and not hover(p.x, p.y, p.w, p.h) and p.old) then popup = nil return end
  p.old, p.inside = true, false
  blocked = true
end

local function tooltip()
  if not tip or drag then return end
  local w = text_width(tip[1], 11.5) + 18
  local x = tip[4] == "right" and tip[2] - w or clamp(tip[2] - w / 2, 6, W - w - 6)
  shadow(x, tip[3] + 2, w, 23, 7, 8, 0.35); rect(x, tip[3], w, 23, "#2f3036", 1, 7)
  label(tip[1], x + 9, tip[3] + 4, 11.5, INK)
end

local function toast()
  if dock == "console" or #st.errors == 0 then return end
  local s = fit(st.errors[#st.errors], 460, 12)
  local w = text_width(s, 12) + 48
  local x, y = W / 2 - w / 2, st.playing and 24 or 66
  panel(x, y, w, 32, 10)
  icon("warning", x + 13, y + 8.5, 14, ACCENT); label(s, x + 34, y + 7.5, 12, "#ffb3bd")
  if hover(x, y, w, 32) and pressed("mouse1") and not st.playing then dock = "console" end
end

-- The view -------------------------------------------------------------------------------
local AXES = { { 1, 0, 0, X }, { 0, 1, 0, Y }, { 0, 0, 1, Z } }
local PROP = { move = "pos", turn = "rot", size = "scale" }

local function gizmo()
  local id = st.selected
  local p = id ~= 0 and ed.get(id, "pos")
  local x, y, z = ed.camera()
  if not p or not x then return false end
  local far = math.sqrt((x - p[1]) ^ 2 + (y - p[2]) ^ 2 + (z - p[3]) ^ 2) * 0.14
  local x0, y0 = _project(p[1], p[2], p[3])
  if not x0 then return false end
  local found = false
  for i, a in ipairs(AXES) do
    local x1, y1 = _project(p[1] + a[1] * far, p[2] + a[2] * far, p[3] + a[3] * far)
    if x1 then
      local dx, dy = x1 - x0, y1 - y0
      local len2 = math.max(dx * dx + dy * dy, 1)
      local t = clamp(((m.x - x0) * dx + (m.y - y0) * dy) / len2, 0, 1)
      local near = not blocked and not drag and (m.x - x0 - dx * t) ^ 2 + (m.y - y0 - dy * t) ^ 2 < 70 and t > 0.18
      local on = near or (drag and drag.axis == i)
      line(x0, y0, x1, y1, a[4], on and 4.5 or 2.6)
      local r = on and 8 or 6
      rect(x1 - r, y1 - r, r * 2, r * 2, a[4], 1, tool == "size" and 2.5 or r)
      if near then
        found = true
        if pressed("mouse1") then
          ed.mark()
          drag = { axis = i, x = m.x, y = m.y, dx = dx / len2 * far, dy = dy / len2 * far, from = ed.get(id, PROP[tool]) }
        end
      end
    end
  end
  rect(x0 - 3.5, y0 - 3.5, 7, 7, "#ffffff", 1, 3.5)
  if drag and drag.axis then
    local d = (m.x - drag.x) * drag.dx + (m.y - drag.y) * drag.dy
    local v, free = { drag.from[1], drag.from[2], drag.from[3] }, key("shift")
    if tool == "turn" then d = (m.x - drag.x) * 0.5; if not free then d = math.floor(d / 15 + 0.5) * 15 end
    elseif not free then d = math.floor(d * 4 + 0.5) / 4 end
    v[drag.axis] = tool == "size" and math.max(v[drag.axis] + d, 0.05) or v[drag.axis] + d
    change(id, PROP[tool], v)
    if not key("mouse1") then drag = nil end
    return true
  end
  return found
end

-- Lamps, cameras and empty entities have no shape, so they show as icons.
local function marks()
  for _, e in ipairs(ed.entities()) do
    if e.shape == "none" then
      local p = ed.get(e.id, "pos")
      local x, y = _project(p[1], p[2], p[3])
      if x and e.id ~= st.selected then
        local pic, color = icon_for(e.id, e.shape)
        rect(x - 13, y - 13, 26, 26, PANEL, 0.75, 13); icon(pic, x - 7.5, y - 7.5, 15, color)
        if not blocked and not drag and hover(x - 13, y - 13, 26, 26) and pressed("mouse1") then ed.select(e.id) return true end
      end
    end
  end
  return false
end

local function fly(dt)
  local x, y, z, pitch, yaw = ed.camera()
  if not x then return end
  if pressed("mouse2") and not blocked then hold_look = true elseif not key("mouse2") then hold_look = false end
  local r, q = math.rad(yaw), math.rad(pitch)
  local f = { -math.sin(r) * math.cos(q), math.sin(q), -math.cos(r) * math.cos(q) }
  if hold_look then
    pitch, yaw = pitch - m.dy * 0.25, yaw - m.dx * 0.25
    local s = (key("shift") and 25 or 9) * dt
    local ahead, side, up = axis("s", "w") * s, axis("a", "d") * s, axis("q", "e") * s
    x, y, z = x + f[1] * ahead + math.cos(r) * side, y + f[2] * ahead + up, z + f[3] * ahead - math.sin(r) * side
  elseif key("mouse3") and not blocked then
    local s = 0.015
    x, y, z = x - math.cos(r) * m.dx * s, y + m.dy * s, z + math.sin(r) * m.dx * s
  end
  if not blocked and m.wheel ~= 0 then x, y, z = x + f[1] * m.wheel, y + f[2] * m.wheel, z + f[3] * m.wheel end
  if pressed("f") and not typing and st.selected ~= 0 then
    local p, s = ed.get(st.selected, "pos"), ed.get(st.selected, "scale")
    local d = 4 + math.max(s[1], s[2], s[3]) * 1.3
    x, y, z = p[1] - f[1] * d, p[2] - f[2] * d, p[3] - f[3] * d
  end
  ed.camera(x, y, z, pitch, yaw)
end

-- Every tick --------------------------------------------------------------------------------
local function playing()
  -- The game has the whole screen. Only a small bar is left.
  if not hold then hold = { ed.camera() }; ed.camera(false) end
  local x = W / 2 - 41
  panel(x, 720 - 50, 82, 40, 13)
  if tool_button("stop", x + 6, 675, true, nil) or pressed("escape") then lock_mouse(false); ed.run("stop") end
  if tool_button(st.paused and "play" or "pause", x + 45, 675, false, nil) then ed.run("pause") end
  toast()
end

function draw(dt)
  clock = clock + dt
  W, m, st, film, blocked, tip = screen(), mouse(), ed.state(), ed.timeline(), false, nil
  if st.playing then playing() return end

  if running then
    seek(film.time + dt)
    if film.time + dt >= film.length then running = false end
  end
  if through and not hold then hold = { ed.camera() }; ed.camera(false)
  elseif not through and hold and hold[1] then ed.camera(hold[1], hold[2], hold[3], hold[4], hold[5]); hold = nil end

  local was_typing = typing ~= nil
  take_keys()
  -- The panels are drawn over the marks and handles, but know first whether they have the pointer.
  local folded = 720 - GAP - (dock and 218 or 38)
  local wide = W - LEFT - RIGHT - GAP * 4
  blocked = popup ~= nil or hover(0, 0, LEFT + GAP, 720) or hover(W - RIGHT - GAP, 0, RIGHT + GAP, 720) or hover(W / 2 - 126, 0, 252, 60)
    or (dock and hover(LEFT + GAP * 2, folded, wide, 230) or not dock and hover(LEFT + GAP * 2 + wide / 2 - 146, folded, 292, 50))
  local busy = drag ~= nil
  fly(dt)
  local used = through or marks() or gizmo()
  local free = not blocked and not used and not busy
  if free and pressed("mouse1") then typing = nil; ed.select(ed.pick(m.x, m.y)) end

  tree(720 - GAP)
  inspector()
  top()
  dock_panel()
  toast()
  menus()
  tooltip()

  if was_typing or typing or popup then return end
  if key("ctrl") then
    if pressed("z") then if key("shift") then ed.redo() else ed.undo() end end
    if pressed("d") then ed.run("copy") end
    if pressed("s") then ed.run("save") end
    return
  end
  if not key("mouse2") then
    if pressed("w") then tool = "move" elseif pressed("e") then tool = "turn" elseif pressed("r") then tool = "size" end
    if pressed("a") then popup = { kind = "add", x = W / 2 - 64, y = GAP + 50, w = 236, h = 248 } end
  end
  if pressed("p") then ed.run("play") end
  if (pressed("backspace") or pressed("delete")) and st.selected ~= 0 then ed.run("delete") end
end
