<?php

namespace MachonShilo\Theme;

use Flarum\Settings\SettingsRepositoryInterface;
use Illuminate\Mail\Events\MessageSending;

/**
 * Sends forum mail through its own SES configuration set (no click/open tracking), so confirmation and
 * password-reset links are not rewritten through awstrack.me, which ad blockers block.
 * Off until the setting `machonshilo-theme.ses_configuration_set` names a set that exists in SES:
 * SES rejects mail that names a missing set.
 */
class SesConfigurationSet
{
    public function __construct(protected SettingsRepositoryInterface $settings)
    {
    }

    public function handle(MessageSending $event): void
    {
        $set = trim((string) $this->settings->get('machonshilo-theme.ses_configuration_set'));
        if ($set === '') {
            return;
        }
        $headers = $event->message->getHeaders();
        $headers->remove('X-SES-CONFIGURATION-SET');
        $headers->addTextHeader('X-SES-CONFIGURATION-SET', $set);
    }
}
