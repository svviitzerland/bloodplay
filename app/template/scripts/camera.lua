-- Follows the hero, gently.
function start(self) self.offset = self.pos - find("hero").pos end

function update(self, dt)
  local hero = find("hero")
  if hero then self.pos = self.pos + (hero.pos + self.offset - self.pos) * math.min(5 * dt, 1) end
end
