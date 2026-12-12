# Enjogerere Phone — Production APK Project Map

Updated: 2026-10-31 (Africa/Kampala)
Repository: Tukei1/Improved_code
App root: `flutter code 2/`
Working branch: `phone-offline-overhaul-20261029`
Production status: NOT RELEASE-READY; no physical-phone acceptance test verified.

## DONE (source change, validation stated separately)
- Phone download-interruption branch `phone-download-interruption-fix-20261031` built a LeakCanary 2.14 **debug diagnostic APK**, source `50d6839d`, run `41197162301`, artifact `13041586512`, expires 2026-11-14. Entitlement and interruption regression tests passed; Android debug compile and artifact upload passed. It is not production-signed and the native process-persistent transfer remains unfinished.
- Inspected phone Flutter/Android architecture and app manifest, APIs, Firebase/OneSignal startup, download routes, old/new Search paths, TV Search, and Romano search endpoints.
- Removed saved episode decryption-key logging: commit `40aff252`; code re-read confirms log removal. Physical verification pending.
- Traced successive Cast compilation failures (JVM 1.8-vs-17, removed Flutter v1 `Registrar`, missing AppCompat theme resource); vendored the MIT-licensed plugin with supported v2 registration and native dependency fixes: commit `abda3d7c`; Android debug APK CI now passed; casting on an actual phone remains untested.
- Isolated each decrypted offline playback into a unique temporary directory; added cleanup on failure/route exit and removed nullable-IV cast: commit `27d1d4ed`; physical verification pending.
- Prevented offline playback from waiting for network IMA preroll advertisements (`7e3c194e`) or remote subtitle URLs (`48f0b1a0`), retaining online behavior; physical no-Internet verification pending.
- Restored saved identity before opening user download boxes; made connectivity initialization single-subscription, initial offline detection immediate, and stopped global navigation resets: commit `2500df8d`; physical verification pending.
- Capped mobile decoded image memory at the TV-proven 30 MiB/50 images: commit `e47b058c`; LMK impact requires physical profiling.
- Updated phone `targetSdk` from 35 to 36 while retaining `compileSdk` 36: commit `1f1d07dd`; Android debug APK CI passed; edge-to-edge/UI regression checks remain pending.
- Debounced phone Search input and guarded stale/duplicate API and pagination requests: commit `7cff004f`; built in the verified debug APK; Search UI behavior remains to test on-device.
- Phone debug APK built successfully on 2026-10-31 from `63d5c8ae`: GitHub Actions run 41165166447, artifact 13029048871 (`phone-offline-debug-apk`, ZIP containing `app-debug.apk`); build and entitlement model tests passed. This is debug-signed, not a Play Store release.
- Previous source tests: three download-entitlement model tests passed in run 41045373040; these do not establish working backend quotas or offline playback.
- Romano Ed25519 signing unit tests passed (backend run 41165191671); signer remains unexposed and production issuance is not enabled.

## IN PROGRESS
- Signed release APK was skipped in one-shot CI because the four expected `PHONE_KEYSTORE_*` GitHub Actions secrets were not all present under those names. Product owner reports the signing keystore exists in Amina's local environment and GitHub secrets; Amina must map actual names, confirm certificate/fingerprint and run the manual signed release workflow before a stable in-place update can be supplied.
- Signed APK path staged on `phone-download-interruption-fix-20261031` at `2f012745`: manual-only release-mode APK workflow with explicit four GitHub Actions secret names, certificate/sha256 provenance and no embedded private key. Product owner reports local keystore and GitHub secrets use the same key; exact secret names/public signing certificate not independently verified yet. No run has been triggered.
- Investigated real-phone reproduction: a download reached 89% then appeared stuck after leaving/reopening app. Root cause in source: Dio transfer tied to in-process route, errors swallowed without clearing progress; route disposals clear shared provider and FFmpeg encryption reused an unmounted BuildContext.
- Staged safe navigation/failure-handling repair and ADB update helper on `phone-download-interruption-fix-20261031` (commit `8196abc2`); **not CI-tested, not merged, and not in the installed APK**. Repaired route progress lifetime, encryption provider capture, timeout/reset/error logs, and sequential episode continuation. The actual downloader still lacks native process-persistent transfer and HTTP Range resume.
- Staged phone debug APK workflow change to `workflow_dispatch` only. **No new GitHub Actions runs launched for this patch.**
- Seven-day offline licence: product owner confirmed grace from last server-verified renewal, including if paid subscription expires meanwhile, plus KEEP of encrypted files on expiry. Romano `download-metering-backend-20261029` signer passed its CI unit tests, but has no live authenticated issuance route.
- Separate phone staging branch `phone-offline-lease-verification-20261031` (`39dc171b`) adds an Ed25519 lease signature/scope/expiry/rollback verifier and focused tests. CI run 41169884161 passed (Flutter dependency resolution and seven focused signature/scope/expiry tests); NOT merged into the APK branch and NOT wired into playback. Public-key pinning, hardware-backed device identity and existing-download migration remain necessary.
- Install the successfully built phone debug APK on a separate test device; verify vendored Cast, Android 15/16 edge-to-edge/insets and downloads. GitHub artifact expires 2026-11-07.
- Audit full offline path: login persistence, download metadata, local file availability/decryption, network loss while playing, entitlement renewal and expiry.
- Evaluate crash/LMK/ANR pressure, image decoding, autoplay trailer lifecycle and PiP; no production stability claim yet.
- Identify OneSignal call sites and Firebase replacement before cleanup.

