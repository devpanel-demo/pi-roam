#!/bin/bash
# Turn on bash's job control
set -m

DATA_ROOT="${APP_ROOT:-${WEB_ROOT:-/var/www/html}}"
APP_ROOT="${APP_ROOT:-$DATA_ROOT}"
WEB_ROOT="${WEB_ROOT:-$DATA_ROOT}"
export PI_ROAM_DIR="${PI_ROAM_DIR:-$DATA_ROOT/.pi-roam}"

# --- Custom packages ---
[ -f "$APP_ROOT/.devpanel/custom_package_installer.sh" ] && /bin/bash "$APP_ROOT/.devpanel/custom_package_installer.sh" >> /tmp/custom_package_installer.log

# --- LiteLLM defaults (BYOK wins) ---
# DevPanel injects DP_AI_VIRTUAL_KEY and DP_AI_BASE_URL when isUsingAIKey is on.
# Map those onto provider env vars only when the matching user keys are empty.
# Never write $PI_ROAM_DIR: stored Pi Roam provider settings stay untouched.
apply_litellm_defaults() {
  local toggle litellm_base

  toggle="$(printf '%s' "${DP_AI_USE_LITELLM:-}" | tr '[:upper:]' '[:lower:]')"
  case "$toggle" in
    false|0|no) return 0 ;;
  esac

  if [ -z "${DP_AI_VIRTUAL_KEY:-}" ] || [ -z "${DP_AI_BASE_URL:-}" ]; then
    return 0
  fi

  litellm_base="${DP_AI_BASE_URL}"
  while [ "${litellm_base%/}" != "$litellm_base" ]; do
    litellm_base="${litellm_base%/}"
  done
  if [ -z "$litellm_base" ]; then
    return 0
  fi

  # OpenAI-compatible SDKs and Codex. Leave both vars alone when BYOK is set.
  if [ -z "${OPENAI_API_KEY:-}" ] && [ -z "${OPENAI_BASE_URL:-}" ]; then
    export OPENAI_API_KEY="$DP_AI_VIRTUAL_KEY"
    export OPENAI_BASE_URL="${litellm_base}/v1"
  fi

  # Claude Code / Anthropic clients expect a bearer token, not ANTHROPIC_API_KEY.
  if [ -z "${ANTHROPIC_API_KEY:-}" ] && [ -z "${ANTHROPIC_AUTH_TOKEN:-}" ] && [ -z "${ANTHROPIC_BASE_URL:-}" ]; then
    export ANTHROPIC_AUTH_TOKEN="$DP_AI_VIRTUAL_KEY"
    export ANTHROPIC_BASE_URL="$litellm_base"
  fi
}
apply_litellm_defaults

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
