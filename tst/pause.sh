#!/bin/sh
# Fast forward across a pause, on tutorial/snow7: F pressed, P (pause),
# F released while paused, P (resume). The world goes on at normal speed:
# the pause lets the end of fast forward through (a bug left it in fast
# forward, with 4 times as many ticks).
ROOT=$(cd "$(dirname "$0")/.." && pwd)
HD=$(mktemp -d)
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy SDL_ATM_MUTE=1 PINGUS_HOME="$HD" \
PINGUS_TRACE=1 SDL_ATM_FRAMES="400:25" \
SDL_ATM_KEYS="2:dn:Return,10:dn:F,20:dn:P,30:up:F,40:dn:P" \
    ${PINGUS_BIN:-"${ATMOS:-atmos}" "$ROOT/main"} data/levels/tutorial/snow7-grumbel.pingus.atm
rm -rf "$HD"
