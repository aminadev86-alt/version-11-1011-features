# TV UX repair — 20 October 2026

Scope: the isolated `design/tv-cinematic-review-20261019` branch in Tukei1/TV-and-Phone. Baseline: `4a363e34f0d5c1c72a756e10647bc8b3d1a77094`. Cinematic reference remains romano `tv-cinematic-home-20261009` at `471d8f81ea5119f0d059819bd16cd1997491d0cb`.

## Verified causes and changes

| Report | Evidence in baseline | Repair |
|---|---|---|
| VJ tags / blue Play | `Utils.buildVJTAG`, `TvContentBadges`, Movie/Show action UI | Remove decorative VJ tags; retain content data/credits. White primary action, restrained glass secondary surfaces. |
| Details residue | Sliding routes expose Details while native video surfaces initialize; competing preview ownership | Opaque, zero-duration player route; black handoff frame; await preview release before player entry. |
| Artwork blocks remote | Movie, Show and Episode callbacks disabled until image caching completes | Decouple activation from art. Shared decoded cache keys, bounded neighbor preloading, fixed static loading/error placeholders. |
| Wasted related/cast area | Separate full pages contained a short single horizontal row | Full-height lazy grids, scrolling focus reveal and returning selection. |
| Modal traps | Cupertino action sheets, parent-control Back failed to pop, covered screens processed keys | Shared remote choices/Back handling, focusable Login keypad/country/Continue, covered-route guards and repeat-safe OK. Picture sliders use Left/Right for adjustment and Up/Down for traversal; OK advances. |
| Sections route incorrectly | Controller index changed before replacing menu; concurrent catalogue loads published stale responses | Publish menu first; version requests; load hero/shelves concurrently; close rail immediately; permit existing public catalogue browsing in guest sections. |

Sections on the signed-out Home are intentional catalogue discovery. They do not belong inside the Login form. The actual Login route contains only account sign-in controls and Back. Guest discovery does not grant playback authorization.

## Preview contract (additive, TV only)

Use only the existing backend `trailer_url` / `trailer_type` fields. No generated content, new login or new required endpoint. HTTPS direct video/HLS trailers are eligible; embedded YouTube/Vimeo sources use the existing explicit trailer action. One decoder at a time, muted, no loop, 1.2-second stable-focus dwell, 450ms fade after readiness, 30-second cap. Cancelling a stalled initialization must not wait for it to finish. Route coverage, app backgrounding, source changes and player entry release ownership. Poster remains the fallback when a preview cannot play.

Previews default off until device capability is known, remain off on low-RAM devices or with reduced motion, and can be disabled in existing Settings. The optional general-setting key `tv_preview_autoplay=0` disables previews; omission preserves local/device policy. Backend worker affected only if this optional kill switch is used. OS data-saver detection is not implemented; use the explicit setting during metered-network testing.

Speculative image work is bounded to one decode, four queued neighbors per owner and four owners; input never waits for this queue. Existing CachedNetworkImage disk cache and Flutter decoded-image cache remain authoritative. Preload listeners release their ImageInfo references.

## Google guidance versus design decisions

Official Android TV requirements/guidance: landscape TV support, visible and unambiguous focus, every visible control reachable by D-pad, predictable Back navigation and sufficient sofa-distance readability. Reviewed on 20 October 2026:
- https://developer.android.com/docs/quality-guidelines/tv-app-quality
- https://developer.android.com/training/tv/get-started/navigation
- https://developer.android.com/design/ui/tv/guides/styles/focus-system

Our design choices: Enjogerere cyan focus outlines, white primary Play, dark translucent panels, blur confined to small navigation/dialog surfaces, fixed geometry instead of resizing neighboring content, and two-panel TV Login. Glassmorphism is not a Google requirement.

## Validation and limits

