# State variables

`cmp/state.md` of the Céu rewrite classifies the fields of each unit of
the C++ game. This table repeats it, with a third column: what each
variable is in Atmos.

The classes:

- **data**: a value of the game (position, velocity, direction): it
  stays, as a field or a local.
- **control**: only says what to do next (`sound_played`, a phase): it
  is removed, the position in the code holds it.
- **period**: counts frames to act every N updates (`delay_count`): it
  is removed, a loop awaits N ticks (`Ticks(n)`).
- **dual**: data of a sprite that its users read to decide (the frame,
  "is finished"): it is removed from the users, the sprite signals its
  frames (`:sprite.frame [n]`) and terminates when it ends.
- **action**: `set_action(x)`: it is removed, the action returns the
  next one.

The review rule of the port: a `var` that is only read by an `if` or a
`match` to decide what to do next is a state variable, and is either
justified in a comment, or removed.

## Pingu actions

| Unit | Variable (C++) | Class | Céu | Atmos |
|------|----------------|-------|-----|-------|
| Basher | sprite | dual | spawn, reads `frame` | `Sprite`, awaits `:sprite.frame` |
| | basher_c | period | `loop i`, `await dt` x3 | `Ticks(3)` |
| | first_bash | control | var | the first bash before the loop |
| | set_action() | action | `escape` | the result of the task |
| Blocker | sprite | data | spawn | `Sprite` |
| Bomber | sprite | dual | reads `frame` | awaits `:sprite.frame` |
| | particle_thrown, sound_played, gfx_exploded, colmap_exploded | control | sequence | sequence |
| Bridger | walk_sprite, build_sprite | dual | reads `frame`, awaits end | awaits `:sprite.frame`, awaits the sprite |
| | block_build | control | `await` | `await` |
| | bricks | data | var | the loop index; `p.bricks` for the display |
| | mode | control | sequence | sequence |
| Climber | sprite | data | spawn | `Sprite` |
| Digger | delay_count | period | `i%4` | `loop k in 4`, `await :tick` |
| Drown | sprite | dual | awaits end | awaits the sprite |
| Exiter | sound_played | control | on start | on start |
| Faller | faller, tumbler | dual | `await dt until tumbling` | `watching :tick until tumbling(p)` |
| | mover | data | `Mover` signals `ok_collided`, handled a tick later | `move(p)` in the tick, the landing decided at once (the bomber too, in a branch of its `par :any`) |
| Floater | sprite | data | spawn | `Sprite` |
| Jumper | sprite | data | spawn | `Sprite` |
| Laserkill | sprite | dual | awaits end | awaits the sprite |
| Miner | delay_count | period | `i%4`, `i%2` | `await :tick`, `Ticks(3)` |
| Slider | speed | data | var | var |
| Splashed | particle_thrown | control | on start | on start |
| Waiter | countdown | period | var, `-0.025` per update | `Ticks(82)` |
| Walker | floaterlayer | dual | `await dt until fall_action` | `await :tick until p.fall` |

## World objects

| Unit | Variable (C++) | Class | Céu | Atmos |
|------|----------------|-------|-----|-------|
| Spike | surface | dual | awaits | the sprite, in `par :any` with its clock |
| | killing | control | --- | a loop over the ticks of its clock (14 frames of 100 ms): kills at frame 3, rests at 13 |
| Guillotine | sprite_kill_r/l, sprite_idle | dual | awaits | awaits |
| | direction | data | --- | the result of the idle phase |
| | killing | control | --- | sequence: idle, then kill |
| Entrance | last_release | period | var, `game_time` | `Ticks(rate)` |
| | last_direction | control | var `last_was_right` | a loop over `[1, -1]` |
| LaserExit | killing | control | --- | sequence: idle, then zap |
| Smasher | smashing, downwards | control | sequence | sequence |
| | count | period | local | the sprite, one frame per tick |
| Hammer (new) | down, count | control | (none in Céu) | sequence: down, smash, up |
| FakeExit (new) | smashing | control | (none in Céu) | sequence: idle, then smash |
| IceBlock (new) | thickness | data | (none in Céu) | `ice.thick`, drawn |
| | last_contact, finished | control | (none in Céu) | a loop of `par :any`: 1000 ticks with no contact, or a contact again; `return` |
| SwitchDoor (new) | opening, current_height | control, data | (none in Céu) | `await :door.open`; `door.h`, drawn |
| SwitchDoorSwitch (new) | triggered | control | (none in Céu) | sequence: one `await`, then forever |
| Teleporter (new) | clock | dual | (none in Céu) | `loop on :tock` checks the pingus; the sprite restarts on `:tele.go`, under `watching` |

## Particles, panel, game

