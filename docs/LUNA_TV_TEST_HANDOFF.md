# Luna TV test integration

Owner request: finish the API/client integration and produce a TV test APK;
physical TV testing is performed by the owner afterwards.

## Integration boundary

This branch inherits UI PR #1 and Playback PR #4 at `2213616` and adds an
authenticated adapter for Backend PR #3 at `8215ffe`. It does not overwrite any
builder branch or merge the Laravel upgrade into production. The quality lead's
open production/release findings are not closed by this test artifact.

The side-by-side debug package is `com.enjogerere.app.lunatest`, named
**Enjogerere Luna Test**. It uses the real TV UI and shared player, not the isolated
plugin probe APK. It starts at Luna email/password sign-in; no credentials are
embedded. Server base: `https://admin.enjogerere.com/api/luna/v1/`. A staging build
can override `LUNA_API_BASE` at build time; it must be HTTPS and end in `/`.

Bearer sessions live in device secure storage, separately from legacy client
preferences. Requests carry no legacy Api-Token/user_id/device_id identity claims,
do not follow redirects, and use bounded timeouts. Concurrent 401 responses share
one refresh operation. Logout deletes local session state before revocation.
Catalogue caches are scoped to the Luna session's issued device ID. Test builds
never downgrade Luna search/layout/player failures to legacy authorization.

Layout maps ordered shelves/items into the existing TV models, with per-item
movie/show routing. Search consumes the actual SearchModel response. Existing
legacy details, banners, account menus and Continue Watching remain in use. This
is a deliberately hybrid migration: it is not a full removal of legacy APIs.

Each online PlayerVideo route requests a fresh numeric Luna player offer before
decoder allocation. It checks content/episode identity, expiry, HTTPS sources,
and device/data-saver caps. Refresh resolves the same content again. Successor
episodes resolve their own offer and do not inherit the previous title policy.
TV episode replacements explicitly await the old engine's disposal. Other
navigation/lifecycle paths and real native decoder behavior still require the
Playback owner's review and physical tests.

Global subtitle/quality lists are replaced by the authorized offer's renditions;
legacy resume remains authoritative until its migration is agreed. Diagnostic
execution, telemetry uploads and phone remote control remain disabled. Match
badges are verified-data-only and rendering is capped at two labels. Current
backend search is lexical; natural-language inference and lore/commentary are
not fabricated by this integration.

## API and test evidence

The workflow checks out the pinned backend independently, installs its locked
dependencies using the reviewed no-scripts bootstrap, and executes real Laravel
HTTP handlers against a synthetic SQLite catalogue. Actual Layout, Search,
Player and unauthorized Error JSON are exported and passed into the real Dart
models/adapters. This checks transport compatibility, not live data, full legacy
admin compatibility, MySQL/Redis operation or production capacity.

Client tests exercise HTTPS-only bases, bearer isolation, secure persistence
without passwords, identity changes, concurrent refresh, safe errors, mixed
shelf routing and numeric player offers. Existing UI/player tests remain in CI.
The build records source SHA, APK SHA-256 and package identity. No device run is
claimed by a successful compile.

## Deployment gate

During integration, the live `/api/luna/v1/bootstrap` returned **HTTP 404**. No
server terminal/deployment tool was available. The API code is prepared in PR #3;
the APK cannot authenticate to Luna until that API is deployed and enabled.
The client reports this explicitly. No server credentials or payment records
were accessed or changed.

Backend owner: follow `docs/BACKEND_RUNBOOK.md` on the backend branch. Validate
the Laravel upgrade and real schema on staging, deploy the additive module,
generate visible catalogue image variants, then verify authorized login,
layout/search, rental/subscription player access and revocation. Do not run
`migrate:fresh`, replace the live database, or treat test fixtures as production
data. Keep remediation paused. The existing APK endpoint is already configured;
deploying that endpoint does not require another APK solely to change its URL.

## Owner TV checks after API deployment

1. Install **Enjogerere Luna Test** alongside the existing app; use a designated
   test account. Confirm login, relaunch/refresh and logout.
2. Browse/search with D-pad, open movie/show details and return. Check mixed
   shelves, blank artwork fallback and two-label badge bounds.
3. Play representative MP4, MKV and HLS sources; exercise scaling, audio,
   subtitles, seek, data saver, episode switching and the season prompt.
4. Test denied/expired access, connection loss, Back, background and repeated
   episode taps. Record device model/RAM/OS plus the build SHA and any symptom.

No Play Store upload, production rollout, full natural-language engine, live
API success or physical-TV validation is implied by this handoff.
