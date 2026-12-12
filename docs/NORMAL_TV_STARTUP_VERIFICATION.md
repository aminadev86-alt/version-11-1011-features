# Normal TV startup and verification — source correction, 19 October 2026

Owner direction: Luna is invisible backend intelligence, controlled by admin. Existing TV startup/login/browsing/playback must work normally without it. No user-facing Luna login, label, branding or activation prompt.

Owner authorized an APK build on 20 October with Java 17 enforced. Source branch: fix/invisible-luna-normal-startup-20261019. Build success and artifact identity must be verified in Actions; physical-device results remain pending. No server deployment is included.

## Source changes

- Always start through the existing Splash/Home path, including the test package.
- Remove the separate Luna gateway and its obsolete login-screen tests.
- Without a verified optional bearer session, use the existing shelf/search/player paths. No fabricated account or token; existing subscription/rental checks remain in their existing details/entry routes.
- Keep existing account/session cache separation; no test-only expired-Luna cache namespace.
- Replace service errors and the test launcher label with ordinary Enjogerere language.
- Existing API host, Java17 configuration, player engine and production backend remain unchanged.

Admin activation and any future automatic authenticated session exchange need a separately reviewed backend flow. This patch does not create one or grant new entitlements. Do not downgrade a rejected authenticated player offer into a legacy stream.

## Test checklist (NOT RUN on this source revision)

| Check | Where / action | Expected result |
|---|---|---|
| Startup | Force close/reopen TV app | Existing splash then normal home; no extra login. |
| Optional service absent | Use a device without an optional bearer session | Shelves/search use existing API and function normally. |
| Existing login | Open Account and use existing login/activation | Existing account flow and identity remain correct. |
| D-pad | Home shelves, search, details, Back | Focus visible; returns to selected tile; no trapped focus. |
| Access guard | Try subscribed/rented and denied titles with designated accounts | Existing rules still apply; no new free access. |
| Playback | MP4/MKV/HLS, pause/seek/scaling, 20 episode changes | Existing controls work; no overlapping decoder allocation. Device measurements pending. |
| No branding | Inspect launcher, home, settings, errors and account screens | No Luna/AI branding or activation prompts. |
| Optional authenticated rejection | Simulate revoked/denied offer in adapter tests | No fallback to an unauthorized stream. |
| Relaunch | Sign out/relaunch and switch accounts | No previous account's private cached items or session. |

Record build SHA, device/model/RAM/OS, scenario, expected/observed outcome, PASS/FAIL and screenshot/time. A source review is not an installed-APK or device result.

## Current installed APK

The previously distributed 4ed2619 test APK contains a local gateway. Server API settings cannot replace that compiled startup widget. Replace the old test package with the new verified artifact from this build before testing the correction. Updating the server cannot alter the old compiled gateway.
