FROM node:26.1.0-slim

RUN apt-get update && apt-get install -y git curl procps python3 make g++ cron tini && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci --omit=dev --prefer-online && npm cache clean --force

# Claude Code CLI, used by the OpenClaw orchestrator via `exec` (claude -p ...).
# Pin a version with: --build-arg CLAUDE_CODE_VERSION=2.1.332
ARG CLAUDE_CODE_VERSION=2.1.332
RUN npm install -g @anthropic-ai/claude-code@${CLAUDE_CODE_VERSION} && npm cache clean --force

ENV PATH="/app/node_modules/.bin:$PATH"
ENV ALPHACLAW_ROOT_DIR=/data
# Claude Code keeps all its state (credentials, settings, account file) in this dir.
# Set in the image so every process in the container (entrypoint, railway ssh) uses the volume.
ENV CLAUDE_CONFIG_DIR=/data/.claude

# Runtime setup (volume symlinks, workspace rules, config patches) runs on every
# container start, not at build time, so it works with the volume mounted at /data.
COPY scripts/ /app/scripts/
COPY workspace-templates/ /app/workspace-templates/
RUN tr -d '\015' < /app/scripts/entrypoint.sh > /tmp/e.sh && mv /tmp/e.sh /app/scripts/entrypoint.sh && chmod +x /app/scripts/entrypoint.sh && mkdir -p /data

EXPOSE 3000

ENTRYPOINT ["/usr/bin/tini", "--", "/app/scripts/entrypoint.sh"]
CMD ["alphaclaw", "start"]
