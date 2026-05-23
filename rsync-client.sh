#!/usr/bin/env bash
set -Eeuo pipefail

die() {
  echo "error: $*" >&2
  exit 1
}

RSYNC_MODE="${RSYNC_MODE:-push}"
REMOTE_HOST="${REMOTE_HOST:-}"
REMOTE_PORT="${REMOTE_PORT:-22}"
REMOTE_USER="${REMOTE_USER:-backup}"
REMOTE_PASSWORD="${REMOTE_PASSWORD:-}"
REMOTE_KEY_FILE="${REMOTE_KEY_FILE:-}"

LOCAL_PATH="/data/"
REMOTE_PATH="/data/"
REMOTE_MODULE="backup/"

[[ -n "$REMOTE_HOST" ]] || die "REMOTE_HOST is required"

case "$RSYNC_MODE" in
  push)
    rsync_source="$LOCAL_PATH"
    rsync_dest="$REMOTE_HOST:$REMOTE_PATH"
    ;;
  pull)
    rsync_source="$REMOTE_HOST:$REMOTE_PATH"
    rsync_dest="$LOCAL_PATH"
    ;;
  push-module|module-push)
    rsync_source="$LOCAL_PATH"
    rsync_dest="$REMOTE_HOST::$REMOTE_MODULE"
    ;;
  pull-module|module-pull)
    rsync_source="$REMOTE_HOST::$REMOTE_MODULE"
    rsync_dest="$LOCAL_PATH"
    ;;
  *)
    die "RSYNC_MODE must be push, pull, push-module, or pull-module"
    ;;
esac

mkdir -p /root/.ssh
touch /root/.ssh/known_hosts
chmod 700 /root/.ssh
chmod 600 /root/.ssh/known_hosts

ssh_cmd=(
  ssh
  -p "$REMOTE_PORT"
  -l "$REMOTE_USER"
  -o StrictHostKeyChecking=accept-new
  -o UserKnownHostsFile=/root/.ssh/known_hosts
  -o ServerAliveInterval=30
  -o ServerAliveCountMax=3
)

if [[ -n "$REMOTE_KEY_FILE" && -f "$REMOTE_KEY_FILE" && -s "$REMOTE_KEY_FILE" ]]; then
  chmod 600 "$REMOTE_KEY_FILE" 2>/dev/null || true
  ssh_cmd+=(-i "$REMOTE_KEY_FILE" -o IdentitiesOnly=yes)
fi

rsync_rsh="$(printf '%q ' "${ssh_cmd[@]}")"
rsync_rsh="${rsync_rsh% }"

if [[ -n "$REMOTE_PASSWORD" ]]; then
  export SSHPASS="$REMOTE_PASSWORD"
  rsync_rsh="sshpass -e $rsync_rsh"
fi

echo "mode: $RSYNC_MODE"
echo "source: $rsync_source"
echo "destination: $rsync_dest"

exec rsync -az --info=progress2 -e "$rsync_rsh" "$rsync_source" "$rsync_dest"
