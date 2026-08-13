#!/bin/sh
# Runs the real, unmodified so_long binary against a virtual display
# (Xvfb), bridges that display to the browser over VNC (x11vnc + noVNC via
# websockify), and keeps restarting the game whenever it exits (a win, a
# closed window, or Escape) so the next visitor gets a fresh board. Not
# part of the graded project.
set -eu

DISPLAY_NUM=":99"
# Sized to exactly match the fixed map below (13 cols x 4 rows x 32px tiles
# = 416x128, per src/13.clean_graphics.c's win_w/win_h computation) rather
# than the largest map in valid_map/ — this demo only ever launches one map,
# so there's no reason to push ~10x more pixels over VNC than are ever shown.
RESOLUTION="416x128x24"
VNC_PORT="5900"
WEB_PORT="${PORT:-7900}"
MAP="valid_map/subject_map.ber"

export DISPLAY="$DISPLAY_NUM"
export LIBGL_ALWAYS_SOFTWARE=1

Xvfb "$DISPLAY_NUM" -screen 0 "$RESOLUTION" -nolisten tcp &
XVFB_PID=$!

for i in $(seq 1 20); do
	[ -e "/tmp/.X11-unix/X${DISPLAY_NUM#:}" ] && break
	sleep 0.5
done

VNC_OPTS="-display $DISPLAY_NUM -rfbport $VNC_PORT -forever -shared -noxdamage -quiet -wait 50"
if [ -n "${VNC_PASSWORD:-}" ]; then
	VNC_OPTS="$VNC_OPTS -passwd $VNC_PASSWORD"
else
	VNC_OPTS="$VNC_OPTS -nopw"
fi
x11vnc $VNC_OPTS &
X11VNC_PID=$!

(
	cd /home/appuser
	while true; do
		./so_long "$MAP" || true
		sleep 1
	done
) &
GAME_LOOP_PID=$!

cleanup() {
	kill "$GAME_LOOP_PID" "$X11VNC_PID" "$XVFB_PID" 2>/dev/null || true
}
trap cleanup TERM INT

exec websockify --web=/usr/share/novnc "$WEB_PORT" "localhost:$VNC_PORT"
