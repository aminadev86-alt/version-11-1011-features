# Enjogerere TV — Physical field surgical batch (16 Nov 2026)

**Owner requirements:** Authentic artistic title images on cards and hero; no ordinary title captions or overlays. Keep section headings, explicit part badges, episode numbering, meaningful episode title/description, and existing playback/remote navigation. **Build hold is active.**

## Changes committed on fix/tv-home-ott-20261112 — untested
- Episode UI: natural-height real title/description, exact 10px vertical spacing before posters, no catalogue-style reserved hero gap. Episode numbering, season selector, video IDs and focus unchanged. Added spacing regression.
- Home: in-progress catalogue loading message/spinner instead of empty text; retain last valid artwork during loading only, then allow real error/retry state. This is not a server/API fix.
- Hero: stronger local dark gradient behind text, leaving the right artwork clear.
- Profile/preferences: larger readable text, avatar, and TV-width columns; preserve remote controls.
- Search: exclude duplicate API records only when both content type and ID match, preserving separate VJ/part versions that may share artwork. Added unit regression.
- More Like This: do not recommend the selected ID/type; retain distinct content IDs.

## Previously implemented and retained
- Artistic image-only poster logos restored; ordinary poster text captions disabled; authentic artistic hero logos only.
- Meaningful episode titles/description, episode number overlay, split-part marks, separated VJ identity.
- Cast image/focus improvements, navigation, player fallback and Roman catalogue configuration.

## Not verified — pending separate environment access or physical test
1. Roman production designed-title service and aligned uploaded/TMDB artwork. Backend production deployment not confirmed.
2. Missing actor photos: check API image fields and availability; never manufacture portraits.
3. Initial blue/blank catalogue state: actual device logs and response must establish root cause; UI fallback is only partial mitigation.
4. Same-looking Search posters for different IDs: exact duplicates filtered; legitimate variants preserved.
5. Physical low-RAM TV verification of shelf clipping, sidebar/back behavior, focus and playback controls.
6. CI analysis/regressions/goldens and AOT physical-test APK for this batch NOT executed; build hold remains active.

No app merge, phone edit, workflow trigger, live backend/database change or new APK in this batch.
