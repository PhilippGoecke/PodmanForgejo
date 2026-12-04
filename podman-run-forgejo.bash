#!/usr/bin/env bash
set -euo pipefail

CONTAINER_NAME="${FORGEJO_CONTAINER_NAME:-forgejo}"
IMAGE="${FORGEJO_IMAGE:-docker pull codeberg.org/forgejo/forgejo:17-rootless}"
DATA_DIR="${FORGEJO_DATA_DIR:-$HOME/forgejo/data}"
HTTP_PORT="${FORGEJO_HTTP_PORT:-6000}"
SSH_PORT="${FORGEJO_SSH_PORT:-2222}"
RUNNER_TOKEN="${FORGEJO_RUNNER_TOKEN:-}"
RUNNER_NAME="${FORGEJO_RUNNER_NAME:-forgejo-runner}"
RUNNER_IMAGE="${FORGEJO_RUNNER_IMAGE:-code.forgejo.org/forgejo/runner:latest}"
RUNNER_DATA_DIR="${FORGEJO_RUNNER_DATA_DIR:-$HOME/forgejo/runner}"
RUNNER_INSTANCE_URL="${FORGEJO_INSTANCE_URL:-http://host.containers.internal:${HTTP_PORT}}"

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

if [[ -n "$RUNNER_TOKEN" ]]; then
  mkdir -p "$RUNNER_DATA_DIR"

  if [[ ! -f "$RUNNER_DATA_DIR/.runner" ]]; then
    podman run --rm \
      --volume "${RUNNER_DATA_DIR}:/data:Z" \
      "$RUNNER_IMAGE" register \
      --no-interactive \
      --instance "$RUNNER_INSTANCE_URL" \
      --token "$RUNNER_TOKEN" \
      --name "$RUNNER_NAME" \
      --labels "${FORGEJO_RUNNER_LABELS:-ubuntu-latest:docker://node:20-bookworm}" \
      --config /data/config.yaml
  fi

  podman run --detach \
    --replace \
    --name "${FORGEJO_RUNNER_CONTAINER_NAME:-forgejo-runner}" \
    --restart=unless-stopped \
    --volume "${RUNNER_DATA_DIR}:/data:Z" \
    --volume "${FORGEJO_RUNNER_DOCKER_SOCKET:-/run/podman/podman.sock}:/var/run/docker.sock" \
    --env DOCKER_HOST=unix:///var/run/docker.sock \
    "$RUNNER_IMAGE" daemon --config /data/config.yaml
else
  echo "Set FORGEJO_RUNNER_TOKEN to register and start a Forgejo runner."
fi

echo "Forgejo: http://localhost:${HTTP_PORT} (SSH port ${SSH_PORT})"
