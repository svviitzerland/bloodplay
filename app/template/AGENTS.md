# A Bloodplay game

You can build and test this game with files alone. Run `bloodplay docs` for every property and Lua function.

- `scenes/main.json`: the scene. One entity per line, only values that differ from the defaults.
- `scripts/*.lua`: game logic, attached with `"script": "scripts/hero.lua"`.
- `assets/`: `.png`, `.jpg` and `.obj` files (you make the folder), used by path in `texture` and `mesh`.
- `editor.lua`: the interface of the editor itself. Change it to change the editor; delete it to get the default.

An open editor or game takes in every saved file at once. Nothing is compiled.

## How to work

1. Change a file.
2. `bloodplay check .` finds mistakes in all scenes and scripts, and plays each for 2 seconds.
3. `bloodplay shot . /tmp/shot.png --at 2 --keys right:0-1,space:0.5` plays with those keys and saves a picture. Look at it.

With the MCP server (`.mcp.json`) the tools `scene_get`, `entities_set`, `write_file` and `playtest` do the same, and `playtest` shows you the picture.

## Films and cutscenes

A scene can have a `timeline` with keys over time for any property, camera cuts, captions, fades and sounds. `bloodplay docs` shows how, and `bloodplay film . out.mp4` renders it (needs ffmpeg).

## A script

```lua
function start(self) self.hp = self.hp or 3 end          -- once. `vars` of the entity are already on self
function update(self, dt) self.x = self.x + 2 * dt end   -- 60 times a second, before physics
function hit(self, other) if other:has("enemy") then self:destroy() end end  -- touched, or in a trigger
function draw(self) text("HP " .. self.hp, 20, 20, 24) end                   -- on the screen, 720 units high
```

+Y is up, -Z is forward, units are meters and degrees. For a 2D game use an `ortho` camera, `sprite` shapes and `"lock": "2d"`.
