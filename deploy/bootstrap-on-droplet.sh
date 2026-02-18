#!/usr/bin/env bash
set -euo pipefail

: "${REPO_URL:?REPO_URL is required, e.g. REPO_URL=https://github.com/your-org/microforge.git}"

REPO_ROOT="/root/microforge"
WORKTREES_ROOT="/root/microforge-worktrees"
GAME_WT="${WORKTREES_ROOT}/game"
OPENCLAW_WT="${WORKTREES_ROOT}/openclaw"
DEPLOY_DIR="${REPO_ROOT}/deploy"

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y ca-certificates curl gnupg lsb-release git

if ! command -v docker >/dev/null 2>&1; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg

  ARCH="$(dpkg --print-architecture)"
  CODENAME="$(. /etc/os-release && echo "$VERSION_CODENAME")"
  echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu ${CODENAME} stable" > /etc/apt/sources.list.d/docker.list

  apt-get update
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi

if [ ! -d "${REPO_ROOT}/.git" ]; then
  git clone "${REPO_URL}" "${REPO_ROOT}"
else
  git -C "${REPO_ROOT}" remote set-url origin "${REPO_URL}" || true
  git -C "${REPO_ROOT}" fetch --all --prune
fi

git -C "${REPO_ROOT}" fetch --all --prune
git -C "${REPO_ROOT}" checkout main
git -C "${REPO_ROOT}" pull --ff-only origin main

mkdir -p "${WORKTREES_ROOT}"

if [ ! -e "${GAME_WT}" ]; then
  git -C "${REPO_ROOT}" worktree add "${GAME_WT}" agent/game || git -C "${REPO_ROOT}" worktree add -B agent/game "${GAME_WT}" origin/agent/game
fi

if [ ! -e "${OPENCLAW_WT}" ]; then
  git -C "${REPO_ROOT}" worktree add "${OPENCLAW_WT}" agent/openclaw || git -C "${REPO_ROOT}" worktree add -B agent/openclaw "${OPENCLAW_WT}" origin/agent/openclaw
fi

ln -sfn "${WORKTREES_ROOT}" "${REPO_ROOT}/microforge-worktrees"

cd "${DEPLOY_DIR}"

echo
echo "Next steps to configure secrets:"
echo "1) cp /root/microforge/deploy/.env.example /root/microforge/deploy/.env"
echo "2) nano /root/microforge/deploy/.env"
echo "3) Add TELEGRAM_BOT_TOKEN and OPENAI_API_KEY values"
echo "4) cd /root/microforge/deploy && docker compose up -d --build"
