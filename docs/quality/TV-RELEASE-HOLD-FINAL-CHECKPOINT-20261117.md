# Enjogerere TV — final source checkpoint, 17 Nov 2026

**Branch:** fix/tv-home-ott-20261112
**Build status:** HOLD ACTIVE. **No new APK, no workflow dispatch, no merge to main, no production/staging service mutation.**
**Scope:** Latest owner corrections as captured 16–17 Nov.

## Implemented (GitHub commits, NOT runtime-verified)
1. Smallville episode title/description to poster rail: natural height and 10px padding, preserving meaningful episode title and numbered episode artwork.
2. Seasons: remote-focusable dropdown with actual season IDs and focus return.
3. Universal focused-content hero badges: real Age classification or `Age NR`; TMDB score or `TMDB —/10`. Never relabel local `avg_rating` as TMDB. Genuine regional certification must come from Roman.
4. Authentic image-only artistic titles on poster/hero; no ordinary app text movie-title captions. Low-cost static dark lower scrim strengthens pale-title contrast. Existing part badges remain.
5. Search result exact-ID deduplication without discarding distinct part/VJ entries; missing-image identity investigation remains server-side.
6. Hero readable text gradient, loading state, profile text proportions.
7. Existing TV image budgets preserved: decoded RAM 30 MiB/50 objects; disk 128 MiB total; 24 MiB/24 startup pins; 2 startup fetch workers, 1 speculative decoder, 8 MiB artwork transfer, 12-second HTTP deadline.
8. Only validated HTTPS source WebP advertised by API is preferred. **No client-side transcode**. Final correction forbids portrait `poster_webp_url` from replacing landscape art; explicit `landscape_webp` wins on home hero and catalogue rails.
9. Corrected malformed, duplicated metadata parser block.

## Prepared server-side (not installed on Roman)
See `Tukei1/enjogerere-operations`:
- `changes/TV-WEBP-TMDB-AGE-20261116/TvCatalogueFacts.php`
- `changes/TV-WEBP-TMDB-AGE-20261116/WebpAssetPublisher.php`
- `changes/TV-WEBP-TMDB-AGE-20261116/verify.php`, `verify_webp_guards.php`
- `reports/TV-WEBP-TMDB-AGE-20261116.md`
- `tasks/TV-WEBP-TMDB-AGE-20261116.md`

WebP publisher processes one approved local asset at a time, with per-asset role dimensions, alpha-preserving logo intent, source/output byte and pixel limits, hashed deduplication, and atomic output checks. It has **not been run with libvips**, so WebP completeness and visual fidelity cannot be claimed.

## Acceptance blockers — DO NOT MARK DONE
- Actual Roman API `tmdb_rating`, `age_rating` populated through every catalogue surface and properly verified by TMDB ID/region; no made-up age/ratings.
- Real server-side WebP conversion and verified MIME/alpha/proportions for actual artwork and logos. Preserve originals and no generated text.
- Resolve missing artwork and cast portraits from actual assets, with no fabricated pictures.
- TV Flutter analyzer/widget tests & goldens for current source, dropdown OK/Back/season switch; low-memory TV field test of scrolling, player, Search and all rows.
- Owner approval to release build hold for the full AOT CI APK, then owner approval to merge. Production deploy is a separate gate.

**Safe next action with no build:** On approved **non-production** executor, run PHP lint and the two prepared isolated verify scripts; then test one local, non-customer WebP source. No command is authorized here for Roman production.
