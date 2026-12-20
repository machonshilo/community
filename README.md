# machonshilo-community

Machon Shilo's community: forums, comments on site posts, and events. [Flarum](https://flarum.org) 2 + MariaDB 11.8 on
workhorse (WSL distro `dev`), as rootless Podman containers run by systemd --user (quadlets), like `machonshilo-listmonk`.
Set up 2026-12-20. This repo is a fork of [flarum/flarum](https://github.com/flarum/flarum) (the app skeleton): our work
is on the `machonshilo` branch (default); `2.x` tracks upstream.

| What | Where |
|---|---|
| Forum | `https://community.machonshilo.org`. Locally `http://127.0.0.1:9100` |
| Admin | `/admin`: behind Cloudflare Access (team `machonshilo-org`, "Staff" policy) **and** Flarum's own login |
| Extensions | `composer.json` / `composer.lock`, baked into the image. Bundled Flarum ones + `flarum/embed`, language packs (he/fr/es/ru), `irmmr/flarum-ext-rtl`, `ernestdefoe/calendar` |
| Units | `community.service`, `community-db.service` (from `deploy/quadlet/`), `community-backup.timer` (03:45), `community-schedule.timer` (every minute) |
| Secrets | `~/.config/community/` (chmod 700): `db.env`, `flarum/config.php`, `admin-login.txt`. Never in the repo |
| Data | MariaDB volume `community-dbdata`; `~/.local/share/community/{storage,assets}` (assets = compiled JS/CSS + uploads) |
| Backups | `deploy/backup.sh` → `/mnt/d/Backups/community/` (SQL dump + assets tarball, newest 30 of each) |
| Limits | 512 MB RAM per container, 1 CPU for Flarum. Idle use is ~60 MB (Flarum) + ~110 MB (MariaDB) |

## Everyday

```sh
systemctl --user status community community-db
journalctl --user -u community -f
podman exec community php flarum info              # versions, extensions, warnings
podman exec community php flarum extension:enable <id>
deploy/backup.sh
```

## Changing things

- **Add or update an extension**: `podman run --rm -v "$PWD":/app -w /app docker.io/library/composer:2 composer require --no-install --ignore-platform-req='ext-*' <package>`,
  commit `composer.json`/`composer.lock`, run `deploy/setup.sh` (rebuilds the image, restarts; migrations run on start), then
  `podman exec community php flarum extension:enable <id>`.
- **Upgrade Flarum**: take a backup, `composer update` the same way, `deploy/setup.sh`. Read the release notes first.
- **Pull upstream skeleton changes**: `git fetch upstream && git merge upstream/2.x`.
- `deploy/setup.sh` is idempotent: it generates secrets once (first run writes `install.yml`, which the container
  consumes and deletes), builds `localhost/community:latest`, installs the units and restarts.
- `deploy/cloudflare-routes.sh`: adds the hostname to the shared "workhorse" tunnel, its DNS record, and the Access app
  on `/admin`. Token and ids in `~/.config/workhorse-tunnel/`; the connector unit lives in `machonshilo-listmonk`.

## Still to do

- **Mail** (Admin → Email): Flarum needs SMTP for sign-up confirmation and notifications. Use SES from
  `@machonshilo.org`, like listmonk.
- **Admin email**: the admin account was created as `admin@machonshilo.org`; change it in the profile settings.
- **Comments on site posts**: `flarum/embed` is enabled. Each post gets a discussion (created by the site build through
  the REST API with an API key), shown under the post via the embed script. Same-site with machonshilo.org, so logged-in
  users stay logged in inside the iframe.
- **Events**: `ernestdefoe/calendar` is enabled; configure categories and permissions in its admin page.
- **Hebrew/RTL**: check `irmmr/flarum-ext-rtl` with the Hebrew pack before launch.
- `flarum/realtime` (live updates) is installed but off: it needs its own websocket process.
