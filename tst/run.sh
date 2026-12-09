#!/bin/sh
# Runs all the tests, with no screen.
#
#   tst/run.sh          runs and compares with the stored outputs
#   tst/run.sh update   stores the new outputs as the expected ones
#   ASAN=1 tst/run.sh   the same, built with the address sanitizer, which
#                       also checks leaks at the end of each run (any
#                       report changes the outputs, and fails)
#
#   - the data: every converted file loads with X.load;
#   - the engine: a sprite, a text, and a scripted click;
#   - the screens: screenshots at fixed frames, compared with tst/shots/;
#   - the mouse: tst/clicks.sh, buttons and clicks on a pingu;
#   - the panel: tst/panel.sh, actions chosen and chosen again;
#   - the pause: tst/pause.sh, fast forward released while paused;
#   - the options: tst/options.sh, the screen, the save, the scrolling;
#   - the levels: the scripted levels of tst/levels.txt, whose traces are
#     compared with tst/golden/.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"
OUT=$ROOT/out
mkdir -p "$OUT" tst/golden tst/shots
FAIL=0
export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy SDL_ATM_MUTE=1
# the compiler (`atmos` in the PATH, or ATMOS): each program builds with
# its .cfg (main.cfg, tst/*.cfg, tools/*.cfg)
export ATMOS=${ATMOS:-atmos}

check () {     # name, file
    if [ "$UPDATE" = 1 ]; then
        cp "$2" "tst/golden/$1.out"
    elif cmp -s "$2" "tst/golden/$1.out"; then
        echo "ok      $1"
    else
        echo "FAIL    $1"; FAIL=1
        diff "tst/golden/$1.out" "$2" | head -10
    fi
}

[ "$1" = "update" ] && UPDATE=1

# screenshots are compared by their pixels, with the tool of the
# environment (../env-sdl/tools/pngcmp.c)
PNGCMP="$OUT/pngcmp"
if [ ! -x "$PNGCMP" ] || [ ../env-sdl/tools/pngcmp.c -nt "$PNGCMP" ]; then
    ${CC:-cc} -O1 ../env-sdl/tools/pngcmp.c -lSDL2 -lSDL2_image -o "$PNGCMP" || exit 1
fi

# one build of the game for all the tests
if [ -n "$ASAN" ]; then
    "$ATMOS" --debug=asan,syms --emit=exe:"$OUT/pingus" main 2>/dev/null || exit 1
else
    "$ATMOS" --emit=exe:"$OUT/pingus" main || exit 1
fi
export PINGUS_BIN="$OUT/pingus"

# data
find data -name '*.atm' | sort > "$OUT/files.txt"
"$ATMOS" tools/check "$OUT/files.txt" | sed 's/slowest.*//' > "$OUT/data.out" 2>&1
check data "$OUT/data.out"

# engine
SDL_ATM_FRAMES=40:25 SDL_ATM_MOUSE="15:mv:400:300,20:dn:400:300:1,21:up:400:300:1" \
    "$ATMOS" tst/engine > "$OUT/engine.out" 2>&1
check engine "$OUT/engine.out"

# screens: the menu, the levelsets, a level started
HD=$(mktemp -d)
PINGUS_HOME=$HD SDL_ATM_FRAMES=150:25 \
SDL_ATM_MOUSE="60:dn:275:350:1,61:up:275:350:1,100:mv:300:250,110:dn:300:250:1,111:up:300:250:1" \
SDL_ATM_SHOT="50:$OUT/menu.png,90:$OUT/levelsets.png,140:$OUT/start.png" \
    "$PINGUS_BIN" > "$OUT/screens.out" 2>&1
PINGUS_HOME=$HD SDL_ATM_FRAMES=300:25 SDL_ATM_KEYS="2:dn:Return" SDL_ATM_SHOT="290:$OUT/game.png" \
    "$PINGUS_BIN" data/levels/tutorial/snow7-grumbel.pingus.atm >> "$OUT/screens.out" 2>&1
rm -rf "$HD"
for s in menu levelsets start game; do
    if [ "$UPDATE" = 1 ]; then
        cp "$OUT/$s.png" "tst/shots/$s.png"
    elif "$PNGCMP" "$OUT/$s.png" "tst/shots/$s.png" > /dev/null; then
        echo "ok      shot $s"
    else
        echo "FAIL    shot $s ($OUT/$s.png)"; FAIL=1
    fi
done
check screens "$OUT/screens.out"

# the game with the mouse only
tst/clicks.sh > "$OUT/clicks.out" 2>&1
check clicks "$OUT/clicks.out"

# the pause: fast forward released during a pause ends
tst/pause.sh > "$OUT/pause.out" 2>&1
check pause "$OUT/pause.out"

# the panel: a button chosen again, the first one after another
tst/panel.sh > "$OUT/panel.out" 2>&1
check panel "$OUT/panel.out"

# the worldmap: a click walks the pingu to an open dot
tst/worldmap.sh > "$OUT/worldmap.out" 2>&1
check worldmap "$OUT/worldmap.out"

# the options: the screen, the save, the scrolling, the overlay
OUT="$OUT" tst/options.sh > "$OUT/options.out" 2>&1
check options "$OUT/options.out"
for s in options overlay; do
    if [ "$UPDATE" = 1 ]; then
        cp "$OUT/$s.png" "tst/shots/$s.png"
    elif "$PNGCMP" "$OUT/$s.png" "tst/shots/$s.png" > /dev/null; then
        echo "ok      shot $s"
    else
        echo "FAIL    shot $s ($OUT/$s.png)"; FAIL=1
    fi
done

# levels as `test` blocks that drive the game themselves (the pilot
# atmos-lang#76): under --test the environment opens no window and no audio,
# so they run with none of the variables of the test mode
# (built first, apart: the notes of the C compiler are not their output)
for t in bomber-test levels-test; do
    rm -f "$OUT/$t"
    "$ATMOS" --test --emit=exe:"$OUT/$t" tst/$t > /dev/null 2>&1
    env -u SDL_VIDEODRIVER -u SDL_AUDIODRIVER -u SDL_ATM_MUTE \
        "$OUT/$t" > "$OUT/$t.out" 2>&1
    check $t "$OUT/$t.out"
done

# levels, 4 at a time
grep -v '^#' tst/levels.txt | grep -v '^\s*$' | \
while read name frames level orders keys; do
    # "-" for none, passed as is: xargs removes the quotes of an empty
    # argument, which then shifted the keys into the orders
    echo "tst/play.sh data/levels/$level.pingus.atm $frames $orders $keys > $OUT/$name.out 2>&1"
done | xargs -P 4 -I{} sh -c {}
for name in $(grep -v '^#' tst/levels.txt | grep -v '^\s*$' | awk '{print $1}'); do
    check "$name" "$OUT/$name.out"
done

[ "$UPDATE" = 1 ] && echo "updated" && exit 0
[ $FAIL = 0 ] && echo "all tests passed" || echo "SOME TESTS FAILED"
exit $FAIL
