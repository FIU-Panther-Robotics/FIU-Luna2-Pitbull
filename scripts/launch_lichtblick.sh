#!/usr/bin/env bash
# This script launches the Lichtblick telemetry workflow from WSL2 by loading
# optional untracked local overrides (config.local.env) and environment
# defaults without hardcoding private team IPs or usernames in Git, prompting
# interactively for the SSH user, target host/IP, and bridge port with numeric
# port validation, polling until the Foxglove WebSocket bridge port is
# reachable over TCP, querying active ROS 2 topics over SSH when key-based
# authentication succeeds without blocking if unavailable, and opening the
# Lichtblick web UI while printing the target WebSocket URL to connect to.
set -euo pipefail

# Resolve the directory containing this script so relative paths work regardless
# of where the user runs the script from.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load optional untracked local overrides (e.g., team IPs/usernames) if present.
# Users can override the config path with ROS_BRIDGE_CONFIG.
LOCAL_CONFIG="${ROS_BRIDGE_CONFIG:-${SCRIPT_DIR}/../config.local.env}"
if [ -f "$LOCAL_CONFIG" ]; then
  # shellcheck disable=SC1090
  source "$LOCAL_CONFIG"
fi

# Set generic defaults that can be overridden via environment variables or
# config.local.env without hardcoding private team details in Git.
DEFAULT_USER="${ROS_BRIDGE_USER:-robot_user}"
DEFAULT_HOST="${ROS_BRIDGE_HOST:-localhost}"
DEFAULT_PORT="${ROS_BRIDGE_PORT:-8765}"
LICHTBLICK_URL="${LICHTBLICK_URL:-http://localhost:8081/}"

# Prompt interactively for SSH username, target host/IP, and bridge port,
# falling back to the configured default when the user presses Enter.
read -r -p "Enter SSH user [${DEFAULT_USER}]: " TARGET_USER
TARGET_USER="${TARGET_USER:-$DEFAULT_USER}"

read -r -p "Enter target IP or hostname [${DEFAULT_HOST}]: " TARGET_HOST
TARGET_HOST="${TARGET_HOST:-$DEFAULT_HOST}"

read -r -p "Enter foxglove_bridge port [${DEFAULT_PORT}]: " BRIDGE_PORT
BRIDGE_PORT="${BRIDGE_PORT:-$DEFAULT_PORT}"

# Validate that the port is numeric and within the valid TCP/UDP port range.
if ! [[ "$BRIDGE_PORT" =~ ^[0-9]+$ ]] || [ "$BRIDGE_PORT" -lt 1 ] || [ "$BRIDGE_PORT" -gt 65535 ]; then
  echo "Invalid port '$BRIDGE_PORT'. Enter a number between 1 and 65535." >&2
  exit 1
fi

# Poll the target port until foxglove_bridge accepts TCP connections.
echo "Waiting for bridge at ${TARGET_HOST}:${BRIDGE_PORT}..."
until timeout 2 bash -c "</dev/tcp/${TARGET_HOST}/${BRIDGE_PORT}" 2>/dev/null; do
  sleep 2
done
echo "TCP port ${BRIDGE_PORT} is reachable on ${TARGET_HOST}."

# Query active ROS 2 topics over SSH if key-based authentication succeeds;
# do not abort if SSH is unavailable so Lichtblick can still be opened.
echo "Querying active ROS 2 topics on ${TARGET_HOST}..."
ssh -o BatchMode=yes -o ConnectTimeout=5 "${TARGET_USER}@${TARGET_HOST}" \
  "source /opt/ros/jazzy/setup.bash && ros2 topic list" || \
  echo "Could not query ROS 2 topics via SSH (check SSH key/auth); continuing."

# Open the Lichtblick UI using whichever launcher is available in WSL2/Linux.
echo "Opening Lichtblick at ${LICHTBLICK_URL}..."
if command -v wslview >/dev/null 2>&1; then
  wslview "$LICHTBLICK_URL"
elif command -v cmd.exe >/dev/null 2>&1; then
  cmd.exe /c start "" "$LICHTBLICK_URL" >/dev/null 2>&1
else
  xdg-open "$LICHTBLICK_URL" >/dev/null 2>&1 &
fi

# Remind the user which WebSocket endpoint to connect to inside Lichtblick.
echo "Connect Lichtblick to: ws://${TARGET_HOST}:${BRIDGE_PORT}"
