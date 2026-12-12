# TV remote/focus refactor — implementation and verification contract

Source is implemented; production readiness is NOT certified until the combined checks and physical TV run. Owner instruction “dont build” and “2 other inputs and then test once” remains active: no build, installation or functional regression suite was run for this refactor. Read-only Dart syntax validation passed; local package analysis was not available because dependencies were not restored. The shared live-progress, designed artwork and OTA drafts stay on the same branch. Back-triggered progress saving remains disabled.

## Navigation logic

- `tv_remote_keys.dart`: shared arrow/activation/Back aliases. Select, Enter, numpad Enter and Space activate controls; only directional presses repeat. System Home, power and volume stay Android-owned, preserving the owner's tested Home/background retention.
- `tvGridDestination`: bounded row/column movement, no accidental Left/Right row wrap, partial final row reachable, empty lists inert. Grid boundaries delegate to supplied navigation callbacks and otherwise bubble; empty grids no longer swallow Back.
- `TvCatalogueGrid`: stable item identity survives insertion/reordering/removal. Index changes caused by refresh notify the owner after layout, guarded by identity and mount state. Scroll alignment callbacks coalesce per frame. Near-end requests are deduplicated for the current content page.
- `TvFocusTile`: exactly one focus owner, pointer and semantic activation request that same node, repeat activation blocked, caller-owned nodes never disposed. Nested builder controls cannot acquire a competing focus target. Delayed reveal checks focus ownership and an epoch before scrolling.
- Settings: clamp restored keyboard/menu indices; Back closes the editor first. Modal focus cannot be stolen by delayed page restoration. Switching Device/support to the OTA dialog waits until the previous modal is popped.
- Search: cancellable initial focus timer, no delayed keyboard focus theft, coalesced provider focus restoration, route/mount checks, existing debounce and focus-node cleanup preserved.
- Player: root owns virtual top/toolbar/menu navigation. Nested native controls are excluded from traversal; pointer actions update the same virtual index. Inactive/covered player controls don't paint themselves focused. Hold-seek KeyUp is handled before zone/controller/overlay branches. Leaving the seek zone, losing focus or backgrounding cancels its timer. Invalid next/previous episode targets are rejected BEFORE decoder disposal. Exiting/replacement is guarded against repeated Back/actions.
- Hardware media Play/Pause/Stop and Next/Previous/Fast-forward/Rewind are mapped to appropriate existing player actions; unavailable episode transitions remain inert/bubble. Stop pauses without discarding the current resume position. Enter aliases are accepted consistently.
- First directional/OK press while controls are hidden reveals them; it no longer accidentally navigates because show-controls was called before checking the hidden state. Seek controls do not auto-hide mid-hold.

## Visibility

`TvFocusHighlight` paints a dark8px isolation stroke, cyan5px ring and white1.2px centre stroke INSIDE each target's bounds. It doesn't rely on external overflow/glow or scaling. Native button themes and input borders receive high-contrast focus styles too. Fixed anchors use the same ring; scroll geometry stays stable. Search can retain its delayed secondary glow, while the strong ring is immediate. No ticker or timer is added by the shared painter.

Applied to shared action/card controls, legacy FocusBase, sidebar/Home tabs, Home/catalogue fixed anchors, Search focus wrappers, Settings rows/profile keyboard, sliders, global Home and player top/toolbar/episode/speed controls. Native alerts/recovery buttons inherit the shared focused style. TV dialog actions use the shared tile.

## Memory/lifecycle

Owned focus nodes and scroll controllers are disposed. External nodes stay with their owner. Existing listeners are removed on disposal. Queued reveal/alignment/restoration callbacks check mount/focus/route or selection generation. Search startup/debounce and dwell timers cancel correctly. Player caption/metrics polls stop while backgrounded and restart on return; old driver caption responses are discarded. Initial-focus, seek, hide-controls and countdown timers cancel on exit. No global keyboard listener, repeating focus animation or page reset is introduced.

## Deferred verification (one combined run)

New `tv_remote_contract_test.dart` covers row edges/partial rows, activation aliases and repeat suppression, external focus ownership, rapid slider repeat accumulation, invalid slider ranges, empty-grid Back delegation, and list replacement/empty transition. Existing navigation, slider, dialogs, Search, lifecycle, seek and player recovery regressions must run together. Re-render the complete TV shell at normal/large text and inspect rings on bright/dark artwork and modal overlays.

Physical TV matrix: short/held arrow presses; press/release seek while switching zones; fast alternating directions; media keys; empty/loading/error states; paging failures/retry; list refresh/shrink while selected; modal open/close; pointer-to-remote switch; disabled actions; Home/background then return; repeated route entry/exit. Confirm one visible focus target, no unintended double activation, no timer/decoder surviving exit, and no extra Back progress write. Do not claim “100% functional” from syntax validation.
