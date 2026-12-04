#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_CONFIG="${ROS_BRIDGE_CONFIG:-${SCRIPT_DIR}/../config.local.env}"

if [ -f "$LOCAL_CONFIG" ]; then
  # shellcheck disable=SC1090
  source "$LOCAL_CONFIG"
fi

DEFAULT_USER="${ROS_BRIDGE_USER:-robot_user}"
DEFAULT_HOST="${ROS_BRIDGE_HOST:-localhost}"
DEFAULT_PORT="${ROS_BRIDGE_PORT:-8765}"
LICHTBLICK_URL="${LICHTBLICK_URL:-http://localhost:8081/}"

read -r -p "Enter SSH user [${DEFAULT_USER}]: " TARGET_USER
TARGET_USER="${TARGET_USER:-$DEFAULT_USER}"

read -r -p "Enter target IP or hostname [${DEFAULT_HOST}]: " TARGET_HOST
TARGET_HOST="${TARGET_HOST:-$DEFAULT_HOST}"

read -r -p "Enter foxglove_bridge port [${DEFAULT_PORT}]: " BRIDGE_PORT
BRIDGE_PORT="${BRIDGE_PORT:-$DEFAULT_PORT}"

if ! [[ "$BRIDGE_PORT" =~ ^[0-9]+$ ]] || [ "$BRIDGE_PORT" -lt 1 ] || [ "$BRIDGE_PORT" -gt 65535 ]; then
  echo "Invalid port '$BRIDGE_PORT'. Enter a number between 1 and 65535." >&2
  exit 1
fi

echo "Waiting for bridge at ${TARGET_HOST}:${BRIDGE_PORT}..."
until timeout 2 bash -c "</dev/tcp/${TARGET_HOST}/${BRIDGE_PORT}" 2>/dev/null; do
  sleep 2
done
echo "TCP port ${BRIDGE_PORT} is reachable on ${TARGET_HOST}."

echo "Fetching active ROS 2 topics from ${TARGET_HOST}..."
ssh -o BatchMode=yes -o ConnectTimeout=5 "${TARGET_USER}@${TARGET_HOST}" \
  "source /opt/ros/jazzy/setup.bash && ros2 topic list" || \
  echo "Could not query ROS 2 topics via SSH (check SSH key/auth); continuing."

echo "Opening Lichtblick at ${LICHTBLICK_URL}..."
if command -v wslview >/dev/null 2>&1; then
  wslview "$LICHTBLICK_URL"
elif command -v cmd.exe >/dev/null 2>&1; then
  cmd.exe /c start "" "$LICHTBLICK_URL" >/dev/null 2>&1
else
  xdg-open "$LICHTBLICK_URL" >/dev/null 2>&1 &
fi

echo "Connect Lichtblick to: ws://${TARGET_HOST}:${BRIDGE_PORT}"
