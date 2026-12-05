# Home Lab: Self-Hosted Photo Platform, Automated Backups and Linux Ops

A home lab I built and run myself to learn DevOps by doing it with real data
that I can't afford to lose: my family's photos.

**Skills shown:** Docker and Docker Compose · Linux (Ubuntu, Kali) · Bash · PowerShell ·
PostgreSQL · Redis/Valkey job queues · cron and Task Scheduler · SSH key auth ·
Git and GitHub · backup design and verification · hardware troubleshooting

---

## What's running

```mermaid
flowchart LR
    P1[iPhone 1] -->|auto backup| S1
    P2[iPhone 2] -->|auto backup| S2
    PC[Windows PC] -->|nightly tar + scp over SSH| BK[(Backup drive)]

    subgraph WS[Ubuntu server: HP Z420, Xeon, ECC RAM, 3 data drives]
        S1[Immich stack 1<br/>server · Postgres · Valkey] --> ML[Shared ML container]
        S2[Immich stack 2<br/>server · Postgres · Valkey] --> ML
        S1 -->|nightly DB dump| D1[(Photo drive A)]
        S2 --> D2[(Photo drive B)]
        D1 -->|3 AM cron: verify + copy| BK
    end
```

| Component | What it does | Tech |
|---|---|---|
| Photo platform | Two isolated [Immich](https://immich.app) stacks, one per phone, each on its own drive | Docker Compose, PostgreSQL (pgvector), Valkey, ML |
| Shared ML service | Second stack reuses the first stack's machine-learning container across Docker networks, saving RAM on a 6 GB machine | External Docker networks |
| Off-disk DB backup | Copies nightly database dumps to a *different physical drive*, checks integrity, keeps 30 days | Bash, cron, rsync, gzip |
| PC → server backup | Nightly compressed archives of important folders, with rotation and logging | PowerShell, tar, scp, Task Scheduler |
| Offline copy | Verified byte-for-byte snapshot of photos and DB dumps on removable media | rsync, checksums |
| Patch management | Regular full upgrades and reboot checks on 3 Linux machines | apt, systemd |

---

## Projects in this repo

### 1. Second Immich instance with a shared ML container → [`immich/second-instance/`](immich/second-instance/)
Running two copies of the same multi-container app on one host without clashes:
unique project, service and container names; a different host port; a separate
data drive; and its own database with a randomly generated password kept only in
`.env` (never committed). To fit in limited RAM, it **joins the first stack's
network** and uses its ML container instead of running a second one.

### 2. Off-disk PostgreSQL backup → [`backups/immich-db-backup.sh`](backups/immich-db-backup.sh)
**Problem:** Immich dumps its database every night, but onto the *same drive as the photos*.
One disk failure would lose both.
**Fix:** a cron job at 03:00 that
1. alerts if the newest dump is older than 26 h (catches a silently stopped job)
2. runs `gzip -t` on every dump before trusting it
3. copies only new dumps to a separate disk
4. prunes copies older than 30 days
5. logs one summary line per run (`copied=1 pruned=0 kept=30 newest_age=1h`)

### 3. Windows → Linux nightly backup → [`backups/windows-to-linux/`](backups/windows-to-linux/)
PowerShell script that tars each folder, uploads over SSH with key auth, keeps the
newest 7 per folder, and logs results. It fails safely: if the server is
unreachable it skips the run and logs an error instead of half-running.

### 4. Open-source contribution
Wrote and tested a Dockerfile for a Node.js app in the
[fork-commit-merge](https://github.com/fork-commit-merge/fork-commit-merge) project.
**[PR #8788](https://github.com/fork-commit-merge/fork-commit-merge/pull/8788) was reviewed and merged.**
Workflow: fork → clone → branch → build and test locally → commit → push → PR → review → merge.

---

## Troubleshooting log
Real problems I hit and how I diagnosed them → [`docs/troubleshooting.md`](docs/troubleshooting.md)

A few highlights:
- **Server wouldn't boot after a RAM upgrade:** mixed non-ECC memory with ECC; identified, removed, and confirmed ECC active again via the kernel's EDAC driver.
- **SSH key rejected:** an invisible UTF-8 byte-order mark added by PowerShell at the start of `authorized_keys`. Found it with `cat -A`, fixed with `sed`.
- **Failing USB drive:** I/O errors and disconnects in `dmesg`. Replaced the drive and verified the new copy byte-for-byte before trusting it.

---

## What I'd do next
- [ ] Extend the off-disk DB backup to the second instance
- [ ] Add alerts (email or push) when a backup check fails
- [ ] Upgrade server RAM to 32 GB ECC Registered
- [ ] Python data pipeline over the photo metadata (batching, retries, privacy filtering)
- [ ] Move one service to AWS and manage it with Terraform

## Security notes
No secrets, IP addresses or personal data are stored in this repo.
Passwords live in `.env` files with `chmod 600` on the server; see `.env.example` for the shape.
