# Edit TV tags

Open `/admin/tv-card-tags` on admin.enjogerere.com or roman.enjogerere.com, sign in with your normal administrator account. Each site's settings apply to its own app connection. The main site's previously held visual/banner deployment remains held.

1. Select Adult or Kids and Load audience.
2. Choose All cards, Screen, Section, Movie, Series or Episode. For content/sections enter the numeric ID from that item's existing admin edit page. For screens choose its screen identifier.
3. Select Load saved rule. Choose rating, verified quality, language, custom text or none. Custom labels are optional and never inferred from the VJ.
4. Select one of four corners, horizontal/vertical inset and font size. Clear Show when focused to hide tags at this scope. Save this rule.
5. Reopen the app to fetch changes. Offline devices keep the last valid configuration for that audience.
6. Inherit broader rule removes that override. Priority: content > section > screen > default. Each rule replaces the broader rule entirely. The default is one focused rating badge, gold, top right.

Cards enforce focus-only and one-badge limits even if other metadata contains VJ, quality and Series labels. Episode number space is protected from a bottom badge. Screen names: home, catalogue, search_results, episodes, cast, watchlist, store, details. Home section IDs and Search editorial section IDs support section overrides. Actor portrait circles have no content tag.

Every write requires admin authentication and CSRF, validates scope/content identity and bounded values, checks for concurrent edits and saves before/after audit JSON under Laravel `storage/app/tv_card_tags`. No schema changes. Keys are `tv_card_tags_adult` / `tv_card_tags_kids` in existing general settings. Never edit stream/authentication configuration here.

Deployed with exact file backups and consistent SQL snapshots:
- main: `/root/tv-focused-tags-main-20261030T191637Z`
- Roman: `/root/tv-focused-tags-roman-20261030T191643Z`

Rollback: restore the seven recorded files from `code-before.tar.gz`; remove paths whose manifest before-hash is null; clear routes/views and gracefully refresh Apache. Do not restore the entire database over newer viewing history. Settings audit files support restoring only the two tag-setting keys if necessary.

Genuine title-artwork endpoint is deployed separately from poster lettering. Uploaded logos win; automatic logos require an exact saved TMDB ID. Smallville249 has neither; Roman has no saved TMDB IDs. Supply genuine transparent title-logo uploads using existing per-content upload controls. Missing art collapses cleanly; it is never generated from plain lettering.