## NEEDS PRODUCT-OWNER DECISION
- User confirmed the installed phone APK must be retained as the update baseline; **no uninstall/data wipe**. APK updates must preserve installed app data and completed downloads. Debug CI signing continuity is unresolved; do not run a new phone build and suggest reinstall as a workaround.
- Seven-day expiry behavior CONFIRMED: keep encrypted file and offer reconnect/renewal without deletion. Exact message wording and existing-download migration remain implementation matters; no need to re-ask KEEP.
- Phone Search empty-state priority (Recent/Continue Watching vs Trending/Most Searched vs VJ-focused discovery); rank/order beyond correctness.

## BACKEND REQUIRED (not confirmed live)
- Integrate seven-day signed, user/profile/device/content-scoped offline playback leases after authenticated reservation/settlement and verified hardware-keystore enrollment. Romano includes a safe unexposed signing primitive; no production issuance/verification route yet.
- The Romano download entitlement route uses `auth:sanctum`, but the phone legacy login does not yet issue that verified API bearer token. Do not expose billable operations through the legacy `apipurchasecode` middleware (it does not authenticate).
- Check `predictive_search` parent/kid filtering and cache isolation before use by phone: its cache key is query+user, and its source searches active videos without the legacy endpoint's parent-control check.
- Verify which Romano search routes and admin controls are actually deployed to Roman production.

## DISCOVERED
- Existing APK debug signing uses CI-runner default debug keystore. The next ephemeral runner can generate a different signing certificate; `adb install -r` then rejects in-place update. Must configure a stable test signing key before calling the phone ADB update bridge reliable. Do not uninstall the user's test APK without explicit data-loss approval.
- Existing no-Internet page already offers Open Downloads; movie/episode download routes pass local saved files into local player/FFmpeg decryption. Startup bypasses online settings when connection is unavailable, and the downloaded-player's primary media path is local.
- IMA preroll gating previously held a downloaded film paused while waiting for network ads even when offline; remote subtitle fetching could also await unavailable URLs. Both are guarded by connectivity now; cached/offline subtitle packaging still requires product and backend design.
- Previous ConnectivityProvider created duplicate subscriptions and replaced navigation on network drop; fixed in `2500df8d`, physical interruption test pending.
- Legacy phone Search uses `search_content`: title/category/language matching with newest-first ordering; no rich intent recognition on phone. It previously dispatched an API request on every keystroke, risking inflated counts and network load. Client debounce/stale-response guard is now committed; backend search-event counting remains to fix.
- Romano source exposes `predictive_search`, `search_autocomplete`, `search_initial_state`, user search history, missing-search tracking, fuzzy/VJ/cast/genre matching, ranking and fallback recommendations. Source presence is not deployment proof.
- TV Search controller has request-generation cancellation/guard, pagination and errors. Valuable phone parity reference.
- OneSignal remains in package and runtime alongside Firebase Messaging. Manifest still carries TV/legacy Android declarations; require usage and package compatibility audit before removal.
- Google Play now requires API 36 for submitted phone updates (from 2026-08-31); phone target raised to 36. Edge-to-edge/insets and compatibility regression testing are required before release. Official policy: https://support.google.com/googleplay/android-developer/answer/11926878
- APK CI runs 41045373040 and 41159695587 failed in obsolete `flutter_cast_video` Android code; vendored source fixes require clean CI verification.
- Later APK CI uncovered GitHub-hosted runner disk exhaustion (14 GB image, Android SDK/NDK/Gradle consumed it), plus runner shutdown interruptions. Runner-only cleanup in `63d5c8ae` fixed build capacity; successful Android debug APK CI run 41165166447.

## NEXT
0. Finish background-transfer resilience and secure/repeatable test signing; preserve CI budget by manually building only after source validation. Current working branch APK workflow still auto-builds on phone source changes until the staged manual-only change is adopted.
1. Review/merge the CI-tested phone licence verifier when signing-key distribution and legacy-download rollout are ready; do not enforce it prematurely.
2. Physically verify the built debug APK on a separate phone: install, casting, movie/episode download, Friday-to-Saturday no-Internet playback, app relaunch, navigation/insets and Android 16.
3. Complete a securely authenticated Romano signing/renewal API, phone signing-key trust and Android Keystore device binding; handle legacy downloads before switching on mandatory lease enforcement.
4. Continue security/logging, memory and lifecycle cleanup; agree Search landing priority with product owner.
