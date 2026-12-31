-- First person: WASD walks, the mouse looks, a click shoots, space jumps.
function start(self)
  self.pitch, self.turn, self.kills, self.hurt = 0, 0, 0, 0
  lock_mouse(true)
end

function update(self, dt)
  local eye, m = find("eye"), mouse()
  self.hurt = math.max(0, self.hurt - dt)
  if self.hp <= 0 then
    if pressed("enter") then restart() end
    self.vx, self.vz = 0, 0
    return
  end
  self.turn = self.turn - m.dx * 0.12
  self.pitch = clamp(self.pitch - m.dy * 0.12, -85, 85)
  local r = math.rad(self.turn)
  local ahead, side = axis("s", "w") + axis("down", "up"), axis("a", "d") + axis("left", "right")
  local way = vec(-math.sin(r) * ahead + math.cos(r) * side, 0, -math.cos(r) * ahead - math.sin(r) * side):norm() * self.speed
  self.vx, self.vz = way.x, way.z
  if pressed("space") and self:grounded() then self.vy = 7; sound("jump") end
  eye.pos = self.pos + vec(0, 0.7, 0)
  eye.rot = { self.pitch, self.turn, 0 }
  if pressed("mouse1") then
    local p = math.rad(self.pitch)
    local dir = vec(-math.sin(r) * math.cos(p), math.sin(p), -math.cos(r) * math.cos(p))
    sound("shoot")
    local h = raycast(eye.pos, dir, 60, self)
    if h then
      burst(h.pos, { count = 14, color = h.entity:has("enemy") and "#ff2440" or "#ffd9a0", speed = 5, size = 0.1 })
      if h.entity:has("enemy") then
        h.entity.hp = h.entity.hp - 1
        h.entity:push(dir * 3)
        if h.entity.hp <= 0 then
          self.kills = self.kills + 1
          burst(h.entity.pos, { count = 50, color = "#ff2440", speed = 9 })
          sound("explode")
          h.entity:destroy()
        end
      end
    end
  end
end

function draw(self)
  local w = screen()
  if self.hurt > 0 then rect(0, 0, w, 720, "#ff0020", self.hurt * 0.5) end
  rect(w / 2 - 2, 358, 4, 4, "#ffffff", 0.9, 2)
  for i = 1, 5 do icon("drop", 24 + (i - 1) * 34, 664, 30, i <= self.hp and "#f0304a" or "#4a4152") end
  text(self.kills .. " down", w - 24, 666, 26, "#ffffff", "right", 1, 0.6)
  if self.hp <= 0 then
    text("You bled out", w / 2, 280, 64, "#ffffff", "center", 1, 1)
    text("Enter to rise again", w / 2, 364, 26, "#ffb3bd", "center")
  end
end
