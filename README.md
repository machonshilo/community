# machonshilo-community

Machon Shilo's community: forums, comments on site posts, and events. [Flarum](https://flarum.org) 2 + MariaDB 11.8 on
workhorse (WSL distro `dev`), as rootless Podman containers run by systemd --user (quadlets), like `machonshilo-listmonk`.
Set up 2026-12-20. This repo is a fork of [flarum/flarum](https://github.com/flarum/flarum) (the app skeleton): our work
is on the `machonshilo` branch (default); `2.x` tracks upstream.

| What | Where |
|---|---|
| Forum | `https://community.machonshilo.org`. Locally `http://127.0.0.1:9100` |
| Admin | `/admin`: behind Cloudflare Access (team `machonshilo-org`, "Staff" policy) **and** Flarum's own login. A guest is sent to the forum's log-in form and back |
| Mail | SES (Mail Manager SMTP relay, same credentials as listmonk), from `community@machonshilo.org`. Set in the DB (Admin → Email). Links stay clean only because SES engagement tracking is **off account-wide** (SES → Virtual Deliverability Manager → Settings); turning it back on rewrites every link through awstrack.me, which ad blockers block. The forum also names an untracked configuration set (`machonshilo-theme.ses_configuration_set` = `community-transactional`, sent as `X-SES-CONFIGURATION-SET`), but Mail Manager ignores that header; it would only take effect if the forum sent to SES's own SMTP endpoint |
| Extensions | `composer.json` / `composer.lock`, baked into the image. Bundled Flarum ones + `flarum/embed`, language packs (he/fr/es/ru), `ernestdefoe/calendar`, and our theme (`packages/theme`). Hebrew is right-to-left natively since Flarum 2.1 (no RTL extension: `irmmr/flarum-ext-rtl` breaks on 2.1) |
| Theme | `packages/theme` (`machonshilo/flarum-theme`, a local Composer path package): Horizon colours from the newsletter, Frank Ruhl Libre + IBM Plex Sans (self-hosted, OFL), the shekel mark from `machonshilo-www/brand/logo/icon-small.svg`, header and welcome text in five languages, calendar translations (he/fr/es/ru machine-translated), and `/admin` → log-in for guests |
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

## Theme

Edit `packages/theme/` (no build step: `js/forum.js` is plain JS, `less/*.less` are compiled by Flarum), then
`deploy/setup.sh`. Colours and fonts live in `less/horizon.less`; text in `locale/{en,he,fr,es,ru}.yml`.
If the logo changes in `machonshilo-www/brand/logo/`, update `assets/brand/mark.svg` and the `MARK` string in `js/forum.js`.

## Still to do

- **Admin email**: the admin account was created as `admin@machonshilo.org`; change it in the profile settings.
- **Comments on site posts**: `flarum/embed` is enabled. Each post gets a discussion (created by the site build through
  the REST API with an API key), shown under the post via the embed script. Same-site with machonshilo.org, so logged-in
  users stay logged in inside the iframe.
- **Events**: `ernestdefoe/calendar` is enabled (Hebrew dates shown beside Gregorian; pulse/memories/birthday widgets off);
  choose who may create events in Admin → Permissions.
- `flarum/realtime` (live updates) is installed but off: it needs its own websocket process.
