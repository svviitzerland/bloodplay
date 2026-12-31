<h1 align="center">🩸 Bloodplay</h1>
<p align="center"><b>A game engine written in Blood.</b><br>Make games and films in a real editor, together with AI.</p>

![The editor](docs/editor.png)

Every frame here is drawn in Blood. The engine, renderer and editor window are written in [Blood](https://github.com/anomalyco/blood), and your game pumps through it as plain JSON and Lua. No project wizard, no compile step, no import queue. Save a file and the running game changes.

> Version 0.1. It is young, Blood itself is too, and it has only been run on macOS so far.

## First blood

```sh
git clone --recursive https://github.com/svviitzerland/bloodplay.git && cd bloodplay
blood build bloodplay.main -o bin/bloodplay     # needs Blood 0.0.28

bin/bloodplay new mygame
bin/bloodplay edit mygame
```

Press **P** to play and **Escape** to stop.

| | |
| --- | --- |
| Look around | hold the right mouse button, WASD, Q and E |
| Move, turn, size | W, E, R, then drag the handles |
| Add | A |
| Focus on what is selected | F |
| Copy, undo, redo | ctrl D, ctrl Z, ctrl shift Z |

## What runs through its veins

- **3D and 2D**: metal and rough materials, sun shadows, lamps, fog, bloom, OBJ meshes, sprites, particles
- **Physics**: rigid bodies, triggers, ray casts
- **Lua scripts**, reloaded while the game runs
- **An editor**: outliner, inspector, handles, assets, console, undo
- **A timeline**: key any property, cut between cameras, captions, fades, sounds
- **Films**: `bloodplay film mygame out.mp4` renders the timeline to a video with sound (needs ffmpeg)

![A film made with the timeline](docs/film.png)

## Made for AI

The editor and an AI work on the same files, at the same time.

- A scene is a short JSON file with one entity per line.
- **The editor is one Lua file.** Ask for another button, panel or a whole new look, and it changes while it is open: put an `editor.lua` in your game, which `bloodplay new` does.
- `bloodplay check` says what is wrong and how to fix it. `bloodplay shot` plays with given keys and saves a picture, without a window.
- `bloodplay mcp` gives those as tools. New games come with an `.mcp.json` and `AGENTS.md`, so agents such as Claude Code find them.

## Examples

`bin/bloodplay edit examples/arena`

- `arena`: a first person shooter with waves
- `flappy`: a 2D game
- `film`: a twelve second film

## What it does not do yet

Skeletal animation, glTF, visual scripting, networking, gamepads, terrain, reflections, and packing a game into one program. Sound is played with the system's player, so there is no 3D sound.

## License

MIT. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for what it stands on.

<p align="center"><i>Written in Blood.</i></p>
