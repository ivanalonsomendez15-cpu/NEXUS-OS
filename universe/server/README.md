# NEXUS Universe server

This is deployable source, NOT a deployed service. A host with HTTPS and persistent storage is required. Do not expose the Flask development server to the Internet.

Build the Dockerfile with the server directory as build context. Mount a persistent writable volume at /data owned by the nexus container user. Set NEXUS_SECRET to a long randomly generated secret, NEXUS_ADMIN_ALIAS and NEXUS_ADMIN_PASSWORD (at least 14 characters), and NEXUS_INVITE_CODE to a private invitation code. Keep all secrets in the hosting provider's secret settings, never in the repo or CMD. NEXUS_HTTPS defaults to 1; only set to 0 for isolated local HTTP testing. Optional AI: set OPENAI_API_KEY and NEXUS_AI_MODEL to a model available to the operator. API charges and hosting/storage charges can apply; do not assume unlimited free operation.

Start the server, verify /health, sign in as administrator, create invited test accounts and verify approval/rejection. Change the invitation code periodically. Public reads, invited accounts, private pending posts, human approval, account-scoped likes/favorites, optional recommendations and 9:16 MP4 uploads are implemented. The video pipeline checks format and transcodes; it is not content moderation. Review all video and audio. No private messaging or public contact details. Before opening to the public, arrange age-appropriate access, a privacy policy, terms, moderation staffing, deletion requests, backups, rate limits at the reverse proxy and resource monitoring. This is a pilot, not a production safety certification.

NEXUS CLI integration uses globalsetup to configure the HTTPS URL. Local books stay local unless the user intentionally uploads them through the authenticated site.
