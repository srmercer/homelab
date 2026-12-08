# Lessons learned

These are real problems I ran into while building this lab, and what I took away from each.

### 1. A backup on the same disk isn't a backup
Immich creates nightly database dumps, but saves them **on the same drive as the photos**.
If that drive dies, both are gone. **Fix:** a cron job copies each dump to a different
physical drive ([immich-db-backup.sh](../backups/immich-db/immich-db-backup.sh)).

### 2. Verify backups, don't assume
I made a USB copy of both photo libraries. The first stick looked fine but **failed a
byte-for-byte comparison twice with I/O errors**. A second stick passed after a remount.
Without the check I'd have trusted a broken backup. The DB script applies the same idea:
it runs `gzip -t` on every dump and warns if the newest one is stale.

### 3. Shared Docker networks need unique service names
To share one ML container between two Immich stacks, the second stack joins the first
stack's network. Both stacks had services named `database` and `redis`, so on the shared
network those names became ambiguous. **Fix:** rename the second stack's services and
point the app at them with `DB_HOSTNAME` / `REDIS_HOSTNAME`.

### 4. Bind mounts protect data from `docker compose down -v`
`down -v` deletes Docker-managed volumes, along with anything stored in them. Immich keeps photos and
the database in **bind-mounted folders**, which Docker never deletes. I proved this in a
practice lab: a named volume lost its data after `down -v`, and a bind mount kept it.

### 5. PowerShell 5.1 pipes corrupt binary data
The obvious one-liner, piping `tar` output straight into `ssh`, doesn't work in Windows
PowerShell 5.1: its pipeline treats bytes as text and corrupts the archive. **Design choice:**
the script writes each archive to a temp file, then `scp`s it.

### 6. Quoting across shells is tricky
Sending commands over `ssh` from PowerShell goes through two shells. Inner double quotes
got stripped, and a `sed 's/\r$//'` lost its backslash and silently **deleted a trailing "r"
from lines** instead of carriage returns. **Lesson:** keep remote commands simple, put
complex logic in a script file on the server, and check the result.

### 7. Plan RAM before adding services
After adding the second stack, only ~1.3 GB of 5.2 GB was free. Sharing the ML container
made it fit. I checked the real hardware with `dmidecode` before planning an upgrade
(see [hardware.md](hardware.md)), then went from 6 GB to 16 GB.

### 8. Test alerts without breaking the real thing
To prove alerts work you have to make something fail. Instead of stopping a real photo
server, I started a throwaway `nginx` container, monitored it, and stopped *that*. Both the
Down and the Up alert reached my phone, then I removed the test container and its monitor.

### 9. Autostart files are picky
My first status-screen autostart entry put a small bash loop directly in the `Exec=` line.
`desktop-file-validate` rejected it, and it never ran. **Fix:** move the logic into a script
and make `Exec=` just call the script. I also learned to check for stray `.save` files
when an editor session gets interrupted: the real file wasn't where the system looked for it.

### 10. Only a reboot proves "starts on its own"
Containers, auto-login and the kiosk browser all looked fine while I set them up. The real
test was a full reboot with nobody touching the keyboard: every container came back, and
the screen showed the status page by itself. The kiosk script waits for Kuma's port to open
first, so the browser doesn't open to an error page during boot.

### 11. The Docker socket is the keys to the server
Monitoring and dashboard tools ask for `/var/run/docker.sock`. Anything with that socket can
start a privileged container and control the host, and mounting it `:ro` doesn't change
that. So only two trusted tools get it, both stay on the LAN, and both have strong passwords.
