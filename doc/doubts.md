# Doubts of the general review (2026-12-19)

The general review asked by the author through `atmos` (migrate, review
against PORTS.md section 0, review against IDIOMS.md) is done with no
questions to him. Each doubt is decided on the conservative side and
logged here: what, the options, the choice, and why.

## 1. The action of a pingu: a field or labels

- **What.** PORTS.md 0.1 and 0.3: the state is where the code is, and
  outside reads a label (`t ?? ::walker::`), never a field that repeats
  it. The pingu keeps its action in `pub.act`, written by the loop of
  actions and read by the traps, the exit, armageddon, the playfield and
  `pingu.can`; the loop dispatches on it (`await ACTIONS@act(...)`).
- **Options.** (a) Keep the field, as now. (b) Labels: each action at a
  label of the pingu task, read with `t ?? ::x::`.
- **Choice.** (a), keep.
- **Why.** The author decided it for this code on 2026-12-17, after
  seeing the labels version (`ff62184`: "nao. pessimo."): "faça como em
  ceu, com task.act" (`440a2e9`, #53). The review asks to rewrite such
  fields, but undoing a decision of the author on the same code is not
  the conservative side. Left for him at the end.

## 2. A label stays after its block ends

- **What.** A trail keeps the last label it passed after the block that
  followed the label ends (manual, Goto: "A block that ends takes its
  trail back to the label before its statement"). The first version of
  the action buttons (`doc/hud-labels.md`) had no `::idle::`, and a
  button that lost the selection was still `?? ::selected::`: two tests
  failed (a pingu got the basher instead of the bomber).
- **Options.** (a) A label after each phase that ends, as `::idle::`.
  (b) Ask for a language change.
- **Choice.** (a); reported to `atmos` as a note for PORTS.md (a phase
  that a port reads with `??` needs a label after it, too).

## 3. The pause button follows the pause of the game

- **What.** The panel kept its own copy of the pause (two `watching
  :game.pause`), but the game also pauses on `:game.step` ('s') and
  resumes on `:game.ff.on` ('f'): after those, the button showed the
  opposite of the game. The same state in two places (PORTS.md 0.1).
- **Options.** (a) Keep the copy, as the port had it. (b) One pause, in
  the game (`::running::`, `::paused::`, both `-> emit`), which the
  button awaits (`watching @pause ::paused::`).
- **Choice.** (b).
- **Why.** No event and no tick change (the traces and the suite are the
  same); only the button is drawn as the game is, as in the original,
  where the button reads the pause of the server.

## 4. The abilities of a pingu: fields or labels

- **What.** `p.wall` and `p.fall` (climber, floater) are set by `Go` and
  read by `can`, the walker, the faller and the playfield (`[cf]`); the
  walker tests `p.fall` and else awaits `:pingu.ability` to show the
  floater layer.
- **Options.** (a) Keep them as data. (b) A task per ability, at
  `::has:: -> emit`, read with `p.fall ?? ::has::` and awaited with
  `await @(p.fall) ::has::`.
- **Choice.** (a), keep.
- **Why.** They are facts that the pingu has, shown as data by the
  original (the `[cf]` of the cursor) and kept as variables by the Céu
  rewrite (`wall_action`, `fall_action`); the action itself stays a field
  by the author's decision (doubt 1), and the abilities go with it.
  (b) also moves the trace `+climber` between two reactions to the same
  emit, a risk for the traces.

## 5. The options read where they are used

- **What.** The overlay of the options tests `OPTIONS.cursor` and
  `OPTIONS.fps` again after any `:options`; the playfield tests
  autoscroll, fullscreen and grab at each `:clock`.
- **Options.** (a) Keep. (b) Filter the overlay by key; events for the
  playfield.
- **Choice.** (a), keep.
- **Why.** The options are saved data, changed only in the options
  screen, while the game is muted (`:options` does not reach it): an
  event would be lost there, and change the behavior.

## 6. The texts left after the review of strings

- **What.** After f245cd5 (the language as a tag), 7f7a642 (the credits
  markers read once) and 67b97b6 (music none at the entry, empty texts
  by length), `is.deep` is left on: path parts (`..`, `.`), the music
  file names and the `"none"` of the level data (once, in `music()`),
  the `PINGUS_TRACE` variable, the suffix in `main.atm`, and the
  `ChoiceBox` of the options, whose resolutions are texts (`"800x600"`).
- **Options.** (a) Keep. (b) Resolutions as data `[w, h]`, with names
  to show them; the level data with `music = nil`.
- **Choice.** (a), keep.
- **Why.** These are texts by nature (files, paths, the environment, a
  size written as the player reads it); (b) changes the saves again and
  323 level files made by the converter, for no change of behavior.
