# Primary Immich stack

This stack uses the **unmodified official** Immich `docker-compose.yml`. I don't vendor it
here, because Immich asks you to always take the one matching the current release:

```bash
mkdir ~/immich-app && cd ~/immich-app
wget -O docker-compose.yml https://github.com/immich-app/immich/releases/latest/download/docker-compose.yml
cp example.env .env      # then edit it, see example.env in this folder
chmod 600 .env
docker compose up -d
```

What I customized is all in [`example.env`](example.env): photos on a dedicated data drive,
the database on the SSD, and a random DB password.

It runs 4 containers: `immich_server`, `immich_machine_learning`, `immich_redis`, `immich_postgres`.
Only port 2283 is published. Postgres and Redis can only be reached from inside the Docker network.

**Updating:** read the release notes first (Immich sometimes has breaking changes), then
`docker compose pull && docker compose up -d`. The data lives in bind-mounted folders, so
containers can be replaced safely.
