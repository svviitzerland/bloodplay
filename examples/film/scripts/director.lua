-- The timeline calls `splash` when the drop lands.
function splash()
  burst(vec(0, 0.4, 0), { count = 220, color = "#ff2440", speed = 13, size = 0.22, life = 1.8 })
  shake(1.2)
end
