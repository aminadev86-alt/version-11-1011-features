# Combined physical candidate — owner authorised 30 October 2026

Baseline source ddf171c; one combined GitHub profile build authorised after these corrections. No local APK compilation. Preserve TV Preview package, preview signer and ARM32/ARM64 AOT; production package untouched.

- Card overlays: one tag, focused card only; no automatic VJ/Series. Default rating in gold. Admin scopes default → screen → section → content, with specific rules replacing broader ones. Four corners, bounded insets and font size; disable/custom/rating/quality/language.
- Profile includes account editing, playback preferences, cache and OTA checks. Separate Settings side-menu entry and top branding removed. Device/support and Studio code preview UI/API/timer removed; trailer autoplay remains a distinct feature.
- Home Back no longer loops into sidebar. Exit confirmation deduplicated. Sidebar has deeper lateral shadow. Continue Watching's Remove/remote Options hero decoration removed; contextual removal remains available.
- Previous combined drafts include designed title logos, OTA bootstrap, general live progress and remote focus fixes. Back/dispose progress flush remains disabled pending owner's global-sync acceptance.

Release gate: GitHub client tests/analyzer, shared/native playback checks, APK source/package/signer/version/AOT verification, then physical navigation/exit/tag/sidebar/playback/progress tests. No 100% functional or RAM claim from source review.
