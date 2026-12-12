# Disk-first TV artwork

Owner priority: artwork is part of the first visible screen, not decoration fetched after navigation. This pass is scoped to artwork readiness. Other physical-test navigation/sidebar/Search/dialog/login/player corrections remain tracked separately; their unverified in-progress patch is preserved in parent output/tv-fixed-anchor-work.

The verified starting APK is df93385afe228d898a80deca752eaedb9d5778be, workflow40643515897, artifact12797047753, debug ARM32/ARM64 com.enjogerere.app.tvpreview1.0.3/1008. SHA2567b5b2b340c0888836f75c446ba069da4dd65bdc905fc440805a5533f5d6b7bd2; certificate2a8dcc6453514793bb5d7845faa966ee1ec11f3f7979b458b7c8a8d19875ef77. Checkout055a2bd includes it; intervening changes are documentation only. See BUILD-BASELINE.md.

## Delivery contract

- Home restores saved menu data and begins cached catalogue hydration before waiting for menu-network refresh. Remote menu refresh preserves the selected destination by ID.
- Cached banners and shelves are published before pending network responses. They stay visible during refresh/offline failure. Invalid remote banner responses do not overwrite a good stored snapshot.
- Catalogue keys include account, Kids audience and device scope. Late responses from another scope are discarded. This v2 metadata namespace intentionally avoids adopting old cache entries that were not Kids-scoped; the first successful load seeds it.
- Artwork uses a single managed CacheManager under application support storage, rather than temporary storage. Existing default-cache images migrate opportunistically on access. Android Clear Data/uninstall and explicit Clear cache intentionally remove them; background downloads before first launch are not promised.
- The compressed disk target is128MiB; the most recent startup set may protect up to24MiB/24 files. Byte-budget eviction removes old unprotected files. First hero/title artwork and first two content shelves (six titles each) receive disk-only warming with two workers. New generations discard queued obsolete warm work. Normal fetch concurrency is three; downloads have bounded response size and timeouts.
- Decoding remains size-bucketed at320×180/640×360/1280×720 for landscapes. Only visible/nearby images are decoded. Existing30MiB/50-entry ImageCache limit remains; it is not a total app RAM cap.
- Clear cache clears both the managed artwork collection and the previous default cache, plus decoded image memory. It does not delete credentials, catalogue metadata, search history or playback progress.

## Evidence required

GitHub-only analysis/tests/builds. Meaningful tests cover published cached titles while the network is held, failed refresh preserving the snapshot, late-account response rejection, disk reuse across manager restart while offline, startup pin protection under byte eviction and explicit cache clearing. Physical acceptance: cold launch after one successful population, offline relaunch, return from Details/player, rapid navigation, storage pressure and TV frame-time/RAM observation. First install, explicit clearing and genuinely new artwork require a network fetch and must not be described as pre-existing on disk.

No claim of resized CDN renditions: existing URLs are reused and decoded smaller; compressed source files can still be larger than ideal. Dedicated backend thumbnail/hero renditions, server artwork revisions and physical performance instrumentation remain follow-up work.


## Verified CI candidate

Exact app source7d8ba062cb0d66ff998385ce3c22c97231e4bbdc passed tv-search-preview.yml40664233103, artifact12806520895. Playback/native workflow40664240966 also passed:119 TV regressions passed, one actual PHP producer-fixture test skipped; native plugin compile succeeded. The six artwork tests include offline restart, protected eviction, bounded warm list, latest-generation worker concurrency, trickling-response absolute deadline, and clear-during-warm-up. Two snapshot tests verify pending-network publication and stale-account rejection. Settings remote dialog traversal/cancel/return passed.

Actual Home/Details/Settings fixture captures were reviewed. They preserve the existing visual layout; they do not establish physical first-poster timing, device RAM or frame-time improvements. Independent downloaded APK identity and checksum are recorded in parent output/tv-disk-first/VERIFICATION.json and DELIVERY.md once checked. No backend deployment or production release is claimed.

The earlier command-dispatch usage-limit interruption was resolved when access returned; the final source is pushed and verified. Other physical-report corrections remain in progress, not silently included as completed.
