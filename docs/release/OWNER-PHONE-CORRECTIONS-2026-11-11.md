# Enjogerere owner-approved phone release correction contract — 2026-11-11

Scope: fix/phone-release-20261111; based on main after PR #27. Owner-approved changes ONLY. Do not merge, deploy, or build until corrected phone batch is verified and owner authorizes. Preserve production Roman API config and all approved functionality. Never silently revert prior repairs.

## Required corrections (not yet verified as implemented)
1. Flutterwave: recover and compare tested repair 80c2674 (54 tests / 11 payment tests), payment provider, checkout, models and tests; ensure Roman integration is compatible; do not replay transactions or duplicate payments.
2. Missing content titles: investigate Alpha and other titles; movie titles remain visible on banners; distinguish admin metadata from rendering.
3. Smallville: diagnose artwork mapping and image/cache behavior across accounts; do not stretch images.
4. Search: 'junior' must return eligible VJ Junior titles; inspect query/API/indexing/response mapping and production catalogue alignment.
5. Greeting: move greeting + customer name above banner; show at most twice per greeting period (morning/afternoon/evening) across app reopen, then hide; preserve banner title layout.
6. Cast: larger circular images, aspect-preserving cover/crop, readable names.
7. Global content states: shimmer only during fetch, empty only after successful empty response, failure with retry, cached content retained during refresh, bounded timeouts; never mask errors as no data.
8. Sections: tasteful Enjogerere accents for 'Recommended for You' and similar headers; maintain artwork priority.
9. Settings: redesign background, typography, hierarchy, icons, grouping, contrast; preserve every setting and function.
10. Subscription entitlements: Daily streaming only; Weekly streaming + limited offline phone downloads; Monthly streaming + full offline phone downloads + exclusive TV access and phone-to-TV offline playback. TV shows Monthly only. Roman backend authoritative for entitlement, quotas, expiry, and device access; admin configurable. Do not revoke legitimate paid periods or delete offline media when access changes. No client-only enforcement.

## Execution guardrails
- Per-device isolation: phone changes only on this branch; TV corrections on fix/tv-release-20261111; backend contract coordinated separately.
- One commit per issue or cohesive fix, evidence recorded (source, tests, status); avoid speculative rewrites and unrelated modifications.
- Never claim tested without actual evidence. No production changes, no main merge before owner approves the physical APK.
- Preserve approved TV artwork, phone UI, search/continue watching, Flutterwave, downloads, Activate TV UI and existing release protections.
- Validate historical repair provenance before porting changes; compare against current main and avoid overwriting newer fixes.
