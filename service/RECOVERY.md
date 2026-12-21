# NOVA BRAWL wallet rollout

The nova-id Worker serves wallet, purchase and payment beneath /v1/nova-brawl/. Only the NOVA BRAWL session UID identifies the wallet. Keep DB, PEPPER, BREVO_KEY and BREVO_FROM bound to the original Worker. Never export secrets with source. Worker entry points are worker.mjs and economy.mjs. The sandbox adapter is excluded. Roll out the additive economy.sql migration before the code. Each statement is safe to run again.

## Before and after migration

The operator recorded a D1 Time Travel bookmark and original Worker version outside the repository before creating tables. Check Cloudflare retention immediately if recovery becomes necessary. This is an expiring recovery point. Preserve a secure independent D1 export for any migration beyond retention. Do not post database exports, user identifiers, purchase records or bookmark files in GitHub or tickets. Roll back Worker code first using the previous version and leave new tables intact. A full database rollback could invalidate new account or token activity. Reconstruct individual rows in isolation, compare ledger revisions and require a reviewed recovery plan before any production restore.

First wallet access initializes zero Coins, zero Gems and PIP at level 1. No automatic credit comes from the device. The first upgrade copies the existing profile beside its original path with suffix .v020 before sync. Keep the installation intact. Review holds appear in Shop → History. Legacy level access is retained locally for offline matches. Purchases and upgrades always use the server record. Local cosmetics, controls and other local settings remain device-specific. NOVA ID deletion removes wallet rows by cascade.

## Reconcile a previous local profile

1. Confirm account ownership through normal NOVA ID authentication. Never ask the player for OTPs, tokens or signing material. Record a restricted case ID and identify the correct UID with the owner. Retain the protected device snapshot until resolution.
2. Check independently verifiable records. Legacy data can be edited. Do not accept a balance, screenshot or level claim by itself. If evidence is missing, leave the cloud wallet unchanged and escalate for explicit owner adjudication. No prior server ledger exists for v0.2.0.
3. Read the latest wallet revision and immutable transaction history in a restricted operator session. Deduplicate old season and quest claims, subtract all post-upgrade grants and purchases, and calculate only verified missing entitlements. Verify Coins and Gems remain nonnegative, levels stay within 1–11 and cosmetics are unique. Require a second reviewer before any credit.
4. For an approved case, use a private administrative D1 batch with a fresh transaction UUID, a single stable reconciliation key per UID and a revision predicate. Update wallet state, marker and revision and insert the same delta into brawl_log guarded by the new marker. Reject an existing reconciliation key, any missing row, or a changed revision. Never expose this operation to a client. Re-read the ledger, confirm the user can sync from a clean session, and close the case. Correct mistakes with a separately approved compensating ledger entry.
5. Reconciliation is manual. No blanket credit or balance migration was performed. Legacy snapshot notices remain device-local.

## Payments

**Historical 0.3.0 notes.** For 0.3.1 use [the new eligibility and setup guide](../docs/phase31/README.md). The new Worker imports sandbox.mjs and requires the QA schema plus payments.sql. Payments remain disabled.

The production endpoint denies all payment attempts. No checkout UI, credentials or provider webhook is enabled. The six pack sizes are catalog entries. INR values in sandbox.mjs are internal test proposals only. Prices must be approved and obtained from the selected provider before checkout.

For the GitHub build, request written merchant eligibility for cosmetic virtual goods and non-redeemable currency, disclose box contents and age policy, and complete business, KYC, bank, support and refund requirements. Verify permitted distribution channels and UPI Intent availability. Razorpay's terms restrict gaming categories. Do not assume acceptance. Check [terms](https://razorpay.com/terms/), [pricing](https://razorpay.com/pricing/), [UPI](https://razorpay.com/docs/payments/payment-methods/upi/) and [Android integration](https://razorpay.com/docs/payments/payment-gateway/android-integration/standard/integration-steps/). Advertised standard pricing is 2% plus applicable GST, subject to merchant terms and payment method.

After separate authorization, provision test-only credentials in a separate restricted staging Worker and D1. Use a real authenticated merchant order bound to UID and approved price. Complete native test checkout, signature checks, provider lookup, signed webhook validation, transaction recovery polling and refund/dispute reconciliation before any live rollout. The staged adapter handles provider order creation, lookup and credit/reversal logic. It is intentionally disconnected. Partial refunds need manual review before enabling payments. Local fixtures exercise settlement logic only. No Razorpay payment or test checkout was executed.

For a future Google Play variant, set up Play Console consumables, license testers and a test track, implement Play Billing and localized ProductDetails, verify purchase tokens through Google Play Developer API, consume only after an idempotent grant and handle voids and notifications. The GitHub APK does not include Play Billing. Confirm pricing, fees and platform policy with the account holder before release. Never enable a second checkout channel in a Play build without explicit eligibility.

## Economy correction • 0.3.0

Daily Drop credits 25 Coins once per UTC day. No shop reward can increase Gems. Do not retrospectively change existing credits. The service rejects payment requests while checkout is disabled.

The single dedicated testing identity uses standard OTP and normal session checks. The Worker chooses the separate QA wallet and ledger using only the authenticated UID in the immutable single-slot registry. Neither the email nor UID is embedded in source. Production wallet creation is blocked for this UID. Keep the slot even if the account is deleted. Restoring a missing QA wallet requires operator intervention, never auto-credit on login.

Apply qa.sql after economy.sql on a fresh database. The archived qa_provision.sql and qa_cleanup.sql are private operator migration templates, not normal deployment steps. Provisioning has already run on the live database. The temporary reservation and both provisioning triggers were removed after one atomic insertion of the reserved account, test wallet and ledger row. Never rerun provisioning during a restore. Recover the QA tables from the backup alongside accounts. No public API issues test balances. Never share a test OTP. Use a new account profile and look for TEST WALLET before spending.
