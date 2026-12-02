#!/bin/sh
# Optional session daemons started by mango (exec_once).
# Nothing in here is required for the rice to work: each daemon is only
# started when its binary actually exists, so a fresh install stays error-free.

# mplug: personal IPC/plugin daemon (not in the Void repos).
if command -v mplug >/dev/null 2>&1; then
    mplug daemon >/dev/null 2>&1 &
fi

exit 0
