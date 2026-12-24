# machonshilo-community

See README.md for the layout. Rules:
- Never print or commit anything under `~/.config/community/` or `~/.config/workhorse-tunnel/` (secrets).
- After editing `composer.*`, `deploy/image/*`, `deploy/quadlet/*` or `deploy/systemd/*`, run `deploy/setup.sh`; editing the repo alone changes nothing.
- The workhorse tunnel is shared with other Services: change only community.machonshilo.org's rules in its config.
- Keep `/admin` behind Access (`deploy/cloudflare-routes.sh`).
- Take a backup (`deploy/backup.sh`) before upgrading Flarum, MariaDB or touching the DB.
- Our work lives on the `machonshilo` branch; don't commit to `2.x` (it mirrors upstream).
- The theme is `packages/theme`; keep Flarum's name out of anything readers see (forum, emails, headers).
- Don't re-add `irmmr/flarum-ext-rtl`: it 500s every page on Flarum 2.1, which handles RTL itself.
