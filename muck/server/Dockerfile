# A server for Havoc Mode. Build it from the game's own folder:
#   docker build -f server/Dockerfile -t havoc . && docker run -p 8910:8910 -v havoc:/games havoc
# It speaks plain ws, so put it behind something that does https (Fly, Render and Caddy all do), then put wss://that-address in Net.HOUSE.
FROM debian:bookworm-slim
ARG GODOT=4.8-stable
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip libfontconfig1 && rm -rf /var/lib/apt/lists/* \
 && curl -fsSL -o /g.zip https://github.com/godotengine/godot/releases/download/${GODOT}/Godot_v${GODOT}_linux.x86_64.zip && unzip /g.zip -d /opt && mv /opt/Godot* /usr/local/bin/godot && rm /g.zip
WORKDIR /game
COPY *.gd project.godot ./
RUN sed -i '/run\/main_scene/d;/boot_splash/d;/config\/icon/d' project.godot && (timeout 120 godot --headless --import --path . || true)
VOLUME /games
EXPOSE 8910
CMD ["godot", "--headless", "--path", "/game", "-s", "server.gd", "--", "8910", "/games"]
