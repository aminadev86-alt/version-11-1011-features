# Phone / TV release candidate — 17 November 2026

Candidate branch: `infra/phone-tv-release-candidate-20261117`. Base: `046231883caa9a73c075e1a0ce8295b06c5117ec` (fetched main). No merge, deployment, database change, or modification to Roman's server. Historical Connect ref stays at `d98f8cdfa3c308bba183d355d8da19f3621fdd11`.

Owner request in this session authorizes cross-feature reconciliation and full CI. This is the amendment to the previous phone-only feature contract. The separate RC contract enumerates exact files and leaves service identities, native platforms, backend helpers and shared engine unchanged.

## Reconciliation decisions

- #26: retain main's gateway parsing/provider/checkout; restore missing subscription model coercion, bounded retry provider/UI and all 11 payment repair cases. Reconcile provider request tracking with main navigation, which primes the spinner before loading plans; add three navigation/concurrency/disposal regression cases. Do not overwrite newer API download policy or artwork code.
- #25: retain the later owner-approved greeting **inside** the hero (`55c3bfb`) rather than reverting to the older above-banner layout.
- #18: retain newer tracker and frozen beta evidence. Seven Play Store gates are historical open checks, not automatically completed by this reconciliation.
- #15/#16/#17: retain already adopted episode indexing, Android prerequisites and newer durable notification/progress/retry implementation. Their source tests remain; older branches are not merged wholesale.
- #11: use only approved functionality already carried through detached phone fixes/main. Exclude Connect Dart/native libraries, auth/environment switches, removed IMA ads and obsolete offline runtime. Tests that import those absent historical modules are inventoried as excluded; current tests are retained. No claim of equivalent coverage for every historical offline module.
- #14: exclude entirely (Connect-only dispatcher and manifest).
- Latest TV source `8c2800821bf141d8f5227c4b9a67cb8e8529e4a6`: include all TV client and regression deltas, plus additive phone part/VJ presentation and its test. Preserve newer phone checkout/download code. Include source checkpoint/policy documents as historical evidence, not claims of completed acceptance.
- `feature/ui-tv-complete-20261111`: TV runtime is identical to the old TV baseline on main; exclude its obsolete phone snapshot and branch-only preview workflow changes. Full RC CI supplies AOT compilation without transplanting that history.
- `fix/tv-release-20261111` is already an ancestor of main. Earlier artwork/physical/roman branches are references; no whole-branch merge or endpoint change.
- Exclude `tools/tv/backend-designed-artwork/app/Services/TvDesignedTitleArtwork.php` donor changes. Preserve Roman's newer server by making no server changes and shipping no backend patch from this candidate.

## CI integration repair

Initial candidate `1b4f7b64d73e318be8fb24d3687922635b41a436` exposed a drifting TV UI workflow: unpinned stable selected Flutter 3.50.0 and failed with a system-font scheduler callback after test disposal. Pin that check to 3.47.9, the exact SDK used by the approved TV source and full RC checks. No test is skipped or assertion removed. The candidate workflow runs once on branch push rather than duplicating AOT builds on the PR merge ref.

## Validation and release hold