Final [CI run 39374627395](https://github.com/Tukei1/TV-and-Phone/actions/runs/39374627395), APK source `2d743a03b9c4064584906ffd34ea8fd75d162dc2`: both jobs passed; **53 tests passed in 29 seconds**, analyzer zero errors with 138 advisory findings remaining, **Java 17.0.20.1** enforced. Reviewed 24 actual Flutter PNG captures (synthetic artwork/backend fixtures). These tests do not establish real API login, purchase success, native decoder output or hardware frame-time results.

Downloaded APK independently rechecked: separate `com.enjogerere.app.tvpreview` identity, TV launcher, landscape, ARM32/ARM64 only, bundled fonts/license. CI apksigner verification passed (v2). APK SHA-256: `cccc1708facfcdcb4ba5ae813c09a8bb8fbe583a803e67f73c95f3545989f4bb`. Signing certificate SHA-256: `ea54f46c6ef6fba99bd6808875e30f38b68eaed72c06181cb9eb01032506d18a`. Preview signing identity is explicitly provisioned and cached outside the default AGP location. This is an isolated debug preview for device acceptance, not production release approval. An initial packaging check rejected an unwanted x86 library; the successful rebuild excludes x86 libraries before signing while retaining the strict ARM-only verifier.

| Risk / defect | Owner | Severity | Status |
|---|---|---|---|
| Native Details→Player compositor behavior / streaming preview on actual TVs | Playback + UI / device tester | High | Device verification required; widget handoff and ownership tests cover software boundary only. |
| Physical low-end TV repeat-input latency, decoder/memory pressure and prolonged episodes | Playback + UI / device tester | High | Profile-mode measurements pending; do not claim 60fps from debug APK or desktop tests. |
| Live account / OTP / TV-code activation, entitlement and rental checks | Backend + integration | High | Original policy/callbacks preserved; authenticated device end-to-end verification pending. |
| UI captures regenerated in CI rather than compared to a committed approved PNG baseline | Integration | Medium | Geometry/key assertions and manual capture review available; strict golden drift gate remains open. |
| Preview Firebase SMS registration | Backend / Firebase owner | High | Preview uses a distinct package/signing certificate. Confirm Firebase registration and live SMS flow; build-time Google Services checking is disabled for the existing preview configuration. TV-code activation uses the existing account backend. |
| Existing OTP debug logging contains authentication/phone values (`lib/pages/otpverify.dart`) | Backend + integration | High | Remove/redact before a production merge/release; this UI preview does not constitute a completed privacy review. |
| Third-party payment/web/embedded video surfaces | Integration + device tester | Medium | App-owned dialogs repaired; third-party remote behavior requires device verification. |
| Preview signing key changes once from previously uncached APK | Integration | Low | Remove old TV Preview once if update signature conflicts. Never remove the normal app. Future identity uses the provisioned cache, subject to cache retention. |

## Device acceptance run

1. Install TV Preview beside the normal app. Start signed out. Open Movies/other backend sections and return Home. Login has no catalogue sections; Back returns to origin.
2. Use only arrows, OK and Back. Enter country/number, activate Continue, return from OTP; test TV activation and refresh. Verify normal subscription/rental restrictions.
3. Hold Right on cold shelves, reverse quickly, scroll into pagination and select before art is loaded. Focus remains visible and activation works. Return from Details to the same title/offset.
4. On a supported non-low-RAM device, hold focus at a title with a direct HTTPS trailer. Preview should start muted after the dwell, fade in, stop on leaving/backgrounding and never overlap full playback. Repeat with Settings previews off and reduced motion.
5. Play authorized MP4/MKV/HLS, including preview-initialization stalled by a weak connection. No old Details pixels around the player. Back should restore the title; test repeated episodes and next-season dialog.
6. In More like this/Cast, cross rows, reach the bottom, open a title/person and return. Test large text and 540p/720p/1080p output.
7. Open every app-owned option: quality, audio, subtitles, picture modes/sliders, continue-watching removal, parental controls, logout, exit and update. Reach every option; choose one; close with Back and explicit Close/Done. A forced update permits Update or Exit only.
8. Repeat on low-end TV, mid-range TV and phone smoke test; measure profile-mode frame times, cold start, first video frame, long-session memory, cache hit/decode behavior and metered/lossy-network usage. Attach actual numbers, logs and device identifiers before release approval.
