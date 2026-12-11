#!/usr/bin/env bash
# Reference zero-disk-loss mutual-exclusion RAM switcher for 2x 128 GiB DGX Sparks.
set -euo pipefail
TARGET="${1:-}"
ACTION="${2:-start}"

usage() {
  echo "Usage: $0 <glm53|engine_a|engine_b|engine_c> [start|restart|stop]" >&2
  exit 2
}
[ -n "$TARGET" ] || usage

GLM53_START="${GLM53_START:-$HOME/glm53-lab/GLM-5.3-Flash-DGX-Sparks-1104/start.sh}"
GLM53_STOP="${GLM53_STOP:-$HOME/glm53-lab/GLM-5.3-Flash-DGX-Sparks-1104/stop.sh}"

case "$TARGET:$ACTION" in
  glm53:stop)
    exec "$GLM53_STOP"
    ;;
  glm53:start|glm53:restart)
    "$GLM53_STOP" >/dev/null 2>&1 || true
    exec "$GLM53_START"
    ;;
  *)
    echo "Configure peer engine stop/start hooks in this reference script before switching to '$TARGET'." >&2
    exit 1
    ;;
esac
