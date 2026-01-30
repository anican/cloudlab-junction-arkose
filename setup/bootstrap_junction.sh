#!/usr/bin/env bash
set -euo pipefail

REPO="git@github.com:joshuafried/junction-arkose.git"
DIR="/local/src/junction-arkose"
LOG="/local/logs/junction-bootstrap.log"

# ---------- logging ----------
mkdir -p /local/logs /local/src
exec > >(tee -a "$LOG") 2>&1

echo "[bootstrap] start $(date -Is) on $(hostname)"

# ---------- sudo handling ----------
SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  SUDO="sudo"
fi

# ---------- GitHub SSH sanity check ----------
echo "[bootstrap] checking GitHub SSH access"
if ! ssh -o BatchMode=yes -T git@github.com 2>&1 | grep -qi "successfully authenticated"; then
  echo "ERROR: GitHub SSH authentication failed."
  echo "Make sure you SSH'd into the node with agent forwarding:"
  echo "  ssh -A <user>@<cloudlab-node>"
  exit 1
fi

# ---------- system dependencies ----------
echo "[bootstrap] installing system dependencies"
$SUDO apt-get update
$SUDO apt-get install -y \
  git curl \
  make gcc g++ cmake pkg-config nasm \
  libboost-dev libboost-regex-dev \
  zlib1g-dev \
  libnl-3-dev libnl-route-3-dev \
  libnuma-dev uuid-dev \
  libssl-dev libaio-dev \
  libcunit1-dev \
  libclang-dev libncurses-dev \
  meson python3-pyelftools \
  libudev-dev

# ---------- clone or update repo ----------
if [ -d "$DIR/.git" ]; then
  echo "[bootstrap] updating existing repo"
  cd "$DIR"
  git fetch --all
  git reset --hard origin/HEAD
else
  echo "[bootstrap] cloning repo"
  rm -rf "$DIR"
  git clone "$REPO" "$DIR"
  cd "$DIR"
fi

# ---------- Rust nightly ----------
if ! command -v rustup >/dev/null 2>&1; then
  echo "[bootstrap] installing rustup (nightly)"
  curl https://sh.rustup.rs -sSf | sh -s -- -y --default-toolchain=nightly
fi

# Load cargo into this shell
if [ -f "$HOME/.cargo/env" ]; then
  source "$HOME/.cargo/env"
elif [ -f "/root/.cargo/env" ]; then
  source "/root/.cargo/env"
else
  echo "ERROR: cargo environment not found after rustup install"
  exit 1
fi

# ---------- build ----------
echo "[bootstrap] building junction"
./scripts/build.sh

# ---------- Caladan setup (expected to be run twice) ----------
echo "[bootstrap] caladan setup (1/2)"
$SUDO lib/caladan/scripts/setup_machine.sh

echo "[bootstrap] caladan setup (2/2)"
$SUDO lib/caladan/scripts/setup_machine.sh

echo "[bootstrap] complete $(date -Is)"
echo "[bootstrap] log written to $LOG"