| Unit | Variable (C++) | Class | Céu | Atmos |
|------|----------------|-------|-----|-------|
| PinguParticle | livetime | period | `loop i in [0->livetime[` | `loop _ in n` |
| | particles | lifespan | pool | pool |
| SmokeParticle | livetime | period | loop | loop |
| SmallMap | scroll_mode | control | --- | `watching :mouse.button.up` |
| SmallMapImage | update_count | period | var | the C map rebuilds on change |
| Playfield | mouse_scrolling | control | --- | `watching :mouse.button.up until it.but == 3` |
| Armageddon | pressed, press_time | control | loop, `watching 1s` | loop, `watching 1s` |
| PauseButton | is_paused | control | var in `input.ceu` | the code position (`mute clock`) |
| FastForward | is_fast_forwarded | control | var in `input.ceu` | the code position of the clock |
| | do_single_step | control | var | `emit :tick` |
| GoalManager | in_armageddon | control | var | `await :game.armageddon` in a branch |
| Pingu | current_action | action | var | the loop; `p.act` published for the label of the playfield |
| | wall_action, fall_action | data | var | `p.wall`, `p.fall` |
| | previous_action | data | var | an argument of the next action |

## Counts

Variables that only decide what to do next (classes control, period,
dual on the side of the users, action), in the units above:

| | C++ | Céu | Atmos |
|-|-----|-----|-------|
| Pingu actions (17) | 24 | 5 (`delay_count` x2, `countdown`, `first_bash`, frames read) | 0 |
| World objects of Céu (10) | 13 | 3 (`last_release`, `last_was_right`, frames read) | 0 |
| Panel and game | 9 | 4 (`is_paused`, `is_fast_forwarded`, `do_single_step`, `in_armageddon`) | 0 |

What remains mutable in Atmos is data, each one listed with the reason:

- `p.act` (`game/pingu/pingu.atm`): the name of the current action,
  written by the loop of actions only for the playfield, which draws it
  under the cursor. No one decides on it: the traps and the orders ask
  the pingu (`pingu.would`, `pingu.order`), and its loop answers from
  the action that runs.
- `var act, prev` in the loop of actions: the result of the previous
  action, which is the next one to run.
- `g.next`: the action selected by the player, which the buttons show.
- velocities, positions, counters of the panel, the frame of a sprite
  (inside the sprite), the thickness of an ice block, the height of a
  door, the letters shown of a story: data that is drawn.
- `late` of the clock: the time not yet given to the world.

## Review against PORTS.md (2026-12-16)

The rule of the author (lang `.claude/plans/PORTS.md`): "State variables
must go!!! Question the ones that remain. Ask. But do not leave them
there." Every `var`, every field set at run time and every C static of
the port was read again.

Removed in this review:

| Where | Variable | Class | Now | Commit |
|-------|----------|-------|-----|--------|
| `screens/options.atm` | `odd`, the fps text alternates each frame | control | two `await :draw` in sequence | `8f80428` |
| `game/game.atm` | `late`, the time not yet given to the world, read by `while late >= 20000` | period | `loop on 20ms`: the timer keeps the remainder; fast forward is the number of ticks per period | `346ce45` |
| `screens/worldmap.atm` | `me.at`, `nil` while the pingu walks, read by the view to decide what a click does; the event `:wm.go` | control | the pingu takes the clicks itself: standing, a click on its dot ends it with that dot, another sets out; walking, a click changes the target | `8105ac2` |
| `game/pingu/actions/slider.atm` | `i`, the steps of a tick | period | `loop in math.ceil(speed)` | `febc89a` |
| `game/pingu/actions/walker.atm` | `p.fall` polled at each tick to show the floater layer | signal | `await :pingu.ability`, which `Go` emits when it gives the ability | `ae273cd` |
| `game/pingu/pingu.atm` | `p.act` read by the traps, the exit, the armageddon and the orders (`q.act != :splashed`, `pingu.can`) | control | questions answered by the pingu: `pingu.order` (`:pingu.go [act, ok]`, answered by `Go`) and `pingu.would` (`:pingu.would`, answered by the loop of actions); an order of the world equal to the action is ignored by the pingu, as each trap of the original guards it. `p.act` stays as the label of the playfield | `db664b3` |
| `game/game.atm` | the counters `released`, `alive` polled at each tick for the end of the level | signal | `await :pingu.out`, which each pingu emits when it leaves; the same tick as before | `4ddea8e` |
| `engine/engine.atm` | `MOUSE.moved`, the mouse moved once since the start, read by the scroll at the borders | signal | `await :mouse.motion` before the scroll, in each level (the author: a level that starts with the mouse at a border scrolls after it moves) | `e54a003` |
| `engine/engine.atm` | `MUSIC.name`, the music that plays | control | a task `Music` over the screens holds it in a block until `:music [name]` brings another | `589992d` |

Left, each with what would remove it (put to the author one at a time,
in `.claude/plans/TODO.md`):

| Where | Variable | Read by | What would remove it |
|-------|----------|---------|----------------------|
| `engine/pingus.h` | `dirty` per tile, `serial` and `small_serial` of the map | the redraw of the tiles and of the small map | events from the ground to the drawing; this is C for hot pixel loops |

Kept as data (no `if` decides on them, or they are what is drawn):
`ff.n` of the clock and `speed.k` of the worldmap (multipliers), the
target `dst.node` of the walking pingu, `g.next` (the selected button,
drawn), `p.wall`, `p.fall` and `p.bricks` (abilities and bricks, as the
original), the letters `shown` of a story, the caches of images, sounds
and fonts.
