-- Rolls after the player.
function start(self) self.hp = 2; self.wait = 0 end

function update(self, dt)
  local player = find("player")
  self.wait = self.wait - dt
  if not player or player.hp <= 0 then return end
  local d = player.pos - self.pos
  d.y = 0
  local want = d:norm() * self.speed
  self.vx, self.vz = lerp(self.vx, want.x, 3 * dt), lerp(self.vz, want.z, 3 * dt)
  if d:len() < 1.3 and self.wait <= 0 then
    self.wait = 1
    player.hp, player.hurt = player.hp - 1, 0.6
    shake(0.6)
    sound("hit")
  end
end
