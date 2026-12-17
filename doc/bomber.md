# The *Bomber* action

A bomber counts down with an animation of 16 frames, plays a sound at
the frame 10, and explodes at the frame 13: particles, a hole in the
ground, and the explosion image for a moment. Then the pingu dies.

## C++

`Bomber` keeps 4 flags, one per effect that must happen once:
`sound_played`, `particle_thrown`, `colmap_exploded`, `gfx_exploded`.
`update` checks the current frame of the sprite at each call, and the
flags avoid repeating each effect while the frame stays the same
([study, section "The Bomber Action"](https://fsantanna.github.io/pingus/#the-bomber-action)).

## Céu

`ceu/pingus/screens/game/pingu/actions/bomber.ceu`:

```
var&? Sprite_from_name sprite = spawn Sprite_from_name(..., "/bomber/left", ...);
watching sprite do
    spawn Mover();
    await outer.game.dt until sprite.sprite.frame == 10;
    call {Sound::PingusSound::play_sound}("plop", 0.5, 0.0);
    await outer.game.dt until sprite.sprite.frame == 13;
    loop i in [0 -> 50[ do
        spawn PinguParticle(...) in outer.pingu_particles;
    end
    call Game_Remove({&bomber_radius}, ...);
    do
        spawn Sprite_from_name(&outer.pingu.rect, ".../explo", &outer.game.dt);
        await outer.game.dt;
    end
end
escape {ActionName::DEAD};
```

## Atmos

`game/pingu/actions/bomber.atm`:

```
task Bomber (p, g) {
    eng.sound("ohno", 0.5)
    ;; the frames of the sprite are the clock: 16 frames of 60ms; the
    ;; pingu dies at the end of the animation
    pin s = spawn eng.Sprite(body.pspr(p, "bomber/left"), p, body.PSPR1)
    par :any {
        await s
        :deceased
    } with {
        ;; it moves, and may drown or splash
        loop on :tick {
            val v = p.vy
            body.move(p)
            val px = body.rel(p, 0, -1)
            ifs {
                (px == pg.GP.water) || (px == pg.GP.lava) => return :drown
                (px != pg.GP.nothing) && (v > body.PINGU.deadly) => return :splashed
                else => nil
            }
        }
    } with {
        await :sprite.frame -> filter \{ it.n == 10 }
        eng.sound("plop", 0.5)
        await false
    } with {
        await :sprite.frame -> filter \{ it.n == 13 }
        loop in 50 {
            spawn @(g.particles) particles.PinguParticle(g, body.trunc(p.x), body.trunc(p.y) - 5)
        }
        val gfx = eng.res_surface("other/bomber_radius_gfx")
        val col = eng.res_surface("other/bomber_radius")
        val w, h = sdl.size(col)
        ground.ground_remove(gfx, col, body.trunc(p.x) - (w//2), body.trunc(p.y) - (w//2) - 16)
        spawn eng.Sprite(body.pspr(p, "explo"), p, body.PSPR1)
        await false
    }
}```

## Discussion

- The sequence of effects is the sequence of the code, as in Céu: no
  flags.
- In Céu, the action awaits each update and reads the frame of the
  sprite: `await dt until sprite.frame == 10`. The frame is a field of
  the sprite that its users read, which `cmp/state.md` of the study
  calls a "dual" variable: data for the sprite, control for its users.
  In Atmos, the sprite signals each new frame to its parent task,
  `:sprite.frame [n]`, and the bomber awaits the event:
  `await :sprite.frame -> filter \{ it.n == 10 }`. The frame is no longer read from
  outside.
- `watching sprite` of Céu (the bomber ends if the animation ends) is a
  branch of the `par :any` that awaits the sprite task: `await s`, and
  the pingu dies (`:deceased`).
- The move is a branch that moves the pingu at each tick; landing in
  water or too fast ends the bomber with the next action (`:drown`,
  `:splashed`), as the original.
- The sound and the explosion are two branches that await their frames
  and then stay (`await false`), so that no branch ends the others.
