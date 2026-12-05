#!/usr/bin/env bash
# immich-db-backup.sh
#
# Copies Immich's nightly database dumps off the photo drive onto a separate
# physical drive, so one dead disk can't take out both the photos and the
# backup of their database.
#
# Immich itself creates the dumps at 02:00 (Admin > Settings > Backup).
# This script runs at 03:00 from cron and:
#   1. checks the newest dump is recent (catches "Immich silently stopped dumping")
#   2. tests each dump's gzip integrity before trusting it
#   3. copies new dumps to the backup drive
#   4. deletes copies older than KEEP_DAYS
#
# Install:  crontab -e   ->   0 3 * * * $HOME/bin/immich-db-backup.sh
# Override any setting with an environment variable, e.g. SRC=/other/path.

set -euo pipefail

SRC="${SRC:-/mnt/photos-a/immich/library/backups}"   # Immich's dump folder (photo drive)
DEST="${DEST:-/mnt/backup/immich-db}"                # a DIFFERENT physical drive
LOG="${LOG:-/mnt/backup/immich-db.log}"
KEEP_DAYS="${KEEP_DAYS:-30}"
MAX_AGE_HOURS="${MAX_AGE_HOURS:-26}"   # dumps happen every 24h; allow a little slack

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }

mkdir -p "$DEST"

# 1. Is there a recent dump at all?
newest=$(ls -1t "$SRC"/immich-db-backup-*.sql.gz 2>/dev/null | head -n 1 || true)
if [[ -z "$newest" ]]; then
    log "ERROR: no dumps found in $SRC"
    exit 1
fi
age_hours=$(( ( $(date +%s) - $(stat -c %Y "$newest") ) / 3600 ))
if (( age_hours > MAX_AGE_HOURS )); then
    log "WARNING: newest dump is ${age_hours}h old: $(basename "$newest")"
fi

# 2 + 3. Verify and copy each dump not already on the backup drive
copied=0
for f in "$SRC"/immich-db-backup-*.sql.gz; do
    name=$(basename "$f")
    [[ -f "$DEST/$name" ]] && continue
    if ! gzip -t "$f" 2>/dev/null; then
        log "ERROR: $name failed gzip integrity check, not copying"
        continue
    fi
    rsync -a "$f" "$DEST/"
    log "copied $name ($(du -h "$f" | cut -f1))"
    copied=$((copied + 1))
done

# 4. Prune old copies
pruned=$(find "$DEST" -name 'immich-db-backup-*.sql.gz' -mtime +"$KEEP_DAYS" -print -delete | wc -l)

total=$(ls -1 "$DEST"/immich-db-backup-*.sql.gz 2>/dev/null | wc -l)
log "done: copied=$copied pruned=$pruned kept=$total newest_age=${age_hours}h"
