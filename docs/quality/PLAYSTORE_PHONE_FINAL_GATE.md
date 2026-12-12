# Enjogerere Phone — final Play Store AAB work tracker

Updated: 2026-11-08 (EAT). Owner-approved scope: **these seven items are the remaining phone Play Store bundle work items**. This is a planning inventory, not proof that other regressions cannot exist. Any newly verified release blocker must be recorded explicitly, not concealed or silently scoped out.

## AI contributor operating rules

- Treat this checklist as the authoritative remaining-work list for the **phone Play Store AAB**; do not confuse a diagnostic Profile APK with a signed release AAB.
- Read `AGENTS.md`, `.github/feature-lock.json`, and the Feature Tree before source changes; existing governance, staging isolation, and production protections remain in force.
- Update this file **as each item is verified**, replacing `[ ]` with `[x]` only when commit SHA, tests, and relevant measurements are linked below. No claims based solely on code edits.
- After every completed item, record date/time (EAT), commit, verification evidence, and any unresolved risks. Keep remaining items visible and current.
- Do not publish to Play Store, merge unreviewed source, or alter production without a separate explicit release action.

## Remaining release work

- [ ] **1. Cached cold start:** render previously cached home content before remote refresh, with measured startup timing on low-end Android.
- [ ] **2. Instant navigation:** implement bounded, cancellable adjacent-detail prefetch and measure navigation latency.
- [ ] **3. RAM and UI:** finish image decode sizing, scrolling/controller lifecycle and memory profiling; validate low-RAM stability.
- [ ] **4. Compatibility:** verify Firebase, player, downloads, Flutterwave, cinematic artwork and relevant existing app functionality via regression tests.
- [ ] **5. Code quality:** resolve compilation errors and pass required analysis, tests, and release checks.
- [ ] **6. Build:** compile and verify Phone Profile APK for diagnostics, then signed Play Store AAB with version/signature/provenance evidence.
- [ ] **7. Physical profiling:** record cold start, memory, navigation and player disposal measurements on real low-end Android hardware.

## Branches that must be carried forward

Recorded 2026-11-08T03:56:37+03:00 (Africa/Kampala). Use the pinned commits when checking a build. For the phone release, verify the three integrated download sources together before packaging. Preserve the remaining references for their stated QA or separate release scope.

