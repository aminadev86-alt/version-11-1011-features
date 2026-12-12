# Designed title artwork and TV OTA — draft, build hold

Owner30October corrections: the generic name composited onto every poster was not intended. Use the original title's designed lettering as logo artwork. Two inputs are combined with the pending live-progress change for one later test. Do not build, install, publish an update feed, or deploy artwork changes until the owner releases the hold.

Reference inspected: https://github.com/ahXN00/OwnTV, StageTitleArt.kt and VodStage.kt. StageTitleArt loads a supplied TMDB logo with fit scaling and preserves colours on dark backgrounds. VodHero supplies logoUrl; its text fallback is omitted here because the owner forbids plain content titles. This is an independent implementation, not copied OwnTV code.

Artwork draft:
- Original poster/landscape images remain unchanged. No new bitmap is made from a typed name.
- Discard legacy generated title-artwork and tv-poster URLs from cached metadata.
- Resolve /api/designed-title/{kind}/{id}.png. Uploaded title artwork wins. For movies/series, use only the existing saved tmdb_id to select a PNG logo through TMDB images; no name-based identity guesses. The existing server TMDB_API_Key() stays server-side.
- Cache authentic image bytes. If no designed asset exists,404 and collapse title artwork including its empty space. Channels/categories/languages use uploaded artwork.
- Backend source under tools/tv/backend-designed-artwork is NOT DEPLOYED. Snapshot both actual sites and append the route body safely to their own current routes. Do not restore the held visual bundle or overwrite the deployed live-progress fixes.

OTA draft:
- Settings → Device and support → Check for updates. A startup check fetches metadata, not an APK. Downloads and Android installation require owner action.
- Private GitHub source stays private. No GitHub token is embedded. A release operator uses existing gh/keychain and enjogerere-ops to prepare an independently verified successful GitHub profile artifact, then explicitly publish only the APK and metadata to the public static artifact feed.
- Feed: https://roman.enjogerere.com/tv-updates/tvpreview.json (not published yet). APKs live beneath /tv-updates/tvpreview/. No cross-host redirect downloads.
- Client checks package/channel, increasing version, minimum SDK, bytes, SHA256 and source revision. Native code rechecks private path, SHA256, archive package/version/SDK and exact installed signer before opening Android's installer. It cannot silently install.
- Only sideload TV preview builds enable TV_OTA_ENABLED and request REQUEST_INSTALL_PACKAGES. Play-managed installations retain Play update authority; the base Play manifest does not request installer permission. This does not establish production signing compatibility.
- Workflow source draft assigns1008+GITHUB_RUN_NUMBER as monotonically increasing preview versionCode. No workflow was dispatched for these changes.
- Publication command, only after combined validation and release approval: python3 tools/tv/publish_ota_update.py --run RUN_ID --notes "Release notes". This prepares local metadata; --publish explicitly publishes it after checking prior feed version. It does not compile an APK. Never publish the cancelled progress runs.
- First updater-enabled APK needs one normal installation. Future newer signed builds can then be delivered OTA with Android confirmation.

Deferred combined verification: live progress without Back, true designed artwork/no duplicate generic lettering/no blank logo spacer, invalid update metadata rejected, wrong package/signer/downgrade rejected, installer permission flow, interrupted/corrupt download, and official successful artifact feed. Tests are drafted but have not run under this hold. Real OTA upgrade acceptance necessarily occurs when a subsequent newer signed release exists; don't claim it from unit tests or an empty feed.

References:
- https://github.com/ahXN00/OwnTV/blob/main/app/src/main/java/tv/own/owntv/ui/stage/StageTitleArt.kt
- https://github.com/ahXN00/OwnTV/blob/main/app/src/main/java/tv/own/owntv/features/shell/components/VodStage.kt
- https://developer.themoviedb.org/reference/tv-series-images
- https://developer.themoviedb.org/docs/image-basics
- https://developer.android.com/reference/android/content/pm/PackageManager#canRequestPackageInstalls()
- https://developer.android.com/reference/android/content/pm/PackageInstaller
