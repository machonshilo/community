<?php

use Flarum\Admin\Middleware\RequireAdministrateAbility;
use Flarum\Extend;
use Flarum\Frontend\Document;
use Illuminate\Mail\Events\MessageSending;
use MachonShilo\Theme\SendGuestsToLogIn;
use MachonShilo\Theme\SesConfigurationSet;

$fonts = [
    'frank-ruhl-libre-latin-wght-normal.woff2',
    'ibm-plex-sans-latin-wght-normal.woff2',
];

return [
    (new Extend\Frontend('forum'))
        ->js(__DIR__.'/js/forum.js')
        ->css(__DIR__.'/less/forum.less')
        ->content(function (Document $document) use ($fonts) {
            foreach ($fonts as $font) {
                $document->head[] = '<link rel="preload" href="/assets/extensions/machonshilo-theme/fonts/'.$font.'" as="font" type="font/woff2" crossorigin>';
            }
            $document->meta['theme-color'] = '#C5D1EA';
        }),

    (new Extend\Frontend('admin'))
        ->css(__DIR__.'/less/admin.less'),

    new Extend\Locales(__DIR__.'/locale'),

    // A guest who opens /admin gets the forum's log-in form instead of "You do not have permission".
    (new Extend\Middleware('admin'))
        ->insertBefore(RequireAdministrateAbility::class, SendGuestsToLogIn::class),

    // Untracked SES configuration set for forum mail (see src/SesConfigurationSet.php).
    (new Extend\Event())
        ->listen(MessageSending::class, SesConfigurationSet::class),
];
