# NOVA ID • Phase 1.2

The dedicated Cloudflare Worker is nova-id, backed by the D1 binding DB for nova-id-auth. Its public health endpoint is https://nova-id.parshuram843121.workers.dev/health. The sender_configured flag only checks configuration. A successful send means Brevo accepted the message. Only the recipient can confirm inbox delivery.

## Free sender activation

1. Sign up for Brevo Free. Use a dedicated mailbox that you own and complete Brevo account verification. Do not start a paid plan. Confirm transactional sending is enabled.
2. In Brevo open Settings → Senders, Domains & Dedicated IPs → Senders → Add a sender. Enter NOVA ID as name and your mailbox as address. Confirm the verification code in Brevo. Free addresses can be rewritten to a brevosend.com address and placement is not guaranteed.
3. Open SMTP & API → API Keys → Generate a new API key. Use a dedicated NOVA ID key. Use an API key, not an SMTP password.
4. Cloudflare → Workers & Pages → nova-id → Settings → Variables and Secrets. Add BREVO_FROM (exact verified email) and BREVO_KEY as Secret values. Deploy changes. Keep PEPPER unchanged. This stable HMAC key is required to locate existing accounts. Do not expose, remove or replace it.
5. Check the health endpoint. Request a code from an authorized test inbox in the Android app and verify delivery in Brevo Transactional → Logs and the inbox. Enter it only in the app. Test a returning account and a new mailbox, a resend and a wrong code before approving a release. Check Gmail, Outlook and Yahoo separately.

The Brevo free limit is 300 sends/day across the account. The Worker reserves 270 attempts per UTC day, including provider failures. Use a dedicated account to avoid other mail consuming credits. Run quota.sql in D1 Studio for live counters and compare with the Brevo dashboard. The API provider adapter is deliver() and ready() in worker.mjs. No fallback sender is attempted. No passwords, codes or bearer credentials belong in logs.

## Operations

Keep the service private keys in Worker secrets. Deploy worker.mjs as an ES module with DB bound, secrets retained, observability disabled, compatibility date 2025-09-01, and hourly cron at minute 17. schema.sql initializes D1. Use additive migrations for existing databases. The Worker stores HMAC identifiers instead of inbox addresses. Session tokens are scoped to nova-brawl. Only that game route is enabled. New game integrations require distinct scoped routes and separate progress stores. Do not trust a client-supplied game ID for authorization.

Use Node 22+ in this directory and run npm ci then node check.mjs. Tests use a disposable local D1 with generated fixtures. No test delivery service or test codes are deployed.

The same verified inbox recovers identity. A new device has no local progress. On the original device, choose Link My Progress after verifying the correct account. A same-directory rename consumes the old save once. Start Fresh leaves the original file unclaimed. A deleted account loses its server sessions and its current device profile. Other offline devices may retain inaccessible local files. Do not uninstall or clear storage to test upgrades. Keep the signed v0.1.0 release for rollback. Android disallows normal in-place downgrades and the old app cannot read migrated per-account saves.

## Release gate

Keep 0.1.1 in draft pending successful real delivery, device QA and owner approval. Check an upgrade over 0.1.0, cold start and reboot, keystore, offline retries, app switching, account deletion and the keyboard on Android. Check the actual signing fingerprint and that classes2.dex contains NovaVault. Keep the Android package and original signing key. The existing latest release must remain 0.1.0 until approval.
