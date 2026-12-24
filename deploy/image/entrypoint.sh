#!/bin/sh
# First start: install Flarum from /app/conf/install.yml (written by deploy/setup.sh), then delete that file.
# Every start: run migrations (after an image bump), republish extension assets, clear caches, serve.
set -eu
cd /app
mkdir -p storage/cache storage/formatter storage/less storage/locale storage/logs storage/sessions storage/tmp storage/views public/assets
if [ ! -f conf/config.php ]; then
  [ -f conf/install.yml ] || { echo "no conf/config.php and no conf/install.yml: run deploy/setup.sh" >&2; exit 1; }
  php flarum install --file=conf/install.yml
  rm -f conf/install.yml
fi
php /usr/local/lib/community-config-defaults.php
php flarum migrate
php flarum assets:publish
php flarum cache:clear
exec frankenphp run --config /etc/frankenphp/Caddyfile
