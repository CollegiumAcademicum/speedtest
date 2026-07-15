#!/usr/bin/env bash
# Bootstrap script — run once on a fresh server to set up the deployment.
# Can be executed before the repo exists:
#   curl -fsSL https://raw.githubusercontent.com/YOUR_ORG/speedtest/main/setup.sh | bash
set -euo pipefail

REPO_URL="https://github.com/CollegiumAcademicum/speedtest.git"
INSTALL_DIR="/srv/containers/www/home/speedtest"
LINK_DIR="$HOME/speedtest"
SERVICE_NAME="speedtest"
SYSTEMD_DIR="/etc/systemd/system"

info() { echo "[setup] $*"; }
warn() { echo "[setup] WARNING: $*" >&2; }
die()  { echo "[setup] ERROR: $*" >&2; exit 1; }

info "Checking prerequisites..."
command -v podman >/dev/null 2>&1 || die "podman is not installed."
command -v podman compose >/dev/null 2>&1 \
  || command -v podman-compose >/dev/null 2>&1 \
  || die "podman-compose is not installed."
command -v git >/dev/null 2>&1 || die "git is not installed."
command -v systemctl >/dev/null 2>&1 || warn "systemctl not found — skipping service setup."

if [ -d "$INSTALL_DIR/.git" ]; then
    info "Repo already exists at $INSTALL_DIR — pulling latest..."
    git -C "$INSTALL_DIR" pull
else
    info "Cloning repo to $INSTALL_DIR..."
    mkdir -p "$(dirname "$INSTALL_DIR")"
    git clone "$REPO_URL" "$INSTALL_DIR"
fi

if [ -L "$LINK_DIR" ]; then
    info "Symlink $LINK_DIR already exists — skipping."
elif [ -d "$LINK_DIR" ]; then
    warn "$LINK_DIR is a real directory. Move contents to $INSTALL_DIR if needed, then remove and re-run."
else
    ln -s "$INSTALL_DIR" "$LINK_DIR"
    info "Created symlink: $LINK_DIR -> $INSTALL_DIR"
fi

if command -v systemctl >/dev/null 2>&1; then
    info "Installing systemd service and update timer..."
    cp "$INSTALL_DIR/$SERVICE_NAME.service"        "$SYSTEMD_DIR/$SERVICE_NAME.service"
    cp "$INSTALL_DIR/$SERVICE_NAME-update.service" "$SYSTEMD_DIR/$SERVICE_NAME-update.service"
    cp "$INSTALL_DIR/$SERVICE_NAME-update.timer"   "$SYSTEMD_DIR/$SERVICE_NAME-update.timer"

    systemctl daemon-reload
    systemctl enable "$SERVICE_NAME.service"
    systemctl enable --now "$SERVICE_NAME-update.timer"
    info "Service enabled and nightly update timer active."
else
    warn "Skipped systemd setup — run manually if needed."
fi

echo ""
echo "Setup complete. Start with:"
echo "  cd $INSTALL_DIR && ./start.sh"