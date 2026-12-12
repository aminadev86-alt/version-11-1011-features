# Owner physical-test corrections — 27 October 2026

Baseline79bd330, GitHub run40505469538, package/variant/signer recorded in BUILD-BASELINE.md. Owner asks to finish the UI/UX first. Admin-curated discovery was clarified explicitly; do not fabricate popularity or use fake recent-search defaults.

| Owner item | Implementation target | Required evidence |
|---|---|---|
| 1 Long names clipped | Wrap/fitting labels; complete focused title/hero; dynamic caption space | Long-title/large-text captures and bounds |
| 2 YouTube-like history | Account/Kids-scoped local committed searches, recall, individual deletion, clear | Persistence, dedupe, account/race isolation tests |
| 3 Search card view | Landscape cards with readable captions and full focused context | Actual search focus renders/remote navigation |
| 4 Common search | Admin-edited discovery prompts; separate from personal history | Existing setting contract/editor and no invented defaults |
| 5 Cohesive search | Shared palette/type/focus hero, keyboard + results/discovery/history | Full-screen captures/Back/IME tests |
| 6 Wakelock | Existing player enable/dispose disable verified; lifecycle recheck | Source and focused lifecycle checks; physical sleep test pending |
| 7 Black artwork | Seed route artwork; canonical decode keys, bounded prefetch, thumbnail fallback | Warm/cold return, key reuse and queue/budget tests |
| 8 Details actions | Icon-led text actions; no persistent rectangular button surfaces | Details captures and held-key/entitlement regressions |
| 9 Cast placement | More like this in actions; Cast aligned far right | Position assertions |
| 10 Back | Compact arrow target with accessible label | Bounds/reachability |
| 11 App-wide controls | Consistent text/tab/icon controls; plain episode/cast names | Episodes/seasons/cast/login/options render checks |
| 12 Focus heroes | Shared focus-driven title/art/metadata in search, episodes and cast | Change focus, stale data clearing, route return |

Artwork approach: keep existing disk cache/native engine decode and30MiB Flutter cache, standardize dimensions and warm only focused/nearby assets. A second native bitmap cache would duplicate ownership; no performance claim without physical measurements. References: https://api.flutter.dev/flutter/widgets/Image-class.html and https://api.flutter.dev/flutter/painting/ImageCache-class.html.

No production backend deployment or physical pass is claimed by this plan. Implementation/test/build evidence follows below as work completes.

## Implementation checkpoint — 28 October

All listed client surfaces are implemented: scoped committed-search history and deletion, admin-fed Explore (separate Kids key), landscape search captions/focus hero, card-wide episode/cast/related targets and focus context, compact icon-led shared actions and Back, Cast at right, route seed artwork and shared bounded decode keys. Cast biography uses existing personal_info when supplied. Season tabs are short and the preview shows the complete season name.

Actual GitHub checkpoint captures were reviewed from run40592948369. Full suite run40593489214 reached the integrated tests with only two obsolete empty-search expectations failing; typing without committing deliberately does not create history. That assertion is corrected for the next run. Do not treat this checkpoint as a successful APK or physical test.

Admin source draft: https://github.com/aminadev86-alt/romano/pull/16, commit c6c39f464f0b0d6b1314b17231cdcdffcd24dea6. Owner explicitly approved the review branch after automatic review requested export authorization. Prompt checks40593529136 and40593558354 passed. No backend merge/deployment or editorial data publication. The client hides Explore until administrator settings exist.

Wakelock is already enabled in player_video init and disabled on dispose. Physical screen-sleep, cold/warm catalogue quality, TV RAM/frame time and owner design acceptance remain device checks.
