# Pi Roam on DevPanel

Standalone DevPanel Docker template for [Pi Roam](https://pi.dev) (`@earendil-works/pi-roam`). The image is published to Docker Hub as `devpanel/pi-roam`.

This template installs the official Earendil package `@earendil-works/pi-roam` pinned to `1.12.0`. The unrelated npm package `pi-roam` `0.1.2` is a different project and is left out of this image.

Pi Roam starts automatically as the container's foreground main process on `0.0.0.0:${PORT:-3000}`. `DP_APP_CMD` is an optional override.

## Deploy on DevPanel

1. Create a Node.js application and set the container image to `devpanel/pi-roam:latest` (or a pinned `devpanel/pi-roam:vX.Y.Z` tag).
2. Set the application port with `PORT` when needed. Pi Roam listens on `$PORT`, and the entrypoint defaults to `3000` if `PORT` is unset. The image does not hard-code `EXPOSE`.
3. Persist the application mount (`$APP_ROOT` or `$WEB_ROOT`). Pi Roam stores its data in `${PI_ROAM_DIR:-${APP_ROOT:-${WEB_ROOT}}/.pi-roam}`.
4. Open the application URL. Copy the first-login owner sign-in link from the pod logs.

DevPanel injects `DP_HOSTNAME` with the public hostname. The entrypoint passes that value as `--public-host` so Ingress requests are accepted.

### Default process

When `DP_APP_CMD` is empty, the entrypoint runs:

```bash
DATA_ROOT="${APP_ROOT:-${WEB_ROOT}}"
mkdir -p "${PI_ROAM_DIR:-$DATA_ROOT/.pi-roam}"
exec pi-roam server \
  --dir "${PI_ROAM_DIR:-$DATA_ROOT/.pi-roam}" \
  --host 0.0.0.0 \
  --port "${PORT:-3000}" \
  --public-host "${PI_ROAM_PUBLIC_HOST:-$DP_HOSTNAME}"
```

`--public-host` is added only when `PI_ROAM_PUBLIC_HOST` or `DP_HOSTNAME` is non-empty.

### Optional `DP_APP_CMD` override

Set `DP_APP_CMD` only when you want to replace the default Pi Roam process. DevPanel then runs your command from `$WEB_ROOT` instead.

Example override that still starts Pi Roam in the foreground:

```bash
mkdir -p "${PI_ROAM_DIR:-${APP_ROOT:-$WEB_ROOT}/.pi-roam}" && exec pi-roam server --dir "${PI_ROAM_DIR:-${APP_ROOT:-$WEB_ROOT}/.pi-roam}" --host 0.0.0.0 --port "${PORT:-3000}" --public-host "$DP_HOSTNAME"
```

## Ingress, `PORT`, and `403`

Pi Roam ignores the `PORT` environment variable. The listen port must be passed with `--port`. This image always passes `--port "${PORT:-3000}"`.

Behind DevPanel Ingress, Pi Roam must be told the public hostname. `--public-host` (or a matching Public address in Settings) admits that hostname; other non-loopback `Host` values are refused with **403**. Set `DP_HOSTNAME` (DevPanel does this) or `PI_ROAM_PUBLIC_HOST`.

The proxy must forward the original `Host` header and WebSocket upgrades.

## First login

On first start, Pi Roam prints a one-time owner sign-in link in the container / pod logs. Open that link to become the owner.

If you need a fresh link later, run:

```bash
pi-roam login --link --dir "${PI_ROAM_DIR:-${APP_ROOT:-$WEB_ROOT}/.pi-roam}"
```

Treat the owner link like a password. Whoever opens it first becomes the owner.

## Environment variables

| Variable | Default | Description |
|---|---|---|
| `PORT` | `3000` if unset | Runtime listen port. The entrypoint passes `--port "${PORT:-3000}"`. Pi Roam itself ignores `PORT`. The Dockerfile does not `EXPOSE` a fixed port. |
| `PI_ROAM_DIR` | `${APP_ROOT:-${WEB_ROOT}}/.pi-roam` | Pi Roam data directory (`--dir`). Defaults dynamically from `$APP_ROOT`, then `$WEB_ROOT`. Falls back to `/var/www/html/.pi-roam` only if neither is set. Keep this on persistent storage. |
| `PI_ROAM_PUBLIC_HOST` | *(unset)* | Public hostname for `--public-host`. Falls back to `DP_HOSTNAME`. |
| `DP_HOSTNAME` | set by DevPanel | Public application hostname used when `PI_ROAM_PUBLIC_HOST` is empty. |
| `DP_APP_CMD` | *(unset)* | Optional override. When set, this command runs instead of Pi Roam. |
| `CODES_ENABLE` | `yes` | Start code-server on port `8080` when `yes`. |
| `ANTHROPIC_API_KEY` | `""` | Anthropic API key for Claude / Claude Code. |
| `OPENAI_API_KEY` | `""` | OpenAI API key for OpenAI / Codex. |
| `GEMINI_API_KEY` | `""` | Google Gemini API key. |
| `XAI_API_KEY` | `""` | xAI API key for Grok. |
| `LANGCHAIN_API_KEY` | `""` | LangChain API key. |
| `CLAUDE_CODE_EXECUTABLE` | `/usr/local/bin/claude` | Claude Code binary path. |

Pass API keys at runtime. They are empty in the image.

## Persistence

Pi Roam keeps sessions, sign-ins, keys, plugins, and project files under `--dir`. The default is `${APP_ROOT:-${WEB_ROOT}}/.pi-roam`, which lives on DevPanel's persistent application mount. If neither `$APP_ROOT` nor `$WEB_ROOT` is set, the entrypoint falls back to `/var/www/html/.pi-roam`.

- Mount or keep `$APP_ROOT` / `$WEB_ROOT` across restarts and upgrades.
- The directory is created with mode `0700` when possible.
- Back up `.pi-roam` before upgrading Pi Roam. A newer release may convert stored data.

## Image contents

Built from `devpanel/nodejs:26-base` (Debian Bookworm, Node 26.15.1, user `www`, code-server on `8080`):

- AI SDKs: `@anthropic-ai/sdk`, `openai`, `@google/genai`, `@ai-sdk/xai`, `ai`, `langchain`
- OpenCode (`opencode-ai`, CLI `opencode`)
- AI CLIs: `codex`, `gemini`, `claude`, `grok`
- Pi Roam installed project-locally in `/opt/pi-roam`, with `pi-roam` on `PATH`

The main app and primary CLI packages are pinned to exact versions via Dockerfile `ARG`s. Do not use floating `@latest` tags. Bump these pins together with `VERSION` for each new release.

| ARG | Package | Pinned version |
|---|---|---|
| `PI_ROAM_VERSION` | `@earendil-works/pi-roam` | `1.12.0` |
| `OPENCODE_VERSION` | `opencode-ai` | `1.19.6` |
| `CLAUDE_CODE_VERSION` | `@anthropic-ai/claude-code` | `2.1.358` |
| `CODEX_VERSION` | `@openai/codex` | `0.180.0` |
| `GEMINI_CLI_VERSION` | `@google/gemini-cli` | `0.74.1` |
| `GROK_CLI_VERSION` | `@xai-official/grok` | `1.0.116` |

## Release workflow

Image versions come from the `VERSION` file (`X.Y.Z` SemVer). Current version: `1.0.0`.

| Branch | Base image | Tags |
|---|---|---|
| `main` | `devpanel/nodejs:26-base` | `devpanel/pi-roam:latest`, `devpanel/pi-roam:v${VERSION}` |
| `develop` | `devpanel/nodejs:26-base-rc` | `devpanel/pi-roam:rc`, `devpanel/pi-roam:v${VERSION}-rc.${GITHUB_RUN_NUMBER}` |

On `main`, `devpanel/pi-roam:v${VERSION}` is immutable. If that tag already exists on Docker Hub, the publish workflow fails. Bump `VERSION` and the pinned package `ARG`s, commit, and push to `main` to publish a new release.

## CI automation

The `develop` branch and labels `ai-task`, `ai-review-round-0` through `ai-review-round-5`, `needs-human-review`, and `release` power the automated workflow:

1. Label an issue `ai-task` (or comment `@claude`) to implement on a branch from `main` and open a PR to `develop`.
2. AI review on `develop` squash-merges approved PRs, or runs a fix loop for up to 5 rounds.
3. After CI passes on `develop`, a Release PR `develop` → `main` is opened for manual review.

Required repository secrets:

| Secret | Purpose |
|---|---|
| `DOCKERHUB_USERNAME` | Docker Hub login and README sync |
| `DOCKERHUB_TOKEN` | Docker Hub publish and README sync |
| `ANTHROPIC_API_KEY` | Claude implement/review workflows |
| `PAT_TOKEN` | Push branches, open PRs, merge, and update workflow files |

## Local build

```bash
docker build -t devpanel/pi-roam:local .
docker run --rm -p 3000:3000 -e PORT=3000 -e DP_HOSTNAME=localhost -e APP_ROOT=/data -e WEB_ROOT=/data -v pi-roam-data:/data devpanel/pi-roam:local
```

Read the owner sign-in link from the container logs.
