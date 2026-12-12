# Final Phone improvement-inclusion audit — 17 November 2026

## Inclusion verdict

All **34 must-carry improvement groups** listed below are present in the audited source. All **602 files** in the owner-approved frozen Phone/shared baseline remain present: **576 identical blobs**, **26 reviewed surgical modifications**, **zero deleted baseline files**. Eleven new source/test files bring the final inventory to **613 files**. The companion JSON records every path, original Git blob, final Git blob, SHA-256 and review reason. This establishes source inclusion, not 100% physical-device correctness or production-signing readiness.

The owner's request to critically analyse Improved_code and retain every improvement is the authority for this audit and the scoped restoration. Existing instructions excluding Connect, backend deployment and main merging remain in force. No whole older branch was transplanted over newer accepted runtime.

## Exact provenance and reconciliation

- Frozen owner-approved Phone: `5d6f0494ee432aaf35f63d658323d7819dca97e6`. Its complete Phone/shared tree is identical to protected main reference `046231883caa9a73c075e1a0ce8295b06c5117ec`.
- PR #30 latest approved reconciliation: `b5fdfa76cc6325c9d6d4f01257b13681b80bf2ff`, including owner TV hero-collapse corrections. Its 14 immutable historical sources / 302 decisions have been checked again. Every previous inclusion, exclusion or later surgical replacement has an explicit outcome in the JSON; **zero unexplained exclusions**.
- P0 repairs: `be98bf68388ceda67eb0074cfc9952a4ddecbba2`, `a0cd1abb8f2ce74842e9e74870b6af173c8c6114`, `1b01d84cc2d4177465af3fea20f9bd6c2019b2ae`.
- Detail artwork donor: `5bad0f1a44314e3fb1156410b579da0a628238c5`, specifically `55e1713` / `a7a23ca` / `408c785`. Only the existing bounded widget and two integration points were restored; the newer detail pages, controls, metadata and caches remain.
- Final build identity is the full SHA in the APK bundle's **SOURCE_COMMIT.txt**. **COMPLETENESS.json** contains the 613 source hashes; **RESOLVED-PUBSPEC.lock** records actual dependency resolution, **SIGNATURE.txt** the signing certificate, **APK-BADGING.txt** package/version/ABI, and **SHA256SUMS.txt** the APK hash. IMPROVEMENTS.md is this report. The complete test and compile logs remain in GitHub Actions for that SHA.

## Omissions found and corrected

**Completed offline notification:** P0 completion dismissed the saving notice but removed the previously approved “Ready to watch offline / 100%” confirmation. A failing regression reproduced the missing saved state. Completion now dismisses only its saving notice and posts the native saved/100% state under one reusable account/profile-specific notification key. Repeated completions replace that key instead of creating an episode-sized pile of notices. Native per-transfer controls and all local encryption/Hive gates remain. Tests verify 100% state, replacement key reuse, latest title, profile isolation, and no completion announcement under a switched profile.

**Movie/series artistic detail titles:** PR #30 excluded the active PhoneTitleArtwork helper as a superseded module even though current detail heroes had no equivalent artwork integration. Restore the exact donor widget and wrap each existing readable title fallback. It uses the correct kind/content ID/revision, HTTPS Roman route, contain scaling, and bounded decode width/height. Home artistic title remains. Tests check missing-ID fallback, movie URL/revision/dimensions and series-ID replacement.

**Previously uncommitted P0 evidence:** include the actual Lucky 319 / The Brave 386 shared-season-1 regression and read-only account investigation report updates. The completed source now includes this test; it is not left only in a local working tree.

## Must-carry matrix

“Preserved” is backed by exact baseline files and reviewed overlap hunks. “Reconciled” carries newer compatible changes. “Restored” repairs an identified omission. “P0 correction” implements the owner's current defect request. Detailed evidence paths are in the JSON; no status below claims physical acceptance.

