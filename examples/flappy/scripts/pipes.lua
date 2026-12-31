-- Makes pairs of pipes with a gap, and moves them to the left.
function start(self) self.wait = 0; self.pipes = {} end

function update(self, dt)
  local bird = find("bird")
  if not bird or bird.over then return end
  self.wait = self.wait - dt
  if self.wait <= 0 then
    self.wait = 1.7
    local mid = rand(-2.2, 2.8)
    local function part(y, h, extra)
      local p = { name = "pipe", tags = "wall", shape = "sprite", pos = { 12, y, 0 }, scale = { 1.5, h, 1 }, color = "#2fa36b", unlit = true, body = "kinematic" }
      for k, v in pairs(extra or {}) do p[k] = v end
      self.pipes[#self.pipes + 1] = spawn(p)
    end
    part(mid + self.gap / 2 + 5, 10)
    part(mid - self.gap / 2 - 5, 10)
    part(mid, self.gap, { tags = "point", body = "trigger", visible = false, scale = { 0.2, self.gap, 1 } })
  end
  local keep = {}
  for _, p in ipairs(self.pipes) do
    p.x = p.x - self.speed * dt
    if p.x < -13 then p:destroy() else keep[#keep + 1] = p end
  end
  self.pipes = keep
end
