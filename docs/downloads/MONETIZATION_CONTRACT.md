# Download monetization contract (draft — not live)

## Authority
Laravel is authoritative for subscription rights, rolling/weekly byte budgets,
device count, maximum video quality, concurrent transfer count, sequential
batch entitlement, export permission and offline playback lease. The Flutter
entitlement model is presentation/preflight only. Never rely on client-supplied
usage counters, file sizes, quality names, device identifiers or timestamps
for billing decisions.

## Proposed server operations
- GET /api/downloads/entitlements: authenticated, user/profile/device scoped,
  expiry, server window boundaries, remaining bytes, quality and feature flags.
- POST /api/downloads/reservations: idempotency key, content/episode ID, quality
  rendition ID, server-known size, device ID; atomically reserve budget and a
  concurrent transfer slot; issue short-lived signed media access.
- POST /api/downloads/reservations/{id}/complete: idempotent completion; account
  actual server-measured bytes; settle reserved bytes exactly once.
- POST /api/downloads/reservations/{id}/cancel: release unconsumed budget after
  verification. Expired reservations reconciled by a server job.
- GET /api/downloads/reservations: recovery of interrupted transfers and status.
- POST /api/downloads/exports: separate authorization and audit for exportable
  content; disallow by default and respect licensing/rights restrictions.

## Non-negotiable accounting
Use a transactional ledger with unique (account, idempotency key), immutable
reservation/settlement entries, UTC window boundaries, integer bytes and
server-side reconciliation. Concurrent downloads cannot overdraw the quota.
A weekly allowance such as 50 GB must specify decimal GB (50,000,000,000
bytes) versus GiB, calendar versus rolling window, and reset timezone.
Differentiate network bytes transferred, licensed content bytes saved, and
bytes of storage consumed. Choose one for pricing and expose the definition.

## Delivery controls
Quality is a server-approved rendition, not an arbitrary URL supplied by
Flutter. Only downloadable and properly licensed renditions can be selected.
Sequential downloads must check each episode's authorization and reserve its
bytes before transfer; batch membership alone does not authorize later items.
Default export off; never expose decrypted media through Gallery/Files without
explicit plan rights AND per-title distribution rights. App-private encrypted
offline playback and export are separate products.

## Open blockers
The current mobile download implementation still uses direct media URLs,
hardcodes 320p, and lacks a server reservation/settlement protocol. The
DownloadEntitlement model and tests are not wired to the API or UI and are
not a security boundary. No backend implementation, CI pass, APK, or physical
device validation is claimed.
