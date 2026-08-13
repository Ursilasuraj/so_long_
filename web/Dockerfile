# syntax=docker/dockerfile:1

# --- Stage 1: build so_long (and vendored MLX42) via the project's own, ---
# --- unmodified Makefile ---------------------------------------------------
FROM ubuntu:24.04 AS build
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake git pkg-config \
        libglfw3-dev libgl1-mesa-dev \
        libx11-dev libxrandr-dev libxinerama-dev libxcursor-dev libxi-dev libxext-dev \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY . .
RUN make

# --- Stage 2: slim runtime — a virtual display + software GL, bridged to ---
# --- the browser over VNC via websockify + noVNC --------------------------
FROM ubuntu:24.04 AS runtime
RUN apt-get update && apt-get install -y --no-install-recommends \
        xvfb x11vnc novnc websockify python3-numpy \
        libglfw3 libgl1-mesa-dri libglx-mesa0 \
        libx11-6 libxrandr2 libxinerama1 libxcursor1 libxi6 libxext6 libxxf86vm1 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd -r appuser && useradd -r -g appuser -u 10001 -m -d /home/appuser appuser

COPY --from=build --chown=appuser:appuser /src/so_long /home/appuser/so_long
COPY --from=build --chown=appuser:appuser /src/valid_map /home/appuser/valid_map
COPY --from=build --chown=appuser:appuser /src/textures /home/appuser/textures
COPY --chown=appuser:appuser web/entrypoint.sh /home/appuser/entrypoint.sh
RUN chmod +x /home/appuser/entrypoint.sh

USER appuser
WORKDIR /home/appuser
EXPOSE 7900
ENTRYPOINT ["/home/appuser/entrypoint.sh"]
