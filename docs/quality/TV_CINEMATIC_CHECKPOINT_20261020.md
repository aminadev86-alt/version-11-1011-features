# Cinematic TV preview checkpoint — 2026-10-20

Status: automated UI checkpoint passed; preview available. Production release is not approved by this checkpoint.

## Reviewed source and artifacts

- APK source: [731854bea9040cbf3f960a51d1f0ffb92ec34cdd](https://github.com/Tukei1/TV-and-Phone/commit/731854bea9040cbf3f960a51d1f0ffb92ec34cdd).
- Approved cinematic reference: aminadev86-alt/romano, tv-cinematic-home-20261009, 471d8f81ea5119f0d059819bd16cd1997491d0cb.
- [Green workflow and logs](https://github.com/Tukei1/TV-and-Phone/actions/runs/39345215418).
- [APK package, checksum, badging and device checklist](https://github.com/Tukei1/TV-and-Phone/actions/runs/39345215418/artifacts/12230804541).
- [13 actual Flutter screenshots](https://github.com/Tukei1/TV-and-Phone/actions/runs/39345215418/artifacts/12230423208). These render the actual Home/SideMenu/TVHome and exit dialog with synthetic catalogue data/artwork; they are not live-catalogue or hardware captures.
- [Formatter-normalized reviewed source](https://github.com/Tukei1/TV-and-Phone/actions/runs/39345215418/artifacts/12230318252).

## Independently verified

Job 118376374019 reports `00:19 +31: All tests passed!`. Tests cover held arrows, visible focus bounds inside the 5% safe region, stable card layout, per-shelf composite content IDs, mixed title types, unsupported/empty rows, reorder/removal, covered-route scroll retention, navigation return, Android Back/exit-dialog dismissal, pagination request deduplication, enlarged text and reduced motion. Existing API/cache/player-control tests also passed. The covered-route probe is not an end-to-end real account/detail/playback test.

All 13 images were inspected across 960×540 and 1280×720. Screenshot comparison confirmed that the final font correction changed only the exit-dialog image; its No/Yes labels are legible and No starts selected. No second decoder, autoplay preview or artwork stretching was introduced.

Java 17.0.20.1 was asserted by CI; Java/Kotlin bytecode targets are aligned to 17 by the existing packaging preparation. Static analysis has zero errors, one existing unused player field warning and 65 informational findings, including new style findings. Analysis is not warning/info-clean.

The downloaded ZIP SHA-256 matches GitHub's artifact digest. The extracted APK SHA-256 matches SHA256SUMS.txt:
`d231570d7efb6245fa761d89ca66c76436b1d8930b675bd7999376a34d00337b`.
APK size: 149303817 bytes. Package: com.enjogerere.app.tvpreview; label: Enjogerere TV Preview; version 1.0.3/1008; minimum SDK 24. The downloaded binary passed the packaging verifier again: TV launcher, landscape, ARM32/ARM64 Flutter runtimes, bundled Inter faces and OFL license.

The implementation comparison against 993ce70e2518d80196dc0d1cec0692b48203749a contains TV UI/focus, tests, fonts, documentation and build tooling. Startup, API client, player engine, backend and phone source were not changed by this UI implementation. No builder branch was rewritten; no production merge or deployment was performed.

## Open device/release risks

| Item | Owner | Severity | Status / required evidence |
| --- | --- | --- | --- |
| Physical remote and low-end performance | Device QA / project owner | High | Open: run TV_CINEMATIC_DEVICE_CHECKLIST.md on real low-end and mid-range TVs; profile-mode frame time, memory and network measurements remain unverified. This debug preview cannot establish performance budgets. |
| Actual account, entitlement, details and playback return | Integration QA | High | Open: verify existing account login, subscription/rental enforcement and MKV/MP4/HLS playback on the real backend/device. Separate preview-package billing/provider registration is not established by these tests. |
| Golden regression baseline | UI / quality | Medium | Open: this workflow regenerates capture artifacts with --update-goldens. Freeze approved baselines and compare without that flag before enforcing a merge gate. |
| Native ABI packaging | Build / systems | Medium | Open: preview ships Flutter runtimes for ARM32/ARM64. Inherited plugin libraries also advertise x86/x86_64 in badging; x86 devices/emulators are unsupported by this preview. Filter all native libraries consistently before wider distribution. |
| Static-analysis style findings | UI / quality | Low | Open: resolve new informational style findings before merge; do not edit the existing unused player field as part of this TV UI change. |

Follow the [device checklist](TV_CINEMATIC_DEVICE_CHECKLIST.md), especially held/reversed arrows, real title → Back restoration, navigation → Right restoration, pagination and exit cancellation. Broader security/privacy, accessibility/localization, staged rollout and rollback gates are not certified by this UI preview checkpoint.
