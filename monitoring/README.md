# Monitoring, alerts and status screen

If a container stops, my phone buzzes within a minute, and a screen on the server
itself shows green or red at a glance.

| Piece | What it does |
|---|---|
| **Uptime Kuma** (`:3001`) | 10 monitors: each Immich container through the Docker socket, an HTTP keyword check on each Immich API (`/api/server/ping` must answer `pong`), and Portainer |
| **ntfy** | Push notifications to my iPhone for every Down and Up event |
| **Status page** | A Kuma status page (`/status/homelab`) grouped by photo server |
| **Kiosk screen** | The server's own monitor auto-logs in as an unprivileged `kiosk` user and opens the status page full-screen |
| **Portainer CE** (`:9443`) | Dashboard for viewing logs and restarting containers |

## Why two kinds of checks

A container can be "running" while the app inside it is broken. So each Immich stack
gets both a **container check** (is it up?) and an **API check** (does the server
actually answer `pong`?).

## The status screen

- [`status-screen.sh`](status-screen/status-screen.sh) waits for Kuma's port to open
  before starting Firefox in `--kiosk` mode, so it works right after a reboot.
- [`status-screen.desktop`](status-screen/status-screen.desktop) goes in
  `~kiosk/.config/autostart/`. GDM auto-logs in the `kiosk` user
  (`AutomaticLogin=kiosk` in `/etc/gdm3/custom.conf`).
- The `kiosk` user has **no sudo**, and screen lock, idle blanking and suspend are turned
  off with `gsettings` for that user only.

## How I tested it

1. **Alert test:** I started a throwaway `nginx` container, added a monitor, then
   stopped it. My phone got a Down alert, and an Up alert when I started it again.
   I didn't stop real Immich containers for this.
2. **Reboot test:** after a full reboot, all 8 containers came back on their own
   (`restart: unless-stopped`), the kiosk logged in, the status page opened, and both
   API checks answered `pong`.

## Security notes

- The Docker socket is **root-equivalent**, even mounted `:ro`. Only these two trusted
  tools get it, both are LAN-only, and both use strong passwords.
- Portainer is used to **view and restart** the Immich stacks only. Their compose files
  are still edited in their own folders, so the files in this repo stay the source of truth.
