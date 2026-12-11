#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROFILE="${PROFILE:-${SCRIPT_DIR}/../profiles/glm53-dflash2-max.env}"
WORKDIR="${WORKDIR:-$HOME/glm53-lab}"
REPO="${WORKDIR}/GLM-5.3-Flash-DGX-Sparks-1104"

[ -f "$PROFILE" ] || { echo "Profile not found: $PROFILE" >&2; exit 1; }
set -a
# shellcheck disable=SC1090
source "$PROFILE"
set +a

cd "$REPO"
exec ./start.sh
