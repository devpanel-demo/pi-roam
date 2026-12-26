#!/bin/bash
# Turn on bash's job control
set -m

DATA_ROOT="${APP_ROOT:-${WEB_ROOT:-/var/www/html}}"
APP_ROOT="${APP_ROOT:-$DATA_ROOT}"
WEB_ROOT="${WEB_ROOT:-$DATA_ROOT}"
export PI_ROAM_DIR="${PI_ROAM_DIR:-$DATA_ROOT/.pi-roam}"

# --- Custom packages ---
[ -f "$APP_ROOT/.devpanel/custom_package_installer.sh" ] && /bin/bash "$APP_ROOT/.devpanel/custom_package_installer.sh" >> /tmp/custom_package_installer.log

# --- code-server ---
if [[ "$CODES_ENABLE" == "yes" ]]; then
if [[ "$CODES_AUTH" == "yes" ]]; then
sudo -u www -E -- code-server --port $CODES_PORT --host 0.0.0.0 $CODES_WORKING_DIR --user-data-dir=$CODES_USER_DATA_DIR &
else
sudo -u www -E -- code-server --auth none --port $CODES_PORT --host 0.0.0.0 $CODES_WORKING_DIR --user-data-dir=$CODES_USER_DATA_DIR &
fi
fi

# --- App command override ---
if [ -n "$DP_APP_CMD" ]; then
  echo "🚀 Running: $DP_APP_CMD"
  cd "$WEB_ROOT"
  eval "$DP_APP_CMD"
  exit $?
fi

# --- Pi Roam (default foreground main process) ---
mkdir -p "$PI_ROAM_DIR"
chmod 700 "$PI_ROAM_DIR" 2>/dev/null || true

public_host_args=()
public_host="${PI_ROAM_PUBLIC_HOST:-${DP_HOSTNAME:-}}"
if [[ -n "$public_host" ]]; then
  public_host_args=(--public-host "$public_host")
fi

echo "🚀 Starting Pi Roam on 0.0.0.0:${PORT:-3000} (dir: $PI_ROAM_DIR)"
exec pi-roam server --dir "$PI_ROAM_DIR" --host 0.0.0.0 --port "${PORT:-3000}" "${public_host_args[@]}"