Local: source preservation/Connect exclusion guard, credential boundary and feature-lock self-tests pass. Exact-commit remote CI status and build provenance are recorded in [draft PR #30 checks](https://github.com/Tukei1/Improved_code/pull/30/checks). The initial code revision passed 56 phone, 194 TV and 15 shared tests; current CI must additionally cover the three navigation regression cases. CI runs the complete phone and TV suites and analysis, shared playback Dart/widget/analysis checks, native plugin compile + two Android unit suites, and phone ARM64 / TV ARM32+ARM64 AOT builds with temporary QA signing. Existing mandatory PR checks remain enabled. Generated visual captures use the repository's `--update-goldens` policy; generating a golden is not independent visual approval.

Merge remains blocked until exact-commit CI succeeds **and** owner physical acceptance is recorded. No signed Play Store AAB or production signing/publishing is claimed. Phone low-RAM profiling and TV hardware navigation/playback remain unverified here. Real provider transactions are not exercised by fixtures.

Strict authentic-logo filtering and idempotent Admin alerts still require Roman server verification across Home, Search, banners, direct details, cast, Watchlist, cache and pagination. Latest client hides explicit `artwork_ready:false` but permits legacy absent flags. Thus final strict artwork compliance is **not verified**; do not silently change or deploy the server to satisfy it.

## Sources and file-by-file decisions

Each table uses its source's merge-base delta, not a two-tree replacement diff. A file can appear under several sources because decisions differ by provenance. `KEEP NEWER` means exclude that older donor blob while retaining approved behavior; it does not assert every old hunk was merged. JSON companion records immutable source/main blob IDs and candidate SHA-256 for each row.

### PR #26

Source `84c913c6143355f0467b5b6a94bbc8fd34ebc501`; merge base `6b29cc826cfe8d3e5b40bce1e20770aa1c5a1170`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/feature-lock.json` | REPLACE CONTRACT | Use owner-authorized RC contract pinned to current main, never an old feature manifest. |
| `.github/workflows/phone-signed-release-apk.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |
| `docs/feature-tree/2026-11-10-payment-repair.json` | EXCLUDE HISTORICAL RECORD | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |
| `flutter code 2/lib/model/paymentoptionmodel.dart` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/lib/model/subscriptionmodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/provider/paymentprovider.dart` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/lib/provider/subscriptionprovider.dart` | SURGICAL MERGE | PR26 retry/generation behavior plus independent active-request tracking for existing navigation spinner; three additional regressions. |
| `flutter code 2/lib/subscription/allpayment.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/subscription/subscription.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/webservice/apiservices.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/test/payment_repair_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |

### PR #25

Source `ca1a6e182832acc441435ff07857ee4b507d819c`; merge base `6b29cc826cfe8d3e5b40bce1e20770aa1c5a1170`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/feature-lock.json` | REPLACE CONTRACT | Use owner-authorized RC contract pinned to current main, never an old feature manifest. |
| `docs/feature-tree/2026-11-09-phone-greeting-banner-title.json` | EXCLUDE HISTORICAL RECORD | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |
| `flutter code 2/lib/pages/home.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |

### PR #18

Source `75ea35c3eaf65b05896032bdd3d229891a4c9e26`; merge base `34c8d4294b4cb381c942b435e810ab13235f29df`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/feature-lock.json` | REPLACE CONTRACT | Use owner-authorized RC contract pinned to current main, never an old feature manifest. |
| `docs/feature-tree/2026-11-07-phone-playstore-tracker.json` | EXCLUDE HISTORICAL RECORD | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |
| `docs/quality/PLAYSTORE_PHONE_FINAL_GATE.md` | KEEP NEWER | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |

### PR #17

Source `94e759479c20c3fba8c32b41c87689a8c3410ac4`; merge base `69bd7412dc1d2ccb44fee68d3d09dae155ab7901`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/feature-lock.json` | REPLACE CONTRACT | Use owner-authorized RC contract pinned to current main, never an old feature manifest. |
| `docs/feature-tree/2026-11-07-offline-download-notifications.md` | EXCLUDE HISTORICAL RECORD | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |
| `docs/feature-tree/2026-11-07-offline-notification-runtime.md` | EXCLUDE HISTORICAL RECORD | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |
| `flutter code 2/android/app/src/main/AndroidManifest.xml` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/main.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/model/download_episode_filter.dart` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/lib/pages/mydownloads.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/myepisodedownloads.dart` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/lib/provider/videodownloadprovider.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/services/persistent_offline_downloads.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/utils/utils.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/webservice/apiservices.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/widget/episodebyseason.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/pubspec.lock` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/pubspec.yaml` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/test/download_episode_filter_test.dart` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/test/download_interruption_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/test/persistent_download_recovery_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |

### PR #16

Source `5defbd2a6a0f8aa71e1e8f8b1ddd8a24563d9049`; merge base `69bd7412dc1d2ccb44fee68d3d09dae155ab7901`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/feature-lock.json` | REPLACE CONTRACT | Use owner-authorized RC contract pinned to current main, never an old feature manifest. |
| `docs/feature-tree/2026-11-07-offline-notification-runtime.md` | EXCLUDE HISTORICAL RECORD | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |
| `flutter code 2/android/app/src/main/AndroidManifest.xml` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/pubspec.lock` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/pubspec.yaml` | RETAIN | Exact donor blob retained on main. |

### PR #15

Source `72f4065ad1c7bf15d7a117aaa67604f39d6bdbd5`; merge base `69bd7412dc1d2ccb44fee68d3d09dae155ab7901`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/feature-lock.json` | REPLACE CONTRACT | Use owner-authorized RC contract pinned to current main, never an old feature manifest. |
| `docs/feature-tree/2026-11-07-offline-episode-download-index.md` | EXCLUDE HISTORICAL RECORD | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |
| `flutter code 2/lib/model/download_episode_filter.dart` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/lib/pages/myepisodedownloads.dart` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/test/download_episode_filter_test.dart` | RETAIN | Exact donor blob retained on main. |

### PR #14

Source `751adbacb550098bc357ed55baaa0ee66aca9b5f`; merge base `69bd7412dc1d2ccb44fee68d3d09dae155ab7901`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/feature-lock.json` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `.github/workflows/connect-physical-test-apks.yml` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |

### PR #11

Source `f237151873e04cb41c70dbced13d56ec9d00037b`; merge base `57098d2de86becac4d85bd19822ae0cf5778e823`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/workflows/connect-native-compile.yml` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `.github/workflows/connect-physical-test-apks.yml` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `.github/workflows/phone-offline-debug-apk.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |
| `.github/workflows/phone-one-shot-apk.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |
| `.github/workflows/playback-checks.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |
| `.github/workflows/tv-test-apk.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |
| `docs/PHONE_PRODUCTION_STATUS.md` | KEEP NEWER | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |
| `docs/connect-v1-contract.json` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `docs/connect/APK_READINESS_SCORECARD.md` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `docs/connect/IMPLEMENTATION_STATUS.md` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `docs/connect/PHYSICAL_TEST_BUILD.md` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `docs/connect/REQUEST_PHYSICAL_TEST_APKS.md` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `enjogeleletv/android/app/src/main/AndroidManifest.xml` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/android/app/src/main/kotlin/com/enjogerere/app/ConnectDeviceKeys.kt` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `enjogeleletv/android/app/src/main/kotlin/com/enjogerere/app/ConnectNsd.kt` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `enjogeleletv/android/app/src/main/kotlin/com/enjogerere/app/MainActivity.kt` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/ui/presentation-v1.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/main.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/model/episodebyseasonmodel.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/model/episodebyshortsmodel.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/model/player_model.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/detailstabs.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/home.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/otpverify.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `enjogeleletv/lib/pages/profile.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/searchcontent.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/splash.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/tvhome.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/tvmoviedetails.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/tvrentstore.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/tvshorts.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/tvshowdetails.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/tvvideosbyid.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/pages/tvwatchlist.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/players/player_video.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/provider/sectiondataprovider.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/services/tv_presentation.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/shimmer/shimmerutils.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/shimmer/shimmerwidget.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/utils/constant.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/utils/tv_anchor_scroll.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/utils/tv_shelf_layout.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/webservice/apiservices.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/connect_library_shelf.dart` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `enjogeleletv/lib/widget/connect_tv_pair_panel.dart` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `enjogeleletv/lib/widget/episodebyseason.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/landscapelist.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/sidemenu.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/tv_action_button.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/tv_cast_destination.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/tv_content_badges.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/tv_description.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/tv_detail_scene.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/tv_focus_tile.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/tv_login_view.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/widget/tv_remote_slider.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/connect_library_shelf_test.dart` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `enjogeleletv/test/tv_anchor_navigation_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/tv_cached_catalogue_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/tv_cast_destination_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/tv_cinematic_capture_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/tv_json_screen_capture_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/tv_presentation_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/tv_search_experience_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/tv_settings_design_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/tv_ui_contract_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/test/tv_ux_repair_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/android/app/src/main/AndroidManifest.xml` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/android/app/src/main/kotlin/com/enjogerere/app/ConnectDeviceKeys.kt` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `flutter code 2/android/app/src/main/kotlin/com/enjogerere/app/ConnectNsd.kt` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `flutter code 2/android/app/src/main/kotlin/com/enjogerere/app/MainActivity.kt` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/main.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/model/download_episode_filter.dart` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/lib/model/loginregistermodel.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/model/offline_artwork.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/lib/pages/connect_phone_pair_page.dart` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `flutter code 2/lib/pages/contentvideodetails.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/mydownloads.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/myepisodedownloads.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/settings.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/players/player_video.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/provider/generalprovider.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/provider/reviewprovider.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/provider/videodownloadprovider.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/services/debug_api_environment.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/lib/services/offline_media_container.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/lib/services/offline_media_key_vault.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/lib/services/offline_staging_cleanup.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/lib/services/persistent_offline_downloads.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/services/premium_download_worker_gate.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/lib/utils/constant.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/utils/hive_service.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/utils/session_logout.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/utils/utils.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/webservice/apiservices.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/widget/episodebyseason.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/widget/premium_download_quality_picker.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/pubspec.lock` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/pubspec.yaml` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/test/download_episode_filter_test.dart` | RETAIN | Exact donor blob retained on main. |
| `flutter code 2/test/download_interruption_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/test/offline_artwork_test.dart` | EXCLUDE INCOMPATIBLE DONOR TEST | Test imports historical offline modules absent from approved main; do not reintroduce superseded key vault/container/staging stack. Retain current download interruption, recovery, entitlement and episode regression suites. Historical behavior is not independently certified. |
| `flutter code 2/test/offline_media_container_test.dart` | EXCLUDE INCOMPATIBLE DONOR TEST | Test imports historical offline modules absent from approved main; do not reintroduce superseded key vault/container/staging stack. Retain current download interruption, recovery, entitlement and episode regression suites. Historical behavior is not independently certified. |
| `flutter code 2/test/offline_media_key_vault_test.dart` | EXCLUDE INCOMPATIBLE DONOR TEST | Test imports historical offline modules absent from approved main; do not reintroduce superseded key vault/container/staging stack. Retain current download interruption, recovery, entitlement and episode regression suites. Historical behavior is not independently certified. |
| `flutter code 2/test/offline_staging_cleanup_test.dart` | EXCLUDE INCOMPATIBLE DONOR TEST | Test imports historical offline modules absent from approved main; do not reintroduce superseded key vault/container/staging stack. Retain current download interruption, recovery, entitlement and episode regression suites. Historical behavior is not independently certified. |
| `flutter code 2/test/persistent_download_recovery_test.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `packages/enjogerere_playback/lib/enjogerere_playback.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `packages/enjogerere_playback/lib/src/connect_access.dart` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `packages/enjogerere_playback/lib/src/connect_device_identity.dart` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `packages/enjogerere_playback/lib/src/connect_local_discovery.dart` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `packages/enjogerere_playback/lib/src/connect_pair_api.dart` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |
| `packages/enjogerere_playback/pubspec.yaml` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `packages/enjogerere_playback/test/connect_access_test.dart` | EXCLUDE | Experimental Connect pairing/local discovery/local phone-to-TV or dedicated Connect build/docs; preserve historical branch only. |

### TV latest: fix/tv-home-ott-20261112

Source `8c2800821bf141d8f5227c4b9a67cb8e8529e4a6`; merge base `046231883caa9a73c075e1a0ce8295b06c5117ec`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/workflows/roman-physical-test-apks.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |
| `docs/quality/TV-AUTHENTIC-TITLE-PUBLICATION-GATE-20261117.md` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `docs/quality/TV-PHYSICAL-SURGICAL-BATCH-20261116.md` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `docs/quality/TV-RELEASE-HOLD-FINAL-CHECKPOINT-20261117.md` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `docs/tv-artwork/WEBP-TMDB-AGE-RAM-CONTRACT-20261116.md` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/luna/player_gate.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/main.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/model/content_title_identity.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/model/contentdetailmodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/model/player_model.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/model/poster_presentation.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/model/searchmodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/model/sectionbannermodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/model/sectionlistmodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/model/tv_tile_metadata.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/pages/detailstabs.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/pages/home.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/pages/searchcontent.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/pages/settings.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/pages/tv_account_access.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/pages/tvhome.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/pages/tvmoviedetails.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/pages/tvshowdetails.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/pages/tvwatchlist.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/players/player_video.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/provider/watchlistprovider.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/utils/tv_shelf_layout.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/utils/utils.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/episodebyseason.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/landscapelist.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/mynetworkimg.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/sidemenu.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_action_button.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_card_tag.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_cast_destination.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_cast_portrait.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_catalogue_grid.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_content_badges.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_detail_scene.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_details_cast.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_focus_hero.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_focus_highlight.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_focus_tile.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_hero_backdrop.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_home_access.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_pause_details.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_poster_title_artwork.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/lib/widget/tv_title_artwork.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/content_title_identity_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/search_focus_regions_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_age_tmdb_webp_contract_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_artwork_only_catalogue_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_cast_destination_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_cinematic_capture_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_controls_design_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_final_physical_findings_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_json_screen_capture_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_pause_details_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_search_experience_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_settings_design_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_title_artwork_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `enjogeleletv/test/tv_ui_contract_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/model/content_title_identity.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/model/contentbyidmodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/model/contentdetailmodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/model/playermodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/model/searchmodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/model/sectionbannermodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/model/sectionlistmodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/model/watchlistmodel.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/pages/contentbyid.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/pages/contentshowdetails.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/pages/contentvideodetails.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/pages/find.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/pages/home.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/pages/myspace.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/pages/mywatchlist.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/players/player_video.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/widget/content_section_widget.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/lib/widget/phone_poster_badge.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `flutter code 2/test/content_title_identity_test.dart` | INCLUDE | Exact approved source blob; client/test/document delta only. |
| `tools/tv/backend-designed-artwork/app/Services/TvDesignedTitleArtwork.php` | EXCLUDE DONOR | Preserve main server reference byte for byte; Roman live implementation is outside this client release and is untouched. |

### TV preview: feature/ui-tv-complete-20261111

Source `9984c56eded6751c7025b4e5fa89a811b5916134`; merge base `6b29cc826cfe8d3e5b40bce1e20770aa1c5a1170`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/feature-lock.json` | REPLACE CONTRACT | Use owner-authorized RC contract pinned to current main, never an old feature manifest. |
| `.github/workflows/tv-release-physical-apk.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |
| `.github/workflows/tv-search-preview.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |
| `docs/feature-tree/2026-11-11-tv-profile-physical-build.json` | EXCLUDE HISTORICAL RECORD | Current owner phone beta and RC evidence take precedence over historical proposed/untested status; never claim historical QA as current. |
| `tools/tv/prepare_release_preview.py` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |

### TV release: fix/tv-release-20261111

Source `16fbd85439e9aa114fba64a5f112302436621816`; merge base `16fbd85439e9aa114fba64a5f112302436621816`; ancestor of current main: True.

Already included by ancestry; no missing main-relative files.

### TV/phone title artwork

Source `5bad0f1a44314e3fb1156410b579da0a628238c5`; merge base `69bd7412dc1d2ccb44fee68d3d09dae155ab7901`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/workflows/phone-roman-admin-test.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |
| `enjogeleletv/assets/locales/af.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/ar.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/de.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/es.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/fr.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/gu.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/hi.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/id.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/nl.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/pt.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/sq.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/tr.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/assets/locales/vi.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/main.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/lib/model/paymentoptionmodel.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `enjogeleletv/pubspec.yaml` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/android/app/src/main/AndroidManifest.xml` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/af.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/ar.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/de.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/es.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/fr.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/gu.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/hi.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/id.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/nl.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/pt.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/sq.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/tr.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/assets/locales/vi.json` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/main.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/model/paymentoptionmodel.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/bottombar.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/contentshowdetails.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/contentvideodetails.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/loginemailotp.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/loginsocial.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/myepisodedownloads.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/otpverify.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/remotemaclogin.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pages/settings.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/provider/generalprovider.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/provider/homeprovider.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/provider/sectiondataprovider.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/pushservice/pushnotificationservice.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/utils/adhelper.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/utils/constant.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/utils/dev_backend.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/lib/utils/episode_identity.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/lib/utils/session_logout.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/utils/utils.dart` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |
| `flutter code 2/lib/widget/phone_title_artwork.dart` | EXCLUDE SUPERSEDED MODULE | Historical runtime absent from frozen phone beta; importing it would replace the newer accepted architecture. No blanket branch merge. |
| `flutter code 2/pubspec.yaml` | KEEP NEWER / SURGICAL OVERLAP | Preserve current main implementation with approved latest TV/part-identity delta where applicable; older whole-file donor would regress later fixes. |

### Roman playback reference

Source `ec3651a31f4884d44d16500fc862088a1d3d003e`; merge base `ec3651a31f4884d44d16500fc862088a1d3d003e`; ancestor of current main: True.

Already included by ancestry; no missing main-relative files.

### TV/phone physical workflow

Source `21647efbef8f223721d060edde23dccbe4402fdf`; merge base `b862e3bfccc1e8c983f653211805bbcf8fa48651`; ancestor of current main: False.

| File | Decision | Reason |
| --- | --- | --- |
| `.github/workflows/roman-physical-test-apks.yml` | KEEP MAIN / EXCLUDE DONOR | Avoid obsolete branch triggers, narrowed suites, environment switches or build-only history; dedicated complete RC CI covers both apps and native/shared checks. |

The existing Luna PHP producer-consumer test is skipped without `LUNA_FIXTURES`; this repository has no Laravel producer checkout or real response artifact. No synthetic file is substituted. No ADB device was attached at verification time. These limitations remain explicit even if client CI is green.

## Candidate integration files

| File | Inclusion reason |
| --- | --- |
| `.github/feature-lock.json` | Exact owner-approved cross-feature path contract pinned to current main. |
| `.github/workflows/release-candidate-checks.yml` | Full app/shared/native regression and QA AOT build matrix, without deployment. |
| `.github/workflows/tv-ui-checks.yml` | Pin approved TV SDK after actual unpinned-stable scheduler failure. |
| `tools/ci/check_release_candidate.py` | Verify protected source blobs, regression retention, Roman identity and Connect exclusions. |
| `docs/release/PHONE-TV-RC-20261117.md` | Release audit/provenance evidence; no runtime behavior. |
| `docs/release/PHONE-TV-RC-20261117-files.json` | Release audit/provenance evidence; no runtime behavior. |
| `docs/feature-tree/2026-11-17-phone-tv-release-candidate.json` | Release audit/provenance evidence; no runtime behavior. |

| `flutter code 2/test/subscription_navigation_test.dart` | Added regression coverage for navigation spinner, reset/overlapping requests and completion after disposal. |
