-- Walks with WASD or the arrows and jumps with space. `speed` and `jump` are vars of the entity, set in the scene.
function start(self)
  self.score = 0
  self.home = self.pos
  self.total = #all("drop")
end

function update(self, dt)
  local x = axis("a", "d") + axis("left", "right")
  local z = axis("w", "s") + axis("up", "down")
  local way = vec(x, 0, z):norm() * self.speed
  self.vx = lerp(self.vx, way.x, 12 * dt)
  self.vz = lerp(self.vz, way.z, 12 * dt)
  if pressed("space") and self:grounded() then
    self.vy = self.jump
    sound("jump")
    burst(self.pos - vec(0, 0.9, 0), { count = 8, color = "#e8cfc4", speed = 2, size = 0.12 })
  end
  if self.y < -10 then
    self.pos, self.vel = self.home, vec()
    sound("lose")
  end
end

function hit(self, other)
  if other:has("drop") then self.score = self.score + 1 end
end

function draw(self)
  text("Blood drops  " .. self.score .. " / " .. self.total, 24, 20, 26, "#ffffff")
  if self.score == self.total then text("All of it. You win!", screen() / 2, 300, 54, "#ffffff", "center") end
end
