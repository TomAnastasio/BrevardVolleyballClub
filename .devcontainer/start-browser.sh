#!/bin/bash
# Starts a real, visible Chromium inside the container that the owner can
# watch and use from their own browser at http://localhost:6080 (noVNC), and
# that Claude drives through the "browser" MCP server (.mcp.json) over the
# Chrome DevTools port 9222, which only listens inside the container.
#
# Why this shape (owner's call, 2026-12-02): the owner signs in to sites by
# hand in this window, so passwords and 2FA codes never pass through Claude,
# and the container stays sealed off from the owner's real browser.
#
# Logins persist in /home/node/.browser-profile (the claude-home volume).
# Sign out of a site in the window to end Claude's access to it.
# Logs: /tmp/browser-logs/
set -u
export DISPLAY=:99
LOGS=/tmp/browser-logs
PROFILE=/home/node/.browser-profile
mkdir -p "$LOGS" "$PROFILE"

Xvfb :99 -screen 0 1600x900x24 -nolisten tcp >"$LOGS/xvfb.log" 2>&1 &
for _ in $(seq 1 50); do [ -e /tmp/.X11-unix/X99 ] && break; sleep 0.1; done

fluxbox >"$LOGS/fluxbox.log" 2>&1 &
# VNC only on the container's own loopback; noVNC is the one way in.
x11vnc -display :99 -localhost -nopw -forever -shared -rfbport 5900 -quiet \
  >"$LOGS/x11vnc.log" 2>&1 &
websockify --web=/usr/share/novnc 6080 localhost:5900 >"$LOGS/novnc.log" 2>&1 &

# Keep the browser open: if it's closed or crashes, reopen it, so Claude's
# browser tools always have something to attach to.
(
  sandbox_flag=""
  while true; do
    rm -f "$PROFILE"/Singleton*  # stale lock from a previous container
    started=$(date +%s)
    chromium $sandbox_flag \
      --user-data-dir="$PROFILE" \
      --remote-debugging-port=9222 \
      --no-first-run --no-default-browser-check \
      --disable-dev-shm-usage --start-maximized \
      about:blank >"$LOGS/chromium.log" 2>&1
    # The sandbox needs privileges some Docker setups block. Only trusted
    # admin sites are opened here, so fall back rather than have no browser.
    if [ -z "$sandbox_flag" ] && [ $(( $(date +%s) - started )) -lt 10 ] \
       && grep -q "No usable sandbox" "$LOGS/chromium.log"; then
      sandbox_flag="--no-sandbox"
      echo "chromium: sandbox unavailable, running with --no-sandbox" >>"$LOGS/fallback.log"
    fi
    sleep 2
  done
) &
