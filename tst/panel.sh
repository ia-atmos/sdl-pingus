#!/bin/sh
# The panel of actions, on tutorial/snow7 (basher, bomber, bridger,
# jumper; view at 0,440), twice:
#   - selects the bomber (the second button), goes back to the basher
#     (the first one, selected at the start), and clicks on the first
#     pingu, which becomes a basher;
#   - selects the bomber, the bridger, the bomber again (a button chosen
#     a second time), and clicks on the first pingu: a bomber.
ROOT=$(cd "$(dirname "$0")/.." && pwd)
run () {     # mouse
    HD=$(mktemp -d)
    SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy SDL_ATM_MUTE=1 PINGUS_HOME="$HD" \
    PINGUS_TRACE=1 SDL_ATM_FRAMES="250:25" SDL_ATM_KEYS="2:dn:Return" SDL_ATM_MOUSE="$1" \
        ${PINGUS_BIN:-"${ATMOS:-atmos}" "$ROOT/main"} data/levels/tutorial/snow7-grumbel.pingus.atm
    rm -rf "$HD"
}
run "20:dn:30:260:1,21:up:30:260:1,40:dn:30:224:1,41:up:30:224:1,170:dn:347:330:1,171:up:347:330:1"
run "20:dn:30:260:1,21:up:30:260:1,40:dn:30:300:1,41:up:30:300:1,60:dn:30:260:1,61:up:30:260:1,170:dn:347:330:1,171:up:347:330:1"
