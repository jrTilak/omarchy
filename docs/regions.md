# Regional defaults

This fork uses the global package mirrors on every installation. The China regional profile is removed. Language and input methods remain independent of repository selection.

`omarchy-apply-pacman` renders the selected channel directly from its platform templates, ignoring legacy region markers. Explicit refreshes back up the existing pacman files. Ordinary updates do not rewrite mirrors; an existing install uses global mirrors after its next explicit refresh or channel switch.

Owner provisioning removes a legacy region marker and refreshes the configured channel. No regional package sources or home-directory mirror settings are added.
