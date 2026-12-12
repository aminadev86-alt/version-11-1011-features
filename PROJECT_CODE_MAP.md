# Enjogerere TV + Phone: Codebase Map

> Current primary repository: Tukei1/Improved_code. The original review below is
> historical. See docs/quality/REMEDIATION_STATUS.md for current changes and gates.
> The current task is authorized for direct main commits without a PR. Preserve
> TV/phone ownership boundaries and build APKs through GitHub Actions.


**Purpose:** Working map for assigning separate completion tasks to focused workers. This is documentation only; no app source code has been changed.
**Repository:** [Tukei1/TV-and-Phone](https://github.com/Tukei1/TV-and-Phone)
**Branch reviewed:** `main`
**Reviewed HEAD:** `c43e1a3cafefd71a42d54b79c20efabb535a8457`
**Review date:** 2026-10-18
**Project boundary:** This is the newly connected TV/phone repository. Treat it as a separate project from `aminadev86-alt/romano`; do not copy assumptions, branches, or changes across without an explicit comparison task.

## Repository layout

The repository currently has two Flutter application roots:

| App | Flutter root | Main code location | Scope |
|---|---|---|---|
| Android TV | `enjogeleletv/` | `enjogeleletv/lib/` | TV-focused Flutter app, remote/D-pad UI, TV pages and video player |
| Phone app (also includes web code) | `flutter code 2/` | `flutter code 2/lib/` | Mobile app plus web-specific pages/widgets and shared APIs |

The TV Dart tree has 105 Dart files; the phone/web tree has 192. Shared-looking model and utility files are duplicated, not a shared Dart package. A change in one app does not automatically change the other.

The repository `Tukei1/EnjogerereTV-and-PHONe` is currently empty. Use the populated `Tukei1/TV-and-Phone` repository as the analysis and task baseline unless the owner explicitly changes that direction.

## Architecture by responsibility

### Android TV: `enjogeleletv/lib/`

- **Entry point and global wiring — `main.dart`:** Firebase and locale startup; Hive initialization; Provider registration; Android TV immersive/lean-back system UI. It sets Flutter’s global decoded-image cache to **30 MiB and 50 entries**.
- **UI/navigation — `pages/`, `widget/`:** home and section browsing, details, channel pages, shorts, watchlist, search, profile, settings, activation, D-pad focus, side menu and landscape lists.
- **Playback — `players/player_video.dart`, `players/player_vimeo.dart`, `players/player_youtube.dart`:** video playback, resume position, subtitles/quality, errors/retries and TV controls. TV player source uses Flutter `video_player` / platform ExoPlayer path.
- **State and content flow — `provider/`:** one ChangeNotifier per feature/data flow (home, sections, detail, episodes, player, profile, payment, subscription, etc.).
- **API and models — `webservice/`, `model/`:** Dio/API service and response models.
- **Images and persistence — `widget/mynetworkimg.dart`, `utils/hive_service.dart`, `utils/sharedpre.dart`:** bounded image decode dimensions in the TV image widget; local Hive/preferences.
- **Android packaging — `android/`:** launcher and Leanback entry points, native activity and TV manifest configuration.
- **Dependencies — `pubspec.yaml`:** version currently recorded as `1.0.1+1007`; includes `video_player`, Chewie, cached network images, Hive, Firebase and platform integrations.

### Phone/web: `flutter code 2/lib/`

- **Entry point and global wiring — `main.dart`:** Firebase, ads, Hive adapters/service, URL strategy, localization, push background handling, Provider graph and app routing.
- **UI/navigation — `pages/`, `routes/`, `widget/`:** mobile home, detail pages, clips, downloads, profiles, subscriptions, wallet, reviews, remote-TV activation and route configuration.
- **Web-specific experience — `webpages/`, `webwidget/`, `web_js/`:** browser pages, focus/hover behavior, keyboard navigation and JavaScript interop. Keep web-only changes scoped here where possible.
- **Playback — `players/player_video.dart`, detail pages and player helpers:** video player, ads, subtitles, downloads, picture-in-picture/orientation support and player lifecycle/route behavior.
- **State and data — `provider/`, `webservice/`, `model/`:** feature ChangeNotifiers, API service/Dio client and response models.
- **Persistence/downloads — `utils/hive_service.dart`, `model/download_item*.dart`, download providers/pages:** Hive-managed caches/download metadata and offline playback.
- **Images — `widget/mynetworkimg.dart`, `widget/myimage.dart`:** cached network image rendering for mobile; web has a separate network-image path.
- **Notifications — `pushservice/`:** Firebase notification setup and handling.
- **Android packaging — `android/`:** mobile and Leanback launch categories coexist; manifest requests a broad set of permissions that must be reviewed against actual features and Play policy when touching packaging.
- **Dependencies — `pubspec.yaml`:** version currently recorded as `1.0.0+7`; includes `video_player`, HLS web support, cached images, Hive, Firebase, ads, downloads and payment/UI packages.

## High-priority engineering observations

These are source observations and risk areas, not confirmed root causes of a particular customer crash.

1. **Phone image memory is less explicitly bounded than TV image memory.** TV `main.dart` caps Flutter’s decoded-image cache at 30 MiB/50 entries, and its image widget applies decode bounds (up to 1280×720). The phone app’s inspected `main.dart` has no corresponding global image-cache cap. Its `MyNetworkImage` applies decode dimensions when widget dimensions are supplied, but passes null dimensions when size is unspecified/infinite. Audit callers that omit dimensions and detail/home screens that keep many images alive.
2. **The phone content-details screen owns an autoplay trailer controller.** `pages/contentshowdetails.dart` sets up a normal video or YouTube trailer and has route callbacks that dispose/recreate controllers. This can add decoder pressure while browsing. Confirm current admin autoplay settings and test with trailers disabled/enabled before attributing a call-related process death to this path.
3. **Phone player lifecycle needs focused review.** `players/player_video.dart` observes app lifecycle. The inspected lifecycle handler updates premium-device status and pauses/resumes the ad manager; it does not visibly pause the main video controller in those lifecycle branches. Check the complete handler, route observer, PiP behavior, and controller disposal before changing it. An incoming call normally backgrounds/interupts the activity; if Android then kills the process, the user sees a fresh launch. The Oct 15 MTK log proves an LMK kill for that earlier device/log, but does not prove the A16 reports share the same cause.
4. **Backend image resizing can help, but is not itself a cache limit.** Smaller image responses and appropriately sized variants reduce network transfer and decoded bitmap memory. The client still needs bounded decode sizes/cache and lifecycle-safe player disposal. Backend-only resizing cannot guarantee a specific RAM reduction or reserve memory for the decoder.
5. **TV player also has lifecycle-sensitive controller work.** `players/player_video.dart` creates and initializes a controller asynchronously, then attaches/seeks/plays it. It contains mounted checks and disposes failed/unmounted controllers in the inspected initialization path. Review retries, route exit, lifecycle interruptions and disposal together before modifying player behavior.
6. **Build baselines need confirmation before release work.** The two app roots record very different version/build numbers (`1.0.1+1007` vs `1.0.0+7`). Confirm package IDs, signing configuration, Play Console version codes, Firebase files and which artifact corresponds to each live app before building or uploading. This repository HEAD alone does not prove it matches the current Play Store binary.

## Suggested worker boundaries

Assign one owner per area and require each worker to name the exact app root, files, branch/commit, tests, and whether a physical device was used.

| Worker | Owns | Must coordinate on |
|---|---|---|
| **TV UI** | `enjogeleletv/lib/pages/`, TV widgets and focus/navigation | TV route contracts; no player lifecycle edits |
| **TV playback** | `enjogeleletv/lib/players/`, playback handoff from TV details | controller ownership, subtitles/resume, remote controls |
| **Phone UI** | `flutter code 2/lib/pages/`, mobile widgets and routes | avoid changes to player/controller code |
| **Phone playback & lifecycle** | `flutter code 2/lib/players/`, trailer lifecycle in details pages | incoming-call/background/PiP behavior; coordinate with image/memory worker |
| **API/state** | `webservice/`, `provider/`, `model/` within one app root | API contract and duplicated TV/phone implementations |
| **Images & memory** | image widgets, cache setup, heavy image callers in one app at a time | playback worker; measure decoded image sizes and retained widgets |
| **Android build/release** | that app’s `android/`, manifests, Gradle, signing/version | do not edit Dart feature behavior; verify Play identity/version |
| **Verification** | targeted tests, static analysis/build checks and device test plan | report device/model, OS/RAM, build SHA, scenario and result |

**Parallel-work rule:** UI, player, and image-cache workers can collide on the same detail-page files. Assign those files to one worker at a time or have one integration owner review and combine their changes. Keep TV and phone tasks separately scoped unless a task explicitly calls for parity.

## Working rules for future tasks

- Start every task by naming the repository, app root, branch and baseline commit.
- Work in a task branch; do not use Romano as the implicit source of truth.
- Do not claim a fix or A16 reproduction until the relevant build is run on that device.
- For release candidates, verify Play package identity and monotonically increasing version code before producing an AAB.
- Keep this file as the project’s worker handoff map; update it when architecture or the accepted baseline changes.


## TV UI task branch (2026-10-18)

The initial review above describes the baseline. Client UI changes are prepared separately on `tv-ui-stability-20261018`; see [TV UI implementation and validation handoff](docs/TV_UI_IMPLEMENTATION.md). Keep this project separate from Romano. Branch changes are not production deployment or physical-TV validation.

