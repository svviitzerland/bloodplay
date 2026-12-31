# Bloodplay

A small game engine written in Blood, with an editor that is itself a Lua file. Read `README.md` first.

- `engine/`: scenes, physics, Lua, timeline and the draw list. Pure: no files, windows or GPU. `props.blood` is the one table of properties: JSON, Lua, inspector, timeline, MCP and docs all follow from it, so a new property is one row there plus its use.
- `render/`: draws a `Frame` with bgpu. Shaders are WGSL in `shaders.blood`.
- `app/`: the program `bloodplay`. `template/` is what `bloodplay new` makes, and `template/editor.lua` is the default editor.
- `tools/embed.sh`: run it after any change in `app/template/`. It writes `app/template_data.blood`.
- `tools/fontbake/`: letters and icons. After a change in `icons.blood`: `blood run --release fontbake.main -- tools/fontbake/font/Inter.ttf engine/font_data.blood`
- `vendor/bgpu`: a submodule. Do not edit it.

## Check a change

Run these one after another. Blood commands in one workspace cancel each other.

```sh
blood test engine
blood build bloodplay.main -o bin/bloodplay
for g in examples/*; do bin/bloodplay check $g; done
bin/bloodplay shot examples/arena shot.png --editor --size 1600x900    # and look at it
```

`--editor` takes `--keys` too, so clicks can be tried: `--keys "mouse@640/300:0-1,mouse1:0.5-0.6"`. The screen is 720 units high.

Text for people is short and plain. Errors say what to do.
