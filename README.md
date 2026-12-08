# Home Lab: Self-Hosted Photo Platform & Automated Backups

I run a self-hosted photo backup service on my own Linux server, giving two iPhones
automatic photo backup without paying for cloud storage. I built the deployment,
the storage layout, the backup automation and the monitoring myself, and I keep it running.

**Stack:** Ubuntu Server · Docker Compose · PostgreSQL · Redis (Valkey) · Bash · cron · PowerShell · SSH · rsync · Uptime Kuma · ntfy · Portainer

---

## What it does

| Component | What it does |
|---|---|
| **Primary Immich stack** | Photo and video backup from my iPhone, with face recognition and smart search (4 containers) |
| **Second, isolated Immich stack** | A separate instance for a family member: its own database, cache and storage disk, so the two libraries never mix |
| **Shared machine-learning service** | The second stack reuses the first stack's ML container across Docker networks, so both fit on the original **~5 GB of RAM** |
| **Off-disk database backups** | A nightly Bash job verifies Immich's database dumps and copies them to a different physical drive |
| **PC → server backups** | A nightly PowerShell job archives folders from my Windows PC and ships them to the server over SSH |
| **Monitoring and alerts** | Uptime Kuma checks every container and both Immich APIs, and sends Down/Up alerts to my phone through ntfy |
| **Status screen** | The server's own monitor boots straight into a full-screen status page (green/red per service) |
| **Dashboard** | Portainer CE for viewing logs and restarting containers from a browser |

## Architecture

```mermaid
flowchart LR
    phoneA[iPhone A] -->|Immich app| srvA
    phoneB[iPhone B] -->|Immich app| srvB
    pc[Windows PC] -->|nightly tar + scp over SSH| bk

    subgraph server[Ubuntu server: HP Z420, 4 drives]
        subgraph A[Stack 1 · port 2283]
            srvA[immich-server] --> redisA[(Redis)]
            srvA --> pgA[(PostgreSQL)]
            srvA --> ml[machine-learning]
        end
        subgraph B[Stack 2 · port 2284]
            srvB[immich-server] --> redisB[(Redis)]
            srvB --> pgB[(PostgreSQL)]
        end
        srvB -. shared Docker network .-> ml

        kuma[Uptime Kuma] -. checks .-> srvA
        kuma -. checks .-> srvB
        kuma --> screen[Status screen]

        pgA -->|02:00 dump| photosA[/data2: photos + dumps/]
        photosA -->|03:00 verify + copy| bk[/data: backups/]
    end
    kuma -->|ntfy push| phoneA
```

**Drive layout:** one disk per job, so a single failed drive can't take out both the data and its backup.

| Drive | Holds |
|---|---|
| 128 GB SSD | OS + both PostgreSQL databases (databases do best on SSD) |
| `/data2` (1 TB) | Stack 1 photos + Immich's own nightly DB dumps |
| `/data3` (1 TB) | Stack 2 photos |
| `/data` (1 TB) | Backups: verified DB dumps, PC archives |

## Repository layout

```
immich/
  primary/            official Immich compose file + example .env
  second-instance/    my modified compose: renamed services, port 2284, shared ML network
backups/
  immich-db/          Bash: verify + copy DB dumps off-disk (cron, 03:00)
  windows-to-linux/   PowerShell: tar + scp to the server (Task Scheduler, 20:00)
monitoring/
  uptime-kuma/        compose file for the monitor + alerts
  portainer/          compose file for the dashboard
  status-screen/      kiosk autostart: full-screen status page on the server's monitor
docs/
  lessons-learned.md  problems I hit and how I solved them
  troubleshooting.md  incident notes: symptom → diagnosis → fix → lesson
  hardware.md         server specs and the RAM upgrade
```

## Key decisions

- **Separate stacks instead of two users on one server.** Fully isolated data and
  databases: one instance can be upgraded, restored or removed without touching the other.
- **Bind mounts, not Docker-managed volumes.** Photos and databases live in folders I
  chose, so `docker compose down -v` can't delete them, and backup tools can see them.
- **Shared ML instead of a second ML container.** Saved about 1 GB of RAM on what was then a 5 GB machine.
  Required renaming the second stack's services (`DB_HOSTNAME`, `REDIS_HOSTNAME`) so they
  don't clash with the first stack's `database`/`redis` names on the shared network.
- **Verify before trusting a backup.** The DB backup script runs `gzip -t` on every dump,
  and warns if the newest dump is over 26 h old (catches a silently stopped backup job).
- **Check the app, not just the container.** A container can be running while the app
  inside is broken, so each Immich stack has a container check *and* an API check
  (`/api/server/ping` must answer `pong`).
- **Least privilege for the status screen.** It runs as a separate auto-login user with
  no sudo, so a screen left on in the room can't be used to change the server.

## Results

- Both phones back up automatically. The second instance ingested its first 155 photos and videos within minutes.
- Nightly DB backups run unattended from cron and are logged and checked for integrity, with 30-day retention.
- One-time full copy of both photo libraries to removable media, **verified byte-for-byte**
  after a remount. (An earlier USB stick failed this check with I/O errors, so I'm glad I verified.)
- **Alerts tested end to end:** stopping a throwaway test container sent a Down alert to my
  phone, and starting it sent an Up alert.
- **Reboot tested:** after a full power cycle, all 8 containers came back on their own and the
  status screen came up green with no one logging in.
- **RAM upgraded from 6 GB to 16 GB**, leaving about 11 GB free with everything running.

## What's next

- [ ] Do a full **restore test** of an Immich database dump into a scratch stack
- [ ] Add automatic off-disk copies of the photo libraries themselves (not only the databases)
- [ ] Extend the DB backup job to cover the second instance
- [x] Monitoring and alerts (Uptime Kuma + ntfy) so a stopped container gets noticed
- [x] RAM upgrade, 6 GB → 16 GB (see [docs/hardware.md](docs/hardware.md))
- [ ] Nightly backup of the Uptime Kuma and Portainer settings (script written, not deployed yet)

---

Related: [my merged open-source PR](https://github.com/fork-commit-merge/fork-commit-merge/pull/8788) (a Dockerfile for a Node.js app).
