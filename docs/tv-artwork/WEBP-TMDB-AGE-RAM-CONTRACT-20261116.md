# Enjogerere — TV metadata and WebP delivery contract (16 November 2026)

**Status:** TV client implementation committed on fix/tv-home-ott-20261112. Production metadata population and all-WebP server asset conversion **not deployed or verified**. Owner's build hold remains active; do not trigger CI/APKs, merge, or live deployment as a side effect of this file.

## Presentation
1. TV episodes: one keyboard/remote-accessible season dropdown, retaining exact season IDs, episode ordering, season switching, and focus return.
2. Every content-focused hero and details screen presents **Age {certification or NR}** and **TMDB {vote_average or —}/10**. NR means not classified/unavailable; never infer an audience age from adult flag, genre, or film title.
3. Remove use of local avg_rating as a TMDB substitute. Real score requires verified TMDB identity and server-supplied tmdb_rating or tmdb_vote_average, 0 < value <= 10. Do not use client TMDB credentials. This badge is not a playback admission or age-access gate.
4. Poster and hero authentic title images only; no ordinary text captions. Posters display image artwork over a cheap, static lower scrim to keep title logos readable on white/pale content. Part markers remain; do not fabricate lettering or crop an ordinary portrait into a purported transparent logo.
5. TMDB required notice must be displayed in profile/preferences credits. The server must comply with TMDB API branding terms.

## Server metadata work required
- For already verified movie/series TMDB identities, ingest the TMDB **vote_average** to a separately named field, with provenance and last-updated timestamp. No replacement by legacy local-rating fields.
- Movie age classification: use verified regional release-date certification; series: verified country-specific content ratings. Prefer a documented regional policy; if no valid classification exists publish null so client displays **Age NR**. Explicitly provide fields `tmdb_rating`, `age_rating` in all Home/banners/types, search, recommendations, watchlist, details and cache serializers. Keep actual playback/ownership IDs independent.
- Retain customer profile and kids access enforcement independently of presentation metadata. Never infer entitlement from metadata.
- Normalize age/certification tokens on backend with regional context; no assumption that all jurisdictions use the same scale.

## All-WebP artwork ingestion requirement
- **Requirement:** All published image variants used by Phone/TV (portrait, landscape, backdrops, cast portraits, thumbnails and authentic title art) are WebP resources, with transparency retained for logos. Not video streams, subtitles, media-container blobs or vector icons.
- **TMDB supplies source images commonly with JPG/PNG paths**; never change file suffix to `.webp` without actually transcoding and checking the bytes.
- Convert only once at server ingress/publication using memory-efficient, bounded image tooling (prefer libvips / equivalent), quality chosen by artwork type (photographic ≈80–85; lossless alpha for transparent logos), preserve originals securely as immutable sources, write temp plus atomic rename, store verified MIME `image/webp`, width, height, hash, immutable cache key. No per-request/on-device transcoding, no repeated recompression, no unbounded scans or speculative downloads.
- Verify orientation and image identity first. Keep original landscape/portrait pair and authentic transparent logo for each confirmed title/variant. Avoid title compositing to PNG then recompressing.
- Server should return explicit HTTPS `title_logo_webp_url`, `landscape_webp`, `thumbnail_webp`, `poster_webp_url`, `cast_webp_url` as appropriate. The current TV metadata parser **prefers actual validated WebP title and landscape URLs** when supplied; fallback original assets remain during migration to avoid missing pictures. Finish backend migration before enforcing hard WebP rejection.
- Validate content MIME and file signature, 404 handling, alpha, dimensions, visual quality, and cache-control/ETags on test titles and low-RAM physical TV before enabling globally.

## Existing TV resource envelope — preserve
- Flutter decoded image cache: 30 MiB / 50 objects (lib/main.dart).
- Persisted artwork LRU budget: 128 MiB; first-view startup pin budget 24 MiB/24 keys.
- Startup warming: at most 2 concurrent workers; total speculative image preloader 1 decode at a time; max 4 queued images per owner.
- Disk/HTTP transport: response limit 8 MiB, deadline 12 s; no retry storms. Prefer first viewport, lazy decode and viewport-sized ResizeImage keys; cancel obsolete generations and app lifecycle work.
- A static GPU gradient is used behind poster logos, with no added image/network fetch, blur or new decoded bitmap. Avoid heavier animated masks and duplicate ImageProviders.

## Required release gate
After owner lifts build hold: TV/phone analysis and all regressions incl. age/TMDB/WebP selection, dropdown D-pad/OK/Back and season change, visual card/goldens, URL/MIME checks against Roman, low-RAM physical APK. No main merge or live deployment until verified. Document remaining non-WebP items as blockers rather than claiming compliance.
