#!/usr/bin/env bash
set -euo pipefail

CONTAINER_NAME="${FORGEJO_CONTAINER_NAME:-forgejo}"
IMAGE="${FORGEJO_IMAGE:-codeberg.org/forgejo/forgejo:latest}"
DATA_DIR="${FORGEJO_DATA_DIR:-$HOME/forgejo/data}"
HTTP_PORT="${FORGEJO_HTTP_PORT:-6000}"
SSH_PORT="${FORGEJO_SSH_PORT:-2222}"

command -v podman >/dev/null 2>&1 || {
  echo "Error: podman is required." >&2
  exit 1
}

mkdir -p "$DATA_DIR"

podman run --detach \
  --replace \
  --name "$CONTAINER_NAME" \
  --restart=unless-stopped \
  --publish "${HTTP_PORT}:3000" \
  --publish "${SSH_PORT}:22" \
  --volume "${DATA_DIR}:/data:Z" \
  "$IMAGE"

echo "Forgejo: http://localhost:${HTTP_PORT} (SSH port ${SSH_PORT})"
