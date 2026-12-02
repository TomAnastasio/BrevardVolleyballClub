#!/bin/bash
# Start the watchable browser in the background, then hand over to Claude Code.
/usr/local/bin/start-browser.sh
exec claude "$@"
