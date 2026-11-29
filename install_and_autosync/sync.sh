#!/usr/bin/env bash
set -euo pipefail
stage="initialization"
trap 'status=$?; printf "Synchronization failed during stage '\''%s'\'': %s\n" "$stage" "${BASH_COMMAND}" >&2; exit "$status"' ERR
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${HERE}/config.sh"
if [[ ! -f "$CONFIG" ]]; then
  echo "Missing $CONFIG — copy from config.example" >&2
  exit 1
fi
# shellcheck source=/dev/null
stage="loading configuration"
source "$CONFIG"

: "${AI_WORKFLOW_REPO_URL:?}"
: "${AI_WORKFLOW_BRANCH:=main}"
CLONE_DIR="${AI_WORKFLOW_CLONE_DIR:-${HERE}/repo}"
USER_CURSOR="${HOME}/.cursor"

stage="preparing .cursor directories"
mkdir -p "$USER_CURSOR" "$CLONE_DIR"

stage="updating workflow repository"
if [[ -d "${CLONE_DIR}/.git" ]]; then
  git -C "$CLONE_DIR" fetch origin --prune
  git -C "$CLONE_DIR" checkout "$AI_WORKFLOW_BRANCH"
  git -C "$CLONE_DIR" pull --ff-only origin "$AI_WORKFLOW_BRANCH"
else
  git clone --branch "$AI_WORKFLOW_BRANCH" "$AI_WORKFLOW_REPO_URL" "$CLONE_DIR"
fi

SRC="${CLONE_DIR}/.cursor"
[[ -d "$SRC" ]] || { echo "No .cursor in clone" >&2; exit 1; }

stage="synchronizing .cursor"
rsync -a --delete \
  --exclude 'hooks.json' \
  "$SRC/" "$USER_CURSOR/"

EXAMPLE="${SRC}/hooks/hooks.json.example"
DEST_HOOKS="${USER_CURSOR}/hooks.json"
if [[ ! -f "$DEST_HOOKS" && -f "$EXAMPLE" ]]; then
  cp "$EXAMPLE" "$DEST_HOOKS"
fi

# Drop command stubs that duplicated skills in the slash menu.
retired=(
  do-analytics.md do-ask-questions.md do-branch-to-dev.md do-dev-to-prod.md
  do-development.md do-new-feature.md do-review.md do-system_design.md do-ux_ui.md
)
for name in "${retired[@]}"; do
  rm -f "${USER_CURSOR}/commands/${name}"
done

retired_skills=(
  do-tdd-loop do-documentation do-plan-and-specs do-roadmap do-branch-to-master
  do-security-review implement-spec interrogate orchestrate spec-plan tdd-loop
  do-ux_ui do-analytics do-system_design do-development
)
for name in "${retired_skills[@]}"; do
  rm -rf "${USER_CURSOR}/skills/${name}"
done

echo "Synchronization successful: .cursor -> $USER_CURSOR from $CLONE_DIR"