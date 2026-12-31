-- Sends more enemies each time the last ones are gone.
function start(self) self.wave = 0 end

function update(self, dt)
  if #all("enemy") > 0 then return end
  self.wave = self.wave + 1
  for i = 1, 2 + self.wave * 2 do
    local a = i / (2 + self.wave * 2) * math.pi * 2
    spawn { name = "enemy", tags = "enemy", shape = "sphere", pos = { math.sin(a) * 13, 1, math.cos(a) * 13 - 2 }, scale = { 1.2, 1.2, 1.2 },
      color = "#b01030", rough = 0.25, glow = 0.3, body = "dynamic", friction = 1, damping = 0.5, script = "scripts/enemy.lua", speed = 3 + self.wave * 0.4 }
  end
end
