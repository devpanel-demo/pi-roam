# CLAUDE.md — devpanel-demo/pi-roam

## Purpose

Standalone DevPanel Docker template for [Pi Roam](https://pi.dev). Publishes `devpanel/pi-roam` to Docker Hub.

## Image conventions

- Base: `ARG BASE_IMAGE=devpanel/nodejs:26-base` / `FROM ${BASE_IMAGE}` (Debian Bookworm, Node 26.15.1, user `www`, code-server on 8080, `PORT=3000`).
- Do **not** install Tailscale.
- Install OpenCode globally: `npm install -g --allow-scripts=opencode-ai opencode-ai@${OPENCODE_VERSION}` (CLI `opencode`). Do **not** install OpenClaw.
- Keep AI SDKs/CLIs: `@anthropic-ai/sdk`, `openai`, `@openai/codex`, `@google/genai`, `@ai-sdk/xai`, `ai`, `langchain`, `@google/gemini-cli`, `@anthropic-ai/claude-code`, `@xai-official/grok`.
- Set `ENV CLAUDE_CODE_EXECUTABLE=/usr/local/bin/claude`.
- Install official Pi Roam project-locally in `/opt/pi-roam` with `npm install @earendil-works/pi-roam@${PI_ROAM_VERSION}`. Do **not** install the unrelated npm package `pi-roam`.
- Pin the main app and primary CLI packages to exact versions via Dockerfile `ARG`s. Do not use floating `@latest` tags. Bump those `ARG`s alongside `VERSION` for each new release:
  - `PI_ROAM_VERSION=1.12.0`
  - `OPENCODE_VERSION=1.19.6`
  - `CLAUDE_CODE_VERSION=2.1.358`
  - `CODEX_VERSION=0.180.0`
  - `GEMINI_CLI_VERSION=0.74.1`
  - `GROK_CLI_VERSION=1.0.116`
- Leave `PI_ROAM_DIR` unset in the image. At runtime it defaults to `${APP_ROOT:-${WEB_ROOT}}/.pi-roam`, falling back to `/var/www/html/.pi-roam` only if neither `$APP_ROOT` nor `$WEB_ROOT` is set.
- Do not override base `PORT=3000` and do not hard-code `EXPOSE`. The listen port is `$PORT` at runtime; the entrypoint defaults to `3000` when `PORT` is unset.
- Empty API key ENVs at build time; pass secrets at runtime.

## Entrypoint

`scripts/docker-entrypoint.sh` must:

1. Run `.devpanel/custom_package_installer.sh` when present.
2. Start code-server when `CODES_ENABLE=yes`.
3. If `DP_APP_CMD` is set, `cd "$WEB_ROOT"` and `eval "$DP_APP_CMD"`.
4. Otherwise resolve `DATA_ROOT="${APP_ROOT:-${WEB_ROOT:-/var/www/html}}"`, set `PI_ROAM_DIR="${PI_ROAM_DIR:-$DATA_ROOT/.pi-roam}"`, then `exec pi-roam server --dir "$PI_ROAM_DIR" --host 0.0.0.0 --port "${PORT:-3000}"` and add `--public-host` from `${PI_ROAM_PUBLIC_HOST:-${DP_HOSTNAME:-}}` when non-empty.

Pi Roam is the default foreground main process. Do not add `PI_ROAM_ENABLE` or a background `3100` listener.

## Versioning and publish

- `VERSION` must be SemVer `X.Y.Z`.
- When publishing a new release, bump `VERSION` and the pinned package `ARG`s together so the image stays reproducible.
- `main` builds from `devpanel/nodejs:26-base` and tags `devpanel/pi-roam:latest` and `devpanel/pi-roam:v${VERSION}`.
- `devpanel/pi-roam:v${VERSION}` is immutable. If it already exists, bump `VERSION`.
- `develop` builds from `devpanel/nodejs:26-base-rc` and tags `devpanel/pi-roam:rc` and `devpanel/pi-roam:v${VERSION}-rc.${GITHUB_RUN_NUMBER}`.

## AI pipeline

- Implement from `main`, open PRs targeting `develop` with labels `ai-task` and `ai-review-round-0`.
- Review comments must end with `REVIEW_DECISION: APPROVE` or `REVIEW_DECISION: REQUEST_CHANGES`.
- Detect that marker in the latest PR comment body. Do not filter by `author.login`.
- On approve, squash-merge with `gh pr merge` (do not use `gh pr review --approve` with the same `PAT_TOKEN`).
- On request changes, fix on the same branch, max 5 rounds (`ai-review-round-0`..`5`), then `needs-human-review`.
- After CI on `develop`, open a `release` PR from `develop` to `main` for manual merge.

## Required secrets

`DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, `ANTHROPIC_API_KEY`, `PAT_TOKEN`.
