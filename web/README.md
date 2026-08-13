# Web hosting for so_long

This directory, plus `render.yaml`, `index.html`, `styles.css`, and `assets/`
at the repo root, are **not part of the graded 42 project**. They exist only
on the `webhost` branch to expose the unmodified `so_long` binary as a live,
playable-in-browser demo. Nothing under `src/`, `includes/`, `libft/`,
`MLX42/`, or `Makefile` is touched.

## How it works

`so_long` opens a real window via MLX42 (GLFW/OpenGL) — unlike Minishell or
Philosophers there's no terminal to serve, so this uses a different
approach: a virtual display, not a PTY.

`web/Dockerfile` builds `so_long` with the project's own `make` (unchanged).
One real gap had to be worked around at the **dependency level, not in any
source file**: MLX42's CMake only builds its own bundled copy of GLFW if it
can't find a system one, and that bundled copy never gets exported to the
install prefix the outer Makefile links against (`-lglfw` fails). Installing
the system `libglfw3-dev` package makes MLX42's `find_package(glfw3)`
succeed instead, avoiding the broken fetch path entirely — confirmed by
building both ways locally.

At runtime, `web/entrypoint.sh`:
1. Starts `Xvfb` (a virtual, headless X display) at a resolution sized to
   comfortably fit every map in `valid_map/` (checked each one's dimensions).
2. Starts `x11vnc` attached to that display, with `-noxdamage` — GL
   double-buffer swaps don't always trigger normal X11 damage events, which
   can freeze a VNC view on the first frame; `-noxdamage` forces reliable
   polling instead. `libgl1-mesa-dri` provides software OpenGL rendering
   (`llvmpipe`) since there's no GPU in the container.
3. Runs `so_long` in a restart loop, so a fresh board starts automatically
   whenever a session ends (a win, Escape, or a closed connection).
4. `exec`s `websockify --web=/usr/share/novnc` in the foreground, which
   serves noVNC's browser client and proxies its WebSocket connection to
   `x11vnc` from the same port — the only thing the frontend page embeds.

This was verified end-to-end on this exact base image (Ubuntu 24.04) before
being written into this Dockerfile: built cleanly, rendered a real,
recognizable frame (confirmed visually via a screenshot, not just "the
process didn't crash"), and correctly moved the player sprite in response to
an injected keypress delivered through the same X11 input path VNC uses.

**Known limitations, by design, not oversight:**
- **One shared session, not one per visitor.** Unlike the ttyd-based
  Minishell/Philosophers demos (which spawn an isolated process per
  connecting client), this serves a single Xvfb display to everyone — all
  visitors watch and can control the same game world. True per-visitor
  isolation would need a session-spawning layer this setup doesn't have.
- **Meaningfully heavier than the terminal demos.** A real OpenGL scene,
  software-rendered and video-streamed, uses much more CPU/RAM than a text
  terminal. Render's free tier (0.1 CPU / 512 MB) may feel sluggish; a paid
  tier will likely be needed for a smooth experience.

## Local test

```bash
docker build -f web/Dockerfile -t solong-web .
docker run --rm -p 7900:7900 solong-web
# open http://localhost:7900/vnc_lite.html
```

## Deploying

1. Push the `webhost` branch to GitHub.
2. In Render, create a new Blueprint pointed at this repo's `webhost`
   branch — it will pick up `render.yaml`.
3. (Optional) To gate access, set `VNC_PASSWORD=<value>` in the service's
   Environment tab in the Render dashboard — never commit it.
4. Enable GitHub Pages on this repo: Settings → Pages → Deploy from a
   branch → `webhost` → `/ (root)`.
