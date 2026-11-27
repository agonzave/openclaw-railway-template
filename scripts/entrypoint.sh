#!/bin/sh
# Container entrypoint. Runs on every start, before the CMD (alphaclaw start).
set -eu

APP_DIR="${APP_DIR:-/app}"
DATA_DIR="${ALPHACLAW_ROOT_DIR:-/data}"

# Detect the user this process runs as and its real home directory.
RUN_UID="$(id -u)"
RUN_GID="$(id -g)"
RUN_USER="$(id -un 2>/dev/null || echo "$RUN_UID")"
RUN_HOME="$(getent passwd "$RUN_UID" 2>/dev/null | cut -d: -f6 || true)"
[ -n "$RUN_HOME" ] || RUN_HOME="${HOME:-/root}"
echo "[entrypoint] user=$RUN_USER uid=$RUN_UID home=$RUN_HOME data=$DATA_DIR"

mkdir -p "$DATA_DIR"

# 1) Claude Code session on the persistent volume: $DATA_DIR/.claude -> ~/.claude
#    CLAUDE_CONFIG_DIR (set in the Dockerfile) points Claude Code at the same dir,
#    including ~/.claude.json's replacement, so the account state survives redeploys.
PERSIST_CLAUDE="$DATA_DIR/.claude"
mkdir -p "$PERSIST_CLAUDE"
if [ -d "$RUN_HOME/.claude" ] && [ ! -L "$RUN_HOME/.claude" ]; then
  # Migrate anything written to the ephemeral home before the volume existed.
  cp -an "$RUN_HOME/.claude/." "$PERSIST_CLAUDE/" || true
  rm -rf "$RUN_HOME/.claude"
fi
ln -sfn "$PERSIST_CLAUDE" "$RUN_HOME/.claude"

chmod 700 "$PERSIST_CLAUDE"
chown -R "$RUN_UID:$RUN_GID" "$PERSIST_CLAUDE" 2>/dev/null || true
echo "[entrypoint] claude config: $RUN_HOME/.claude -> $PERSIST_CLAUDE"

# 2) Delegation rule for the orchestrator. OpenClaw's bootstrap-extra-files hook only
#    loads files whose basename is AGENTS.md, so the rule lives in its own subfolder.
WORKSPACE_DIR="$DATA_DIR/.openclaw/workspace"
mkdir -p "$WORKSPACE_DIR/hooks/claude-code"
cp "$APP_DIR/workspace-templates/hooks/claude-code/AGENTS.md" "$WORKSPACE_DIR/hooks/claude-code/AGENTS.md"

# 3) openclaw.json patches (hook path, optional primary model). Non-fatal.
node "$APP_DIR/scripts/patch-openclaw-config.js" || echo "[entrypoint] WARNING: openclaw.json patch failed"

# 4) Persistir logs de OpenClaw en el volumen. /tmp se borra en cada redeploy;
#    /data no. Copia cada 60 s; el último minuto antes de apagar puede faltar.
HOOK_LOG_DIR="$DATA_DIR/hook-logs"
mkdir -p "$HOOK_LOG_DIR"
( while sleep 60; do cp -u /tmp/openclaw/*.log "$HOOK_LOG_DIR/" 2>/dev/null; done ) &

exec "$@"
