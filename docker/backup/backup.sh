#!/bin/sh
# Daily backup of the database and attachments. See docs/coolify-backup.md.
#
#   backup.sh schedule  back up now, then every day at BACKUP_HOUR_UTC
#   backup.sh once      back up once and exit
set -eu

BACKUP_DIR=/backups
STORAGE_DIR=/storage
SUCCESS_MARKER="$BACKUP_DIR/.last_success"
SECONDS_PER_DAY=86400

log() {
  echo "[backup] $(date -u '+%Y-%m-%d %H:%M:%S') $*"
}

offsite_enabled() {
  [ -n "${BACKUP_S3_BUCKET:-}" ]
}

configure_offsite() {
  : "${BACKUP_S3_ENDPOINT:?required when BACKUP_S3_BUCKET is set}"
  : "${BACKUP_S3_ACCESS_KEY_ID:?required when BACKUP_S3_BUCKET is set}"
  : "${BACKUP_S3_SECRET_ACCESS_KEY:?required when BACKUP_S3_BUCKET is set}"

  export RCLONE_CONFIG_OFFSITE_TYPE=s3
  export RCLONE_CONFIG_OFFSITE_PROVIDER=Other
  export RCLONE_CONFIG_OFFSITE_ENDPOINT="$BACKUP_S3_ENDPOINT"
  export RCLONE_CONFIG_OFFSITE_REGION="${BACKUP_S3_REGION:-auto}"
  export RCLONE_CONFIG_OFFSITE_ACCESS_KEY_ID="$BACKUP_S3_ACCESS_KEY_ID"
  export RCLONE_CONFIG_OFFSITE_SECRET_ACCESS_KEY="$BACKUP_S3_SECRET_ACCESS_KEY"
  # Everything comes from the environment, there is no config file.
  export RCLONE_CONFIG=/dev/null
  # Keys limited to one bucket cannot check or create buckets.
  export RCLONE_S3_NO_CHECK_BUCKET=true
}

# Runs in a subshell so that `set -e` stops at the first failed step and the scheduler survives it.
run_backup() (
  set -e
  stamp=$(date -u '+%Y%m%dT%H%M%SZ')
  database_file="db-$stamp.dump"
  storage_file="storage-$stamp.tar.gz"

  # Leftovers of an interrupted run.
  rm -f "$BACKUP_DIR"/*.partial

  pg_dump --format=custom --file="$BACKUP_DIR/$database_file.partial"
  mv "$BACKUP_DIR/$database_file.partial" "$BACKUP_DIR/$database_file"

  # Exit status 1 means a file changed while being read, which is expected on a live system.
  status=0
  tar -czf "$BACKUP_DIR/$storage_file.partial" -C "$STORAGE_DIR" . || status=$?
  [ "$status" -le 1 ]
  mv "$BACKUP_DIR/$storage_file.partial" "$BACKUP_DIR/$storage_file"
  log "created $database_file and $storage_file"

  find "$BACKUP_DIR" -type f \( -name 'db-*' -o -name 'storage-*' \) -mtime "+$((LOCAL_DAYS - 1))" -delete

  if offsite_enabled; then
    destination="offsite:$BACKUP_S3_BUCKET/chatwoot"
    rclone copyto "$BACKUP_DIR/$database_file" "$destination/$database_file"
    rclone copyto "$BACKUP_DIR/$storage_file" "$destination/$storage_file"
    rclone delete --min-age "${REMOTE_DAYS}d" "$destination"
    log "uploaded to $BACKUP_S3_BUCKET"
  else
    log "WARNING: BACKUP_S3_BUCKET is not set, the backup exists only on this server"
  fi

  touch "$SUCCESS_MARKER"
)

seconds_until_next_run() {
  now=$(date +%s)
  next=$((now - now % SECONDS_PER_DAY + BACKUP_HOUR_UTC * 3600))
  if [ "$next" -le "$now" ]; then
    next=$((next + SECONDS_PER_DAY))
  fi
  echo $((next - now))
}

LOCAL_DAYS="${BACKUP_LOCAL_DAYS:-3}"
REMOTE_DAYS="${BACKUP_REMOTE_DAYS:-30}"
BACKUP_HOUR_UTC="${BACKUP_HOUR_UTC:-6}"

if offsite_enabled; then
  configure_offsite
fi

case "${1:-schedule}" in
  once)
    run_backup
    ;;
  schedule)
    while true; do
      # Not `run_backup || ...`: that would disable `set -e` inside the function.
      set +e
      run_backup
      status=$?
      set -e
      [ "$status" -eq 0 ] || log "ERROR: backup failed with status $status"
      sleep "$(seconds_until_next_run)"
    done
    ;;
  *)
    echo "usage: backup.sh [schedule|once]" >&2
    exit 64
    ;;
esac
