FROM node:22-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends git openssh-client ca-certificates curl chromium tmux jq unzip \
       chromium-sandbox xvfb x11vnc fluxbox novnc websockify fonts-liberation \
    && rm -rf /var/lib/apt/lists/*

RUN npm install -g @anthropic-ai/claude-code @playwright/mcp@0.0.86

# Watchable browser (see start-browser.sh and README "Claude's browser").
COPY --chmod=755 start-browser.sh entrypoint.sh /usr/local/bin/

USER node
WORKDIR /workspace

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
