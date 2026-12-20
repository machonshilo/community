#!/usr/bin/env bash
# Installs Flarum on workhorse as rootless Podman quadlets (systemd --user units), like machonshilo-listmonk.
# Idempotent: re-run after changing composer.json/lock, deploy/image/*, deploy/quadlet/* or deploy/systemd/*.
# First run only: set ADMIN_EMAIL to choose the admin account's address (default admin@machonshilo.org).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
cfg=$HOME/.config/community
data=$HOME/.local/share/community
qdir=$HOME/.config/containers/systemd
udir=$HOME/.config/systemd/user
URL=https://community.machonshilo.org

# Secrets: generated once, never overwritten.
mkdir -p "$cfg/flarum" && chmod 700 "$cfg" "$cfg/flarum"
if [[ ! -f $cfg/db.env ]]; then
  umask 077
  pw=$(openssl rand -hex 24)
  admin=$(openssl rand -base64 18 | tr -d '/+=')
  printf 'MARIADB_DATABASE=flarum\nMARIADB_USER=flarum\nMARIADB_PASSWORD=%s\nMARIADB_RANDOM_ROOT_PASSWORD=1\n' "$pw" > "$cfg/db.env"
  # Read by the container's first start (deploy/image/entrypoint.sh), which deletes it after installing.
  cat > "$cfg/flarum/install.yml" <<YML
debug: false
baseUrl: $URL
databaseConfiguration:
  driver: mariadb
  host: community-db
  port: 3306
  database: flarum
  username: flarum
  password: $pw
  prefix: ''
adminUser:
  username: admin
  password: $admin
  password_confirmation: $admin
  email: ${ADMIN_EMAIL:-admin@machonshilo.org}
settings:
  forum_title: Machon Shilo Community
YML
  printf 'url: %s/admin\nuser: admin\npassword: %s\n' "$URL" "$admin" > "$cfg/admin-login.txt"
  umask 022
  echo "created $cfg (admin login in $cfg/admin-login.txt)"
fi

mkdir -p "$data/storage" "$data/assets" "$qdir" "$udir"
podman build -t localhost/community:latest -f "$here/image/Containerfile" "$repo"
install -m 644 "$here"/quadlet/* "$qdir"/
install -m 644 "$here"/systemd/* "$udir"/
systemctl --user daemon-reload
systemctl --user restart community-db.service
systemctl --user restart community.service
systemctl --user enable --now community-backup.timer community-schedule.timer
for i in $(seq 60); do curl -fsS -o /dev/null http://127.0.0.1:9100/api && break; sleep 2; done
curl -fsS -o /dev/null http://127.0.0.1:9100/api && echo "Flarum is up on http://127.0.0.1:9100"
