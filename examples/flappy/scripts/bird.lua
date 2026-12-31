-- Space or a click flaps. Anything it touches ends the game.
function start(self) self.score = 0 end

function update(self, dt)
  if pressed("space") or pressed("mouse1") then
    if self.over then restart() return end
    self.vy = 8.5
    sound("jump")
  end
  if self.y > 6 then self.vy = -1 end
end

function hit(self, other)
  if self.over then return end
  if other:has("point") then self.score = self.score + 1; sound("coin") return end
  self.over = true
  self.vy = 6
  shake(1)
  sound("lose")
  burst(self.pos, { count = 40, color = "#f0304a", speed = 7 })
end

function draw(self)
  text(self.score, screen() / 2, 40, 72, "#ffffff", "center", 1, 1)
  if self.over then text("Space to try again", screen() / 2, 330, 34, "#ffffff", "center", 1, 0.6) end
end
