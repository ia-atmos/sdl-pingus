# The action buttons: labels

`game/hud.atm`, `ActionButton`: one button per action of the level. One
of them is selected; the playfield gives its action to the pingu that the
player clicks. Before the general review (2026-12-19) the selection was
also kept in the field `g.next`, which the selected button wrote and the
playfield read: a field that says what the next click does (PORTS.md 0.3).

## Transitions

| from | event | to |
|------|-------|----|
| (start, button 0) | | `::selected::` |
| (start, others) | | idle (no label) |
| idle | a click on the button, or its key (`:game.select [i]`) | `::selected::` |
| `::selected::` | another button is selected (`:game.select [i != mine]`) | `::idle::` |
| `::idle::` | a click on the button, or its key | `::selected::` |

## Skeleton

```
task ActionButton (g, i, act, n) {
    set pub = [act=act]
    val task Idle () {                  ;; until clicked or selected by key
        val clicked = watching :game.select [i] { ... await eng.Click(r) }
        if clicked { emit @2 :game.select [i, act] }
    }
    par {
        if i != 0 { await Idle() }
        loop {
            ::selected::
            watching :game.select [i != mine] { ... }   ;; highlighted
            ::idle::
            await Idle()
        }
    } with { ... }                      ;; the counter, the name on hover
}
```

Outside, the playfield reads the label, with no field:

```
func selected (buttons) {
    loop b in buttons { until b ?? ::selected::, b.act }
}
```

`::idle::` is needed: a trail keeps its last label after the block that
followed it ends, so without it a button that lost the selection would
still be `?? ::selected::` while it waits in `Idle`.
