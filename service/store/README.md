# ONTRIVIA Store 1.2.0 staging integration

Standalone verification panel pending original Pages source. Do not replace the existing storefront with this harness. Serve it only on a separate origin. The /nova/ prefix is reserved for this staging Worker. No provider SDK or payment instrument is involved.

## Bindings and deployment

Run node build.mjs here. Upload stage.mjs with assets.mjs, api.mjs and shared.mjs as ES modules. Bind ID to nova-id and BRIDGE to ot120-bridge by private service bindings. DB is the dedicated staging D1 initialized once from migration.sql. Never run this migration on either existing database. Stage needs encrypted ADMIN_EMAIL and QA_EMAIL bindings. Keep the allowlist set. The first verified login using ADMIN_EMAIL pins the administrator UID in roles. Only the isolated QA slot UID should be preauthorized as buyer. Even an authorized UID needs an existing QA wallet. The switch defaults off.

The private ot120-bridge Worker uses bridge.mjs and shared.mjs with DB bound to NOVA ID D1. Keep workers.dev, preview URLs and routes off for this Worker. Both Workers require the same random encrypted KEY. Rotate together with checkout off. The bridge checks timestamp, HMAC, server catalog and QA membership. Ledger entries use one deterministic key per order and operation. Retrying a committed event cannot reapply its delta. Different databases cannot share a transaction. An interrupted acknowledgement leaves delivery due. Use Retry before refunding. An insufficient balance blocks reversal. Never erase ledger rows to resolve this case.

## Operations

Sign in with normal NOVA ID in separate browser profiles for the administrator and QA buyer. Use Enable authorized tests only during a controlled test. Create orders as QA, refresh the administrator console and select a simulation. Refresh QA history and reconnect the game shop to read the server wallet. Receipts are informational. For reset, stop new orders, cancel pending orders before disabling or during a supervised window, complete interrupted deliveries, and refund each delivered order. Keep the audit trail. Emergency stop blocks new credits but permits reversals. If a delivery was already in flight check the QA ledger before retiring the staging Worker.

To retire staging disable the stage subdomain, remove its service bindings and retain the order and ledger history. Production Pages and NOVA ID need no rollback. For disaster recovery use the matching encrypted snapshot and separately held key. Restore into an empty isolated database, verify integrity and reconcile newer transactions before any cutover.

## Tests

From service run node store/test.mjs with the existing Miniflare dependency. Uses disposable D1 and actual NOVA ID verification with seeded, cryptographically generated challenges. No email, provider or live user data. One minute cooldown respects the auth rate limiter. Local tests passed for six packs, interrupted delivery, signed duplicate delivery, concurrent retries, separate simultaneous purchases, reversal, pending, cancellation, failure, timeout, CSRF origin rejection, invalid signature, expired challenge, role checks, logout, switching profiles and wallet API readback. Fixture Gems 7305 to 10895 to 7305. Concurrent 30 and 80 to 7415 and back. Coins unchanged at game readback.

Cloud checks covered anonymous denial, UI load and disabled switch only. Live OTP and authenticated cloud settlement, Android sync and original Pages integration still require verification. No server-verified player name exists in the NOVA ID schema.
