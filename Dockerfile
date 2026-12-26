ARG BASE_IMAGE=devpanel/nodejs:26-base
FROM ${BASE_IMAGE}

# Pin main app and primary CLI packages so each SemVer release is reproducible.
ARG PI_ROAM_VERSION=1.12.0
ARG OPENCODE_VERSION=1.19.6
ARG CLAUDE_CODE_VERSION=2.1.358
ARG CODEX_VERSION=0.180.0
ARG GEMINI_CLI_VERSION=0.74.1
ARG GROK_CLI_VERSION=1.0.116

# AI API keys — pass at runtime, never bake values into the image
ENV ANTHROPIC_API_KEY=""
ENV OPENAI_API_KEY=""
ENV GEMINI_API_KEY=""
ENV XAI_API_KEY=""
ENV LANGCHAIN_API_KEY=""

USER root

# Install AI SDKs globally
RUN npm install -g \
    @anthropic-ai/sdk \
    openai \
    @google/genai \
    @ai-sdk/xai \
    ai \
    langchain

# Codex CLI — pinned
RUN npm install -g "@openai/codex@${CODEX_VERSION}" \
    && codex --version

# OpenCode requires --allow-scripts for its native binary setup
RUN npm install -g --allow-scripts=opencode-ai "opencode-ai@${OPENCODE_VERSION}" \
    && opencode --version

# AI coding CLIs: Gemini CLI, Claude Code, Grok CLI — pinned
RUN npm install -g \
      "@google/gemini-cli@${GEMINI_CLI_VERSION}" \
      "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
      "@xai-official/grok@${GROK_CLI_VERSION}" \
      --allow-scripts=@anthropic-ai/claude-code,@xai-official/grok \
    && gemini --version && claude --version && grok --version \
    && rm -rf /root/.grok

ENV CLAUDE_CODE_EXECUTABLE=/usr/local/bin/claude

# Pi Roam (https://pi.dev) — official package @earendil-works/pi-roam.
# Do NOT install the unrelated npm package `pi-roam` (0.1.2).
# Install project-locally; a global install can leave the server unable to start.
RUN mkdir -p /opt/pi-roam && cd /opt/pi-roam && npm init -y >/dev/null \
    && npm install "@earendil-works/pi-roam@${PI_ROAM_VERSION}" \
    && chmod -R a+rX /opt/pi-roam \
    && ln -sf /opt/pi-roam/node_modules/.bin/pi-roam /usr/local/bin/pi-roam \
    && pi-roam --version \
    && npm cache clean --force

# Runtime defaults. Do not override the base image PORT=3000.
# PI_ROAM_DIR is resolved at runtime from APP_ROOT / WEB_ROOT.
# Do not hard-code EXPOSE; the listen port comes from PORT at runtime.

COPY scripts /scripts
RUN chmod +x /scripts/docker-entrypoint.sh

USER www

#=== Start
CMD ["/bin/bash", "-c", "/scripts/docker-entrypoint.sh"]