| Branch | Pinned source | Required handling |
| --- | --- | --- |
| `main` | [`34c8d42`](https://github.com/Tukei1/Improved_code/commit/34c8d4294b4cb381c942b435e810ab13235f29df) | Governed base for PR #19. |
| `infra/phone-release-candidate` | [`2e8e2ca`](https://github.com/Tukei1/Improved_code/commit/2e8e2ca6f87cf00d413d427a2e913041203ee2d6) | Phone Profile APK source. Includes cached startup, catalogue preview, safe retries, and the restored download stack. |
| `fix/offline-download-notifications` | [`94e7594`](https://github.com/Tukei1/Improved_code/commit/94e759479c20c3fba8c32b41c87689a8c3410ac4) | Integrated. Native transfer and notifications, restart recovery, Retry UI and the season download offer after a valid episode attempt. |
| `infra/offline-notification-runtime` | [`5defbd2`](https://github.com/Tukei1/Improved_code/commit/5defbd2a6a0f8aa71e1e8f8b1ddd8a24563d9049) | Integrated prerequisite. Android permissions and foreground service declarations, dependency and lockfile. |
| `fix/offline-episode-download-index` | [`72f4065`](https://github.com/Tukei1/Improved_code/commit/72f4065ad1c7bf15d7a117aaa67604f39d6bdbd5) | Integrated. Explicit show ID, season matching and refresh when an episode is saved. |
| `feature/phone-tv-title-artwork-20261107` | [`5bad0f1`](https://github.com/Tukei1/Improved_code/commit/5bad0f1a44314e3fb1156410b579da0a628238c5) · [`408c7856 artwork`](https://github.com/Tukei1/Improved_code/commit/408c785699a9896b8569ff7f50cfee9338458b7a) | Selected cache and controller work integrated. Phone artwork still needs a separate compatibility pass. The branch also touches TV. |
| `repair/surgical-phone-baseline-20261106` | [`798f02c`](https://github.com/Tukei1/Improved_code/commit/798f02c2f4dfc054a84ef27f384d923111e6a250) · [`638ccef Cast`](https://github.com/Tukei1/Improved_code/commit/638cceff6be0ca305e74d3d5cb0f92a409fa9bab) | Check individual player, Cast, and staging pilot fixes against the release candidate. Separate repair history. |
| `test/flutterwave-live-receipt-20261107` | [`09c3c10`](https://github.com/Tukei1/Improved_code/commit/09c3c10fbdfc6415f06cbe74cd631611c6e9f57d) | Live receipt test source. Verify compatibility before carrying checkout changes. |
| `test/flutterwave-mock-20261107` | [`87da3c6`](https://github.com/Tukei1/Improved_code/commit/87da3c63dcbea801de45a5565d10473874bb25ed) | Mock checkout fixture for QA. |
| `test/phone-download-diagnostics-20261107` | [`3f87f4b`](https://github.com/Tukei1/Improved_code/commit/3f87f4b180ba6f92d2e478d552c56422f60f2e72) | Opt-in diagnostics APK source for lifecycle troubleshooting. |
| `phone-background-resume-20261031` | [`f237151`](https://github.com/Tukei1/Improved_code/commit/f237151873e04cb41c70dbced13d56ec9d00037b) · [`b38f461`](https://github.com/Tukei1/Improved_code/commit/b38f4615e9980a6ca6ebd2f6129fc5ff80d56695) · [`c91fecf`](https://github.com/Tukei1/Improved_code/commit/c91fecf8c4606dc729be5286e454f056868985cf) | Historical donor for episode indexing and notification recovery. Use the detached branches above for phone integration. |
| `feature/enjogerere-connect-20261101` | [`d98f8cd`](https://github.com/Tukei1/Improved_code/commit/d98f8cdfa3c308bba183d355d8da19f3621fdd11) | Preserve for the separate Connect/TV effort. |
| `codex/tv-artwork-content-only` | [`0843841`](https://github.com/Tukei1/Improved_code/commit/08438414ad4edfb8f6b500ba042f8fb78ea10afd) · [`26d7b52 Prime baseline`](https://github.com/Tukei1/Improved_code/commit/26d7b528389123c8a9eace7538590fbf90a35233) | Historical TV artwork reference. The named branch is absent from this repository; both commit objects were verified. The exact historical branch tip could not be confirmed. |
| `codex/roman-playback-alignment` | [`ec3651a`](https://github.com/Tukei1/Improved_code/commit/ec3651a31f4884d44d16500fc862088a1d3d003e) | Separate Romano playback and search reference. |

### Profile APK retrieval

- The corrected APK is built from `2e8e2ca6f87cf00d413d427a2e913041203ee2d6`. Open the [GitHub build](https://github.com/Tukei1/Improved_code/actions/runs/42430717317) and download `enjogerere-phone-profile-apk` once published. Confirm `SOURCE_COMMIT.txt` before installing.
- The earlier `2184d39` APK contains episode indexing and the catalogue preview. The detached notification runtime, restart recovery, Retry UI and season download offer first enter this candidate at `2e8e2ca`.
- Device verification is pending for background transfer, notifications, recovery after restart, Retry and the season offer. The signed Play Store AAB is a separate gate.

## Progress evidence (not yet sufficient to check off a release item)

- `408c7856` — cinematic title artwork decode bounds.
- `0b3acbf9` — section scroll-controller cleanup.
- `0c2c73e1` — deduplicate feed rows before controller allocation.
- `55ed6c7f` — home section cache JSON isolate processing.
- `5bad0f1a` — banner/section cache JSON isolate processing.
- `2184d39` — previous Profile APK compiled and passed signature checks. [Phone CI](https://github.com/Tukei1/Improved_code/actions/runs/42425194796).
- `2e8e2ca` — integrated the detached download and notification fixes. Scope, analysis and phone tests passed. [Corrected build](https://github.com/Tukei1/Improved_code/actions/runs/42430717317).

**Current release status:** 0/7 verified complete. Do not tick any item without evidence. Production untouched.
