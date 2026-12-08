#!/bin/bash
# Runs at login for the unprivileged "kiosk" user (see status-screen.desktop).
# Wait until Uptime Kuma answers on port 3001, then show the status page full-screen.
until (exec 3<>/dev/tcp/127.0.0.1/3001) 2>/dev/null; do
  sleep 2
done
exec firefox --kiosk http://127.0.0.1:3001/status/homelab
