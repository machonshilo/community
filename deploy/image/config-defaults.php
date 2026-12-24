<?php
// Run by entrypoint.sh on every start: keeps our settings in config.php (which the installer writes and the
// container mounts from ~/.config/community/flarum). Only adds or replaces these keys.
$file = '/app/conf/config.php';
$config = require $file;
$config['headers']['poweredByHeader'] = false;   // no "X-Powered-By: Flarum"
$config['cookie']['name'] = 'community';         // community_session, not flarum_session
file_put_contents($file, "<?php return ".var_export($config, true).";\n");
