#!/usr/bin/env bash
# Nightly dump of the Flarum DB plus a tarball of uploaded assets. Keeps the newest 30 of each.
# Restore DB: gunzip -c <dump>.sql.gz | podman exec -i community-db sh -c 'mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"'
set -euo pipefail
dir=${COMMUNITY_BACKUP_DIR:-/mnt/d/Backups/community}
mkdir -p "$dir"
stamp=$(date +%F-%H%M)
out="$dir/community-$stamp.sql.gz"
podman exec community-db sh -c 'mariadb-dump --single-transaction -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' | gzip > "$out.part"
mv "$out.part" "$out"
tar -czf "$dir/community-assets-$stamp.tar.gz" -C "$HOME/.local/share/community" assets
ls -1t "$dir"/community-2*.sql.gz | tail -n +31 | xargs -r rm --
ls -1t "$dir"/community-assets-*.tar.gz | tail -n +31 | xargs -r rm --
echo "wrote $out ($(du -h "$out" | cut -f1))"
