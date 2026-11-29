#!/usr/bin/env bash
set -euo pipefail
stage="initialization"
trap 'status=$?; printf "Installation failed during stage '\''%s'\'': %s\n" "$stage" "${BASH_COMMAND}" >&2; exit "$status"' ERR
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${HOME}/workflow_autoupdate"
REPO_URL="${1:-https://github.com/Xander-Lein/ai_workflow.git}"
BRANCH="${2:-main}"

stage="installing workflow_autoupdate"
echo "[1/4] Installing workflow_autoupdate to ${TARGET}"
mkdir -p "$TARGET"
rsync -a --exclude 'repo' "$HERE/" "$TARGET/"

CONFIG="${TARGET}/config.sh"
if [[ ! -f "$CONFIG" ]]; then
  stage="creating configuration"
  cat >"$CONFIG" <<EOF
AI_WORKFLOW_REPO_URL='$REPO_URL'
AI_WORKFLOW_BRANCH='$BRANCH'
AI_WORKFLOW_CLONE_DIR="\${HOME}/workflow_autoupdate/repo"
EOF
  chmod 600 "$CONFIG"
fi
echo "      Configuration: ${CONFIG}"

stage="running initial synchronization"
echo "[2/4] Synchronizing .cursor"
"$TARGET/sync.sh"

stage="registering cron job"
CRON_LINE="0 6 * * * ${TARGET}/sync.sh >> ${TARGET}/sync.log 2>&1"
(crontab -l 2>/dev/null | grep -vF "$TARGET/sync.sh" || true; echo "$CRON_LINE") | crontab -
echo "[3/4] Cron installed (daily 06:00): $CRON_LINE"
echo "[4/4] Installation successful. Manual sync: ${TARGET}/sync.sh"