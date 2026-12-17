# Benchmark

Measured in a container with no screen (Ubuntu 24.04, 4 cores, SDL2
2.30 with its software renderer, `SDL_VIDEODRIVER=dummy`), sound off,
with `tools/measure.py`:

```
atmos --emit=exe:/tmp/pingus main
env SDL_VIDEODRIVER=dummy SDL_ATM_MUTE=1 PINGUS_COUNT=1 [PINGUS_FPS=0] \
    [SDL_ATM_KEYS=...] tools/measure.py 10 /tmp/pingus [LEVEL]
```

The frame rate is capped at 40 frames per second, as the original,
unless `PINGUS_FPS=0`. A tick of the world is 20ms; fast forward runs 4
ticks per 20ms.

## The port and the official game

Both measured in the same container, one after the other: the port
(`out/pingus`, from `tst/run.sh`) and the official game,
`Pingus/pingus` at `ffe3851`, built as in `tools/bench/README.md`
(release build, its default `sdl` renderer, window of 800x600, run
with `-s -m --no-cfg-file -w`). Its frame cap is 40 fps, as the port;
`--fps 100000` lifts it. 10 s each.

| Scenario | Port memory | Official memory | Port CPU | Official CPU | Port frames | Official frames |
|----------|-------------|-----------------|----------|--------------|-------------|-----------------|
| Start menu, idle | 41.3 MB | 39.5 MB | 0.97 s | 1.09 s | 396 | 394 |
| Tutorial level (snow7), no input | 37.5 MB | 34.9 MB | 0.88 s | 1.02 s | 397 | 395 |
| Same level, no frame cap | 37.4 MB | 35.0 MB | 9.95 s | 10.01 s | 6850 | 8472 |
| 100 pingus (crowdus013), no input | 37.3 MB | 34.8 MB | 0.92 s | 0.91 s | 397 | 395 |
| Same, no frame cap | 37.3 MB | 34.8 MB | 9.91 s | 10.00 s | 6999 | 8957 |

| | Port | Official |
|-|------|----------|
| Binary, stripped | 1.5 MB | 3.0 MB |

Measured earlier with the port alone (keys are scripted only in the
port, `SDL_ATM_KEYS`):

| Scenario | Peak memory | CPU in 10 s | Frames in 10 s |
|----------|-------------|-------------|----------------|
| 100 pingus, fast forward | 56.8 MB | 1.98 s | 396 |
| Same, fast forward, no frame cap | 57.0 MB | 9.94 s | 4958 |
| 100 pingus, armageddon at 5 s | 62.0 MB | 2.70 s | 395 |

| | |
|-|-|
| Time to the first frame (menu) | 93 ms |
| Time to the first frame of the largest level (crowdus007Asdc, 334 KB) | 141 to 178 ms |
| `X.load` of the largest level | 2 ms (`tools/check.atm`) |
| Build, from the sources | 24 s (the C compiler, `-O2`, one C file) |

## A newer compiler

With `ia-atmos/lang` `b3cf341` (the blocks of tasks as trails in the
frame of their task, with no allocation), the same scenarios, back to
back with the previous build: no measurable difference in memory, CPU,
or frames (the noise between runs is about 10%), and the binary is 8 KB
smaller. The frame time is spent in the software renderer of SDL, not
in the tasks.

## Reading

- Memory: the port uses 1.05x the memory of the official game in the
  menu and 1.07x in a level. The level keeps the ground map as one
  surface of the size of the level, plus its tiles as textures, and the
  collision map.
- CPU at 40 fps: the same as the official game (0.9x to 1.0x); most of
  it is the software renderer of SDL.
- Uncapped, the official game draws 1.2x to 1.3x the frames of the
  port (8472 against 6850 in the tutorial level): the cost of a frame
  of the port is 1.46 ms, of the official game 1.18 ms. The difference
  is a fixed cost per frame, not a cost per pingu: with 100 pingus,
  both games draw as many frames as with a few (6999 and 8957).
- With 100 pingus in fast forward (5 ticks per frame), the port still
  runs 500 frames per second uncapped: about 2 ms per frame for 100
  pingus, their sprites, and 5 ticks of the world.
- The tasks are cheap: a wake of a task costs about 55 ns in a micro
  benchmark (2000 tasks awaiting an event, 1000 events, 0.11 s).
- The first slow case found was the rain: 16 drops per tick, each one a
  task with a sprite. A bug made half of them never end (a sprite of
  one frame that did not loop waited forever), and the cost grew with
  the time. With the fix, a rainy level in fast forward takes 11 ms per
  frame, constant.

## Mechanisms

Occurrences in the Atmos of the game (`engine/`, `game/`, `screens/`,
`main.atm`, no comments), at `63ba506` (PORTS.md section 10):

| Mechanism | Count |
|-----------|-------|
| `await` | 206 |
| `loop on` (an await in a loop) | 68 |
| `watching` | 32 |
| `par :any` | 34 |
| `par` | 12 |
| `spawn` | 151 |
| pools (`tasks()`) | 14 |
| `emit` | 41 |
| `mute` | 5 |
| `defer` | 2 |

The state machines and callbacks they replace are counted per unit in
`doc/state.md`: 46 variables of control in the C++ units of the study,
none in Atmos; after the review of 2026-12-16 none is left (the cache
of the drawing in C is kept as such, #46).

## Defects of the original made impossible

Checks that the original must repeat by hand, where one missing is a
defect, and that the port cannot miss, because there is nothing to
check (`Pingus/pingus` at `ffe3851`, `src/pingus/`):

| The original | Where | In the port |
|--------------|-------|-------------|
| An order to a pingu that died must be refused: `if (status == PS_DEAD)` | `Pingu::request_set_action` | the pingu that leaves is a task that ended: no `emit` reaches it, and the pool no longer holds it |
| Each trap guards its action, `pingu.get_action() != ActionName::SPLASHED` before `set_action`, in 6 places (exit, smasher twice, fake exit, hammer, laser); one that forgets it restarts the action at each tick | `ecs/traps.cpp`, `ecs/objects.cpp` | one filter in the pingu, `await :pingu.set -> filter \{ it.act != act }`: a new trap cannot forget it |
| The phases of a trap are flags and counters reset in the right branch: `smasher.smashing`, `downwards`, `count`; `laser.killing`; `guillotine.killing`; `fake_exit.smashing`; a flag left set blocks the trap | `ecs/traps.cpp` | the phases are a sequence of `await`s in a loop (idle, down, up): the next iteration is the reset |
| The armageddon walks the pingus with an index, `armageddon_count`, skipped over the dead ones | `World::update` | a loop over the pool, which holds only the living pingus |
| The end of the level compares counters after each update | `GoalManager::is_finished`, from `GameSession::update_server` | the last pingu that leaves emits; the counters are only drawn |
