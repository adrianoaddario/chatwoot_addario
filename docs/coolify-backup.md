# Backup on Coolify

The `backup` service of `docker-compose.coolify.yaml` saves the database (`db-*.dump`) and the
attachments (`storage-*.tar.gz`) when it starts and then every day at `BACKUP_HOUR_UTC` (default 6,
03:00 in Brasília). It is marked unhealthy when no backup finished in the last 26 hours.

## Offsite copy

Without it, the backups live on the same server as the data and are lost with it. Create a private
bucket on any S3-compatible provider (Cloudflare R2, Backblaze B2, ...) with a key limited to that
bucket, then set these variables in Coolify and redeploy:

| Variable | Value |
|---|---|
| `BACKUP_S3_ENDPOINT` | S3 endpoint URL of the provider |
| `BACKUP_S3_BUCKET` | bucket name |
| `BACKUP_S3_ACCESS_KEY_ID` | key id |
| `BACKUP_S3_SECRET_ACCESS_KEY` | secret key |
| `BACKUP_S3_REGION` | only if the provider requires one (default `auto`) |

Local copies are kept for 3 days (`BACKUP_LOCAL_DAYS`) and offsite copies for 30
(`BACKUP_REMOTE_DAYS`).

## Keep the keys too

A dump is not enough on its own. Keep a copy, outside the server, of every `SERVICE_*` variable of
the application, in particular `SECRET_KEY_BASE` (`SERVICE_BASE64_64_SECRET`) and the three
`ACTIVE_RECORD_ENCRYPTION_*` values. Without them some restored data cannot be decrypted.

## Restore

Restoring replaces the current data. Stop `rails` and `sidekiq` first, then run in the terminal of
the `backup` container, using the file names from `ls /backups`:

```sh
pg_restore --clean --if-exists --no-owner --exit-on-error --dbname="$PGDATABASE" /backups/db-<stamp>.dump
```

Attachments are mounted read-only in that container. Restore them from the server, into the
`storage_data` volume of the application:

```sh
docker run --rm -v <storage volume>:/storage -v <backup volume>:/backups alpine \
  tar -xzf /backups/storage-<stamp>.tar.gz -C /storage
```
