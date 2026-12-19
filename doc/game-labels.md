# The clock, the pause and the worldmap: labels

The state machines of the game besides the pingu (`doc/doubts.md` 1) and
the action buttons (`doc/hud-labels.md`), as reworked in the general
review of 2026-12-19. Each was a field before: `ff.n`, `speed.k`, and a
copy of the pause in the panel.

## Fast forward (`game/game.atm`, Clock; `screens/worldmap.atm`, WmPingu)

| from | event | to |
|------|-------|----|
| `::normal::` | `:game.ff.on` (worldmap: F or Space down) | `::fast::` |
| `::fast::` | `:game.ff.off` (worldmap: F or Space up) | `::normal::` |

```
pin ff = spawn {
    loop {
        ::normal::
        await :game.ff.on
        ::fast::
        await :game.ff.off
    }
}
loop on 20ms {
    loop in (if ff ?? ::fast:: => 4 => 1) { ... :tick, :tock ... }
}
```

The worldmap is the same, with the keys, and multiplies the speed of the
walk by `if ff ?? ::fast:: => 4 => 1`.

## Pause (`game/game.atm`, Game; `game/hud.atm`, Pause)

| from | event | to |
|------|-------|----|
| `::running::` | `:game.pause` | `::paused::` |
| `::running::` | `:game.step` | `::paused::`, after one tick |
| `::paused::` | `:game.step` | `::paused::`, after one tick |
| `::paused::` | `:game.pause` or `:game.ff.on` | `::running::` |

```
pin pause = spawn {
    loop {
        ::running:: -> emit
        val e = await <:game.pause || :game.step>
        mute <!<:game.ff.on || :game.ff.off>> clock(true)
        do {
            ::paused:: -> emit
            if e ?? :game.step { ... one tick ... }
            par :any {
                await <:game.pause || :game.ff.on>
            } with {
                loop on :game.step { ... one tick ... }
            }
        }
        mute clock(false)
    }
}
```

The button of the panel awaits the labels, with no copy of the state:

```
loop {
    watching @pause ::paused:: { ... the background up; a click emits :game.pause ... }
    watching @pause ::running:: { ... the background down; a click emits :game.pause ... }
}
```
