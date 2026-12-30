FROM rclone/rclone:1 AS rclone

FROM postgres:16-alpine

COPY --from=rclone /usr/local/bin/rclone /usr/local/bin/rclone
COPY docker/backup/backup.sh /usr/local/bin/backup.sh

ENTRYPOINT ["sh", "/usr/local/bin/backup.sh"]
CMD ["schedule"]