| ID | Improvement | Inclusion |
| --- | --- | --- |
| PHONE-01 | Classic layout/default and deferred layout switching | preserved |
| PHONE-02 | Home/Search/Downloads/My Space navigation | preserved |
| PHONE-03 | Home lazy shelves and worker-isolate catalogue caches | preserved |
| PHONE-04 | Top-centred named greeting, twice per reopen period | reconciled |
| PHONE-05 | Home artistic title, watchlist/play controls, active-subscriber prompt | reconciled |
| PHONE-06 | Movie and series detail artistic title with text fallback | restored |
| PHONE-07 | Numeric rating, classification, year, quality; no VJ/TMDB poster text | p0_correction |
| PHONE-08 | Portrait/landscape artwork selection, recovery and saved fallbacks | preserved |
| PHONE-09 | Large circular cast portraits and biography | preserved |
| PHONE-10 | Typed/voice/VJ search, cancellation, stale guards, retry and empty state | reconciled |
| PHONE-11 | Shared catalogue/recommendation accents and layout | reconciled |
| PHONE-12 | Settings grouping, contrasts, toggles and all existing functions | preserved |
| PHONE-13 | Subscription parsing/retry and navigation/concurrency lifecycle | reconciled |
| PHONE-14 | Flutterwave cancellation, pending transaction and verification guards | preserved |
| PHONE-15 | OTP error/success reset and login overlay recovery | preserved |
| PHONE-16 | Playback admission and device release/resume ordering | preserved |
| PHONE-17 | Daily/Weekly/Monthly offline admission and server quota validation | preserved |
| PHONE-18 | Account/kids identity restored before scoped Hive boxes | preserved |
| PHONE-19 | Movie container preparation, encrypted save and atomic publication | preserved |
| PHONE-20 | Episode offline library show/season index filtering | preserved |
| PHONE-21 | Durable process-independent sequential native download queue | reconciled |
| PHONE-22 | Native progress/pause/resume/retry synchronized after backgrounding | p0_correction |
| PHONE-23 | Reserve final 10% for encryption/Hive; no premature offline 100% | reconciled |
| PHONE-24 | Native transfer notifications and per-task Pause/Resume/Cancel | preserved |
| PHONE-25 | Ready-to-watch 100% confirmation with bounded per-profile completion notice | restored |
| PHONE-26 | Journal recovery, completed-media reconciliation and failure cleanup | reconciled |
| PHONE-27 | Offline decryption, isolated temporary files and cleanup | preserved |
| PHONE-28 | Offline playback avoids network ads/subtitles while retaining online ad policy | preserved |
| PHONE-29 | Player controls, PiP, casting, subtitles, quality and lifecycle | preserved |
| PHONE-30 | Shared player scaling, zoom/pan, watchdogs and bounded recovery | preserved |
| PHONE-31 | Clean title/part identity across Search/Watchlist/details/player | reconciled |
| PHONE-32 | Series + season identity guards, including both series sharing season 1 | p0_correction |
| PHONE-33 | Offline episode/media validation and native/journal collision rejection | p0_correction |
| PHONE-34 | Roman service identity, Android prerequisites and vendored native/Cast dependencies | preserved |

## No silent inclusion of conflicting or unshipped experiments

- Connect pairing and offline phone-to-TV remain explicitly excluded by the owner. Existing approved activation/casting UI remains.
- No backend helper, account setting, entitlement policy, server configuration, restart or deployment is included. Roman API identity, Android platform source and shared playback/native implementation remain preserved.
- The earlier filename/SxxExx episode helper had **no runtime callers even on its donor branch**. Copying unused code would not repair identity. The active show/season/episode/URL validator and request generations are present and tested instead.
- Historical offline lease/key-vault/quality-picker modules absent from the accepted frozen beta are not silently advertised as shipping. Their backend/authentication prerequisites are not established by copying client files. Existing accepted licensing/subscription restrictions remain.
- Older greeting-above-banner placement is superseded by the later owner-approved top-centred greeting inside the banner. Its two-open counter is retained.
- Admin-controlled title artwork eligibility, missing-artwork alerts and provider transactions require their own live acceptance; this APK does not deploy those server changes.

## Actual verification and limits

Local pinned Flutter 3.47.9 / Dart 3.13.7: **77 Phone tests pass**, including the completed-notice regression and three artistic-title widget regressions. The removed-completion test failed before the correction. Phone analysis has zero errors under the existing nonfatal warning/info policy (236 findings). All original frozen Phone tests remain unchanged. The stronger shared-season regression also passes.

The source-reconciliation, credential-boundary and new completeness checks pass. The completeness guard runs in release CI before compilation, rejects missing/drifted/unaudited source files or omitted must-carry groups, and verifies both frozen and audit-baseline ancestry. Its self-test rejects drift and deletion. Existing full Phone, TV, shared and native checks remain enabled; the final APK must be taken from their matching source SHA, not an older successful build. Earlier P0 code passed 73 Phone tests, 15 shared widgets, 79 core checks, coalesced seeks, native compilation/11 native tests and the full TV suite; those older passes are not substituted for the final build's checks.

The Phone-wide buffering incident for twin51peaks recovered without backend/player configuration changes. A live server watch saw the Mongoose position advance from 22:11.369 to 24:22.204. Exact native Phone cause remains unconfirmed: no ADB device/native tunnel was connected. Source samples from three titles returned HTTP 206 at 32–53 Mbps from the VPS, not from the Phone. video_320 contains original-resolution sources for those titles, with no alternate quality URLs; the label does not prove low-bandwidth adaptation. No speculative player tuning or backend enrollment was applied.

The GitHub repository currently lists no production signing secrets. The existing build produces **ARM64 AOT release-mode QA APKs with ephemeral QA signing**, not a certified in-place update of the owner's installed application. Do not uninstall or erase existing data. Matching installed signing identity, owner physical acceptance, low-RAM profiling, subscription expiry/offline behavior, repeated starts/long playback, Classic UI and approved TV behavior remain separate gates. Main is not merged, Play Store is not published, and no deployment is performed.

## Release decision

**Source inclusion: complete for all 34 enumerated approved improvement groups, with no unexplained source omissions. Release readiness: HOLD for physical acceptance and production update signing.** “Final APK” identifies the final audited build candidate; it does not silently waive those gates or claim that every historical experimental branch has shipped.
