# Enjogerere TV UI implementation

Repository: Tukei1/TV-and-Phone. App root: `enjogeleletv/`.
Branch: `tv-ui-stability-20261018`.
Baseline: `7a7b60ec9755fe8415340afb6ff88e2334fb8a9a`.

## Client behavior

- Cinematic Home shell remains in place. Shelves honor `screen_layout` with 2:3 posters, 16:9 landscape cards, or square tiles. The same geometry controls painting and D-pad scroll offsets. Focus borders have constant padding; selected Home focus returns after details.
- Server array order is authoritative. Publish one network snapshot per load, with user/device-specific cached data as the offline fallback. Pagination appends unique shelf IDs without reordering visible rows. No timed client re-ranking or client-generated layouts.
- Search uses the same result grid. A native input accepts text and whatever voice/IME facilities the installed TV keyboard supports; the existing D-pad keyboard remains available. Up from its first row selects the native input; Down from input returns to the D-pad keyboard. A generation guard ignores stale responses after typing, clearing, resetting or disposing. Failed pagination preserves current results and allows retry.
- Badges accept optional `tv_ui` metadata on search items, section items and paginated section details. Existing VJ language-ID resolution remains the fallback. Country/category fields are not added to badges. Missing metadata adds no label.
- In the main TV show-details launch path, a complete loaded season can return a typed completion event after the decoder reports its final episode completed. The next-season prompt probes the next season and requires a playable first episode and current entitlement before displaying. Play reloads episodes and uses the existing login/subscription/rent guard. Dismiss/Back starts nothing. Intermediate next-episode navigation retains the flag. Legacy direct playback paths keep existing behavior.
- Image decode uses fit bounds to preserve source proportions. Existing global TV image-cache limits stay in place.

## Backend handoff: not activated by this client change

The repository contains Flutter clients, not the Laravel backend. Existing `section_list` ordering can already drive shelves; personalized ranking still belongs to the backend. These changes do not implement Luna inference or deploy server code.

Optional item payload:

```json
{"id": 123, "tv_ui": {
  "vj_name": "VJ Junior",
  "language_name": "Luganda",
  "match_percent": 89,
  "match_verified": true
}}
```

Only send `match_verified: true` when the backend has a meaningful calibrated match score. Invalid/non-finite/out-of-range scores are hidden. No invented priority badges, statistics, lore or commentary are produced.

Luna search is disabled unless built with `--dart-define=LUNA_SEARCH_PATH=<relative-path>` after the real same-origin API has been implemented and verified. The configured endpoint receives `query`, `user_id`, `device_id`, and `page_no`, and must return the existing SearchModel response envelope (`status`, `result`, `current_page`, `more_page`). It must enforce the same catalogue visibility rules as ordinary search. A first-page timeout/failure falls back to `search_content`; later pages never mix a failed Luna page with ordinary results.

## Validation and device handoff

`test/tv_ui_contract_test.dart` covers geometry, badge validation and cache round-tripping, overlapping requests, clearing, pagination failure/retry, disposal, focus bounds/node replacement and bridge dismissal. GitHub Actions runs that suite and full static analysis. Check the actual run result before calling the branch validated.

Local Dart parsing was run. Local Flutter bootstrap was blocked by automatic approval review after attempting to contact a cloud metadata endpoint; local Flutter test/build results are not claimed.

Physical-TV and release checks remain pending:

1. D-pad across poster/landscape/square shelves; enter details, return, confirm the selected tile is visible. Exercise empty rows and pagination, including a failed request.
2. Type quickly, clear during a request, search by title/VJ and use system input. Verify native keyboard Up/Down navigation and voice if supported by that device.
3. Complete the last episode (not merely Back); test next season available, missing, offline and inaccessible. Confirm Dismiss/Back never starts it, and Play rechecks access. A partially loaded episode list must not report season completion.
4. Verify badge readability at TV viewing distance and cache fallback after switching accounts. Measure RAM while browsing and starting playback on a low-memory TV box.

No APK/AAB, Play Store upload, production merge, physical-device test or live Luna verification is implied by this source change.
