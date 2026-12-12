# Owner TV product acceptance matrix — 28 October 2026

The accepted OWNER-BRIEF.md supersedes previous visual acceptance. Physical photos show at least two Details designs (text actions/underline and icon-only actions), so they cannot all be assigned to a single APK. Candidate11725a5 is source-mapped to workflow40607956770; individual photo build identity is unproven without device/version evidence. Do not call a photo fixed based on candidate CI.

| Area | Concrete contract | Existing gap | Verification required |
|---|---|---|---|
| Canvas/toolbox | Full canvas; narrow resting icons; focused labels overlay shadowed glass without moving content (latest owner correction) | Home retains fixed large content inset; shared rails fill only padded subpages | 540p/1080p bounds, expansion and return renders |
| Navigation | Stable leading anchor both axes, item/scroll restoration | Shared horizontal rail exists; vertical shelves and live refresh require regression | Same focus node and screen anchor, held arrows, pagination/Back |
| Search | Categories first, Home adjacent keyboard, no filler heading | History precedes collections; duplicate Home remains; category images absent | Actual data/image audit, ordering, keyboard/rail return |
| Details | Primary icons; Episodes/related/Cast on lower shared row; inline ellipsis chevron | Episodes/related mixed with primary actions; expansion below copy; generic Audio metadata | Position assertions, long/large text, activation |
| Cast | Full person/filmography destination without floating giant face | Person circle is duplicated above strip; filmography separate route | Actual credits API, related titles, focus identity and Back |
| Account/access | Accurate membership and phone/web management | Existing subscription purchase UI remains | Account/expiry fixture and real API contract; no fabricated claims |
| Settings | Grouped account/playback/storage/support, small toggle, red Sign out, cache | Minimal ungrouped screen, grey sign-out; no cache/support | D-pad, logout identity, safe cache scope, render |
| Player controls | Icon overlay; track/quality menus only for usable backend+engine options | Active controls unconditionally add Audio/Quality/Subtitles | Native track fixtures, missing/single options, entitlement/player regression |
| Seek/brightness | Provisional position and time during drag/hold; supported window brightness | Target exists but slider wiring/native capabilities need audit | Fake engine preview/commit/cancel, native brightness restoration |
| Picture | Icon-focused fit controls,16:9/1920x1080 presentation | Actual scaling list/config needs audit | No source-resolution claim; full-picture tests |
| Artwork | Dedicated TV assets, clear naming, bounded preload | Category fallback tiles and face crop are physically rejected | API URL/crop audit; device RAM/frame time owner pending |
| JSON renderer | Versioned bounded presentation, allowlisted actions, LKG/fallback | Existing player config only; no complete presentation schema | Invalid/oversized/schema/compat/offline/rollback tests |
| Admin studio | TV preview, tokens/components/layouts, states, draft/publish/rollback/rollout | Prior backend draft only edits Search prompts | Auth/CSRF, versions/leases, preview renderer parity and device targeting |
| Support updates | Documentation only by explicit owner decision | Installer/download implementation deferred | No installer permission or download endpoint added |

Build gates: verify baseline independently; GitHub-only Flutter/native tests and APK builds; source/workflow/variant/package/cert/hash evidence. Physical/device acceptance and production deployment are separate gates. No global digit shortcut is inferred from the earlier ambiguous note.


## Implementation checkpoint

Source272b5ed includes the full-canvas/toolbox, moved Search categories, inline synopsis chevron, lower Details sections, integrated Cast credits, TV account/access page, grouped Settings/cache/red sign-out, conditional player menus, provisional seek and window-brightness bridge. JSON parsing/LKG/Kids/expiry checks and Studio integration checks have passed at earlier source revisions. Newest Cast race, Home live-resize and enlarged-heading fixes require the latest GitHub run and capture review. This is an implementation checkpoint, not whole-brief acceptance.

Still open: complete player/Details-bottom JSON composition and navigation coverage; authenticated deployed Studio/device-preview end-to-end review; live catalogue artwork audit; physical decoder/brightness/seek/frame-time/RAM acceptance; signed final APK verification. No remux work is included.


## Passing candidate checkpoint

App source df93385: tv-search-preview.yml40643515897 SUCCESS; playback-checks.yml40643521601 SUCCESS, including isolated Android plugin compilation. Two-resolution enlarged-text/live-resize regressions now pass without relaxing the stable-anchor assertions. Reviewed actual Home, Cast and Settings captures; fixture artwork is synthetic. Independent APK verification is recorded with the delivered artifact outside this repository.

Still open for owner/live environment acceptance: real catalogue artwork/crop audit, authenticated deployed Studio and physical device preview, TV decoder/brightness/seek performance and RAM/frame timing. The renderer supports bounded compiled components rather than arbitrary new widget/native behavior. No production deployment or physical acceptance is claimed.

## Latest physical-report correction

The owner superseded sidebar inset behavior with an overlay that never moves the canvas. See [consolidated corrections](../tv-navigation/PHYSICAL-CORRECTIONS.md). Earlier passing candidates in this document are historical evidence, not acceptance of the latest physical report. New source and workflow verification must be recorded separately before delivery.
