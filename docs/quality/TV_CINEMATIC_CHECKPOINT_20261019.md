# TV cinematic design checkpoint — 2026-10-19

Status: source audit complete; visual verification pending. This is not release approval.

## Pinned source
- App base: Tukei1/TV-and-Phone, fix/invisible-luna-normal-startup-20261019, 3fe3af13f2330cf0c19173b158290801255d0ebd.
- Required reference: aminadev86-alt/romano, tv-cinematic-home-20261009, 471d8f81ea5119f0d059819bd16cd1997491d0cb. Branch head independently re-read on 2026-10-19.
- Worker heads: UI 422697e6a13d4296d988f6a386a6724b9e9d030f; playback 2213616206b033b422fc66cf0cd3eee50c439691; backend 8215ffe98f85b9d11e4d837f3a7d9c2a4dae1f67; quality 9d03f036648cc25c003d88931f059f3d831d92ce.
- Main remains 7a7b60ec9755fe8415340afb6ff88e2334fb8a9a. None of these branches is implicitly merged.

## Verified mismatch
Both source comparisons concern enjogeleletv/lib/pages/tvhome.dart.
| App base | Reference | Consequence |
| --- | --- | --- |
| BoxFit.fill hero | BoxFit.cover | Artwork proportions distorted in app |
| First shelf at 74% viewport height | First shelf at 56% when authenticated | Large gap and cropped discovery row |
| Automatic 10-second carousel | autoPlay:false | Scene changes independently of remote focus |
| Guest sees normal shelf stack | Separate guest hero-only state | Required signed-out cinematic identity lost |
These are source findings, not measurements of an installed APK.

## Direction
Preserve the reference: full-bleed proportion-preserving artwork; readable left-hand title, concise metadata and description; primary action; shelves integrated with the scene for signed-in browsing; guest hero without authenticated shelf remnants. Keep the artwork subject toward the open right side. Use the existing Enjogerere palette and tokens; don't introduce another brand.
Use 960x540 logical composition as a design reference, responsive to the actual Flutter surface. Important controls stay within approximately 5% safe inset. Allow full-bleed backgrounds.
The reference's .56 shelf position is an initial parity target, not a hard-coded size for every screen or text scale. Keep image subjects and text legible at 720p/1080p and enlarged text.
No hero video preview is introduced: it requires a separate decoder, memory and playback ownership decision.

## Focus model
- Left/right selects inside a shelf; at its first item Left enters navigation.
- Navigation expands as an overlay, so content does not resize. Right restores the originating item.
- Up/down remembers a selection per stable shelf ID, clamps only when necessary, skips empty/unknown rows, and brings focus completely into view.
- Details return restores content ID, shelf ID and scroll offset, even after pagination.
- Hero actions have distinct semantic focus targets. OK follows the existing detail/playback authorization flow.
- Back closes a dialog, collapses expanded navigation, or returns from a route before root exit handling.
- Support key-down and key-repeat with bounded transitions, request deduplication, and no focus requests during build.
- Focus uses reserved paint space and transform/border emphasis; neighbouring card bounds never move.
- Background image updates settle after brief focus dwell; rapid navigation must not queue stale artwork loads.
- Dialog focus is contained and restored on dismissal.

## Scope and coordination
This branch is isolated from worker branches. Proposed implementation ownership: TVHome, TV shelf/focus components, TV-only layout tokens and tests. Do not replace provider/API contracts, startup, login, subscriptions, rentals, player engine or phone UI.
Shared files (homeprovider.dart, sectiondataprovider.dart, utils.dart, models, PlayerVideo) require a fresh diff check and a specific integration note before editing. Carry existing startup/API/playback fixes forward from the pinned app base. Backend shelf order and visibility remain authoritative.
Preserve contracts from quality branch as review constraints; changing schemas requires separate versioned review.
Luna remains invisible and optional. Do not copy reference service/preview code wholesale.

## Google guidance versus product decisions
Quality requirements: landscape, complete remote operation, visible usable focus, correct Back behaviour and overscan-safe controls.
Design guidance: distance-readable text, immersive layouts and aspect-preserving background artwork.
Enjogerere decisions: reference guest/signed-in composition, .56 initial rail alignment, overlay navigation, focus dwell and restrained motion. Google does not prescribe these exact values or this visual identity.
Sources:
- https://developer.android.com/docs/quality-guidelines/tv-app-quality
- https://developer.android.com/training/tv/playback/compose/layouts
- https://developer.android.com/design/ui/tv/guides/components/immersive-list
- https://developer.android.com/design/ui/tv/guides/styles/layouts

## Verification before another APK
1. Actual Flutter renders of guest, signed-in hero, focused shelves, expanded navigation, details return, empty/error and dialog states; record viewport, fixture provenance and source SHA. Clearly distinguish rendered fixtures from hardware captures and design drawings.
2. Assert remote traversal, repeat input, stable bounds, restored selection/offset, empty rows and pagination. Existing TV UI and playback tests remain green.
3. Offline optional intelligence must leave normal app entry/browsing intact. Login, subscription/rental and authorization flows remain governed by existing backend.
4. TV device verification: low-end profile-mode frame timings, startup/first-frame, memory over episode changes, image/cache/network measurements; mid-range TV and phone regression. No measurements claimed until collected.
5. Any APK packaging uses Java 17 explicitly and records version/source/checksum. No APK workflow is requested by this checkpoint.

## Open risks
- No real TV is attached to this environment; hardware usability/performance remains unverified.
- Required reference source is pinned; the exact installed reference APK revision has not been verified.
- Existing broad API/backend migration gates remain open.
- Focus controller currently consumes non-KeyDown events, requests focus during build, and details return resets section scroll. These require targeted TV changes and tests.
- Locale assets currently list en/ar/hi, not the requested complete English/Luganda/Swahili set. Translation completeness needs its own owner; do not invent translations.
