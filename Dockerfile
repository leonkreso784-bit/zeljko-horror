# ŽELJKO — dedicated server (Godot, headless, WebSocket). Deploy: Render (render.yaml).
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates libfontconfig1 \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY server/zeljko-server.x86_64 /app/zeljko-server
RUN chmod +x /app/zeljko-server
ENV PORT=10000
EXPOSE 10000
CMD ["/app/zeljko-server", "--headless", "--", "--server"]
