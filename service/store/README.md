# ONTRIVIA Store 1.2.0 staging integration

The staging Worker serves the original React Store and admin UI with NOVA ID integration. Production Pages stays unchanged. Serve it only on a separate origin. The /nova/ prefix is reserved for this staging Worker. No provider SDK or payment instrument is involved.

## Bindings and deployment

Run bash restore-site.sh "/path/to/original-source.zip" here using the v1.1.0 source. This applies storefront.patch, installs Nova.tsx, builds the original site and packages it for staging. Keep the original source and credentials private. Upload stage.mjs with assets.mjs, original.mjs, api.mjs and shared.mjs as ES modules. Use the stage entry point only. The original Pages target is production and must never be used for this build. UI is a separate, isolated D1 initialized from the three original migrations. It holds the catalog and Store admin data. It has no production users or customer records. Bind ID to nova-id and BRIDGE to ot120-bridge by private service bindings. DB is the dedicated staging D1 initialized once from migration.sql. Never run this migration on either existing database. Stage needs encrypted ADMIN_EMAIL and QA_EMAIL bindings. Keep the allowlist set. The first verified login using ADMIN_EMAIL pins the administrator UID in roles. Only the isolated QA slot UID should be preauthorized as buyer. Even an authorized UID needs an existing QA wallet. The switch defaults off.

The private ot120-bridge Worker uses bridge.mjs and shared.mjs with DB bound to NOVA ID D1. Keep workers.dev, preview URLs and routes off for this Worker. Both Workers require the same random encrypted KEY. Rotate together with checkout off. The bridge checks timestamp, HMAC, server catalog and QA membership. Ledger entries use one deterministic key per order and operation. Retrying a committed event cannot reapply its delta. Different databases cannot share a transaction. An interrupted acknowledgement leaves delivery due. Use Retry before refunding. An insufficient balance blocks reversal. Never erase ledger rows to resolve this case.

## Operations

Sign in with normal NOVA ID in separate browser profiles for the administrator and QA buyer. Use Enable authorized tests only during a controlled test. Create orders as QA, refresh the administrator console and select a simulation. Refresh QA history and reconnect the game shop to read the server wallet. Receipts are informational. For reset, stop new orders, cancel pending orders before disabling or during a supervised window, complete interrupted deliveries, and refund each delivered order. Keep the audit trail. Emergency stop blocks new credits but permits reversals. If a delivery was already in flight check the QA ledger before retiring the staging Worker.

To retire staging disable the stage subdomain, remove its service bindings and retain the order and ledger history. Production Pages and NOVA ID need no rollback. For disaster recovery use the matching encrypted snapshot and separately held key. Restore into an empty isolated database, verify integrity and reconcile newer transactions before any cutover.

## Tests

From service run node store/test.mjs with the existing Miniflare dependency. Uses disposable D1 and actual NOVA ID verification with seeded, cryptographically generated challenges. No email, provider or live user data. One minute cooldown respects the auth rate limiter. Local tests passed for six packs, interrupted delivery, signed duplicate delivery, concurrent retries, separate simultaneous purchases, reversal, pending, cancellation, failure, timeout, CSRF origin rejection, invalid signature, expired challenge, role checks, logout, switching profiles and wallet API readback. Fixture Gems 7305 to 10895 to 7305. Concurrent 30 and 80 to 7415 and back. Coins unchanged at game readback.

Cloud browser checks covered anonymous denial and the original home, catalog, checkout and admin interfaces at 390 px. The owner confirmed both OTP logins. Physical sync and cloud settlement require a separate order test. Name display requires a verified NOVA BRAWL link with both the matching player ID and NOVA ID. The current Android nickname is local, so a verified ID is shown when no verified name exists.

## Controlled device test

Use https://ot120-stage.parshuram843121.workers.dev/admin in the administrator profile and /test/30 in a separate buyer profile. Never send codes to support. Enable only for the controlled test. Capture the starting balance. Place one 30 Gem order. Refresh the console, simulate success, and check Shop → SYNC on the QA wallet Android build. Replay duplicate for the same order, sync again and check the balance is unchanged. Refund once and sync to confirm the starting balance. Disable checkout and retain the audit trail. Avoid unrelated QA spends until completion.
