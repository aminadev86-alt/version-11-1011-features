# Phone beta — owner approval, 2026-11-12

## Frozen baseline
- Approved phone source: `5d6f0494ee432aaf35f63d658323d7819dca97e6` (main at approval).
- Release correction branch `infra/phone-release-corrections-20261111` is an ancestor of main; no additional merge required.
- Roman production API: `https://roman.enjogerere.com/api/`.
- Owner approved Classic UI, Flutterwave, search, movie/episode downloads, artwork, notifications/progress, retry and offline playback. Flagship stability accepted for beta; actual low-RAM hardware remains unverified.
- Owner explicitly closed phone feature development. Do not merge older divergent branches or modify approved phone runtime during TV work.

## Deferred, not release blockers
- Download lifecycle refinements when leaving the app; owner accepted current behavior for beta.
- Admin-controlled search parameters based on customer search behavior.
- Experimental phone–TV Connect pairing/reconnection and offline local streaming, reserved for dedicated offline update.

## Remaining release gates
- Final Android TV physical verification, preserving approved artwork/UI and normal login, Roman production API, Monthly-only TV access. Exclude experimental Connect dependency.
- Combined final phone/TV stability checks, then signed Play Store bundles and authorized publishing.
- Exact tested APK run ID and checksum not recorded here; verify artifact provenance before signing. This record does not claim production deployment or low-RAM hardware certification.

TV work must not change the frozen phone source. Any future phone change requires explicit owner approval.
