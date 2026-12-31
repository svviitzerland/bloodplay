-- Floats until the hero takes it.
function start(self) self.base = self.y end

function update(self, dt) self.y = self.base + math.sin(time() * 3 + self.x) * 0.15 end

function hit(self, other)
  if not other:has("hero") then return end
  burst(self.pos, { count = 30, color = "#ff2440", speed = 6 })
  sound("coin")
  shake(0.3)
  self:destroy()
end
