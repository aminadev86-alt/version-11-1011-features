# Approved TV UI reconciliation — 26 October 2026

Owner correction: integrate all latest approved UI, emphasize the other chats’ notes, use landscape catalogue cards throughout TV browsing. Current instruction supersedes the earlier acceptance of Improved_code shelves. No portrait-only bottom section is added without an actual requirement.

## Evidence read

- Existing chat 02 · TV & Phone Apps: version 1008 scaling changes were isolated and the older search keyboard was still present in that artifact. Preserve newer compact search separately; do not confuse a preview build with a merge or physical acceptance.
- Archived chat Push cinematic review branch to main: requested import was the earlier 958071fa cinematic branch, and a non-fast-forward push was rejected. This explains why importing that checkpoint did not incorporate later Prime UI. No force push is used here.
- Existing chat 01 · Control & Tracking and PLAY-STORE-48H-PLAN.md: production phone mapping/signing are separate gates; owner performs physical tests. This work is TV preview integration only.
- PRIME_TV_VERIFICATION.md: later landscape Home, Home/Movies/TV tabs, anchored horizontal/vertical focus, full-row episode/related selection, synopsis expansion and QR-first login.
- TV_CINEMATIC_IMPLEMENTATION_20261020.md and TV_UX_REPAIR_20261020.md: retain remote navigation, bounded artwork/previews, opaque player handoff, white primary actions, Inter, account/entitlement boundaries. Earlier poster/layout guidance in TV_UI_IMPLEMENTATION.md is superseded by the later landscape decision.
- TV_SEARCH_IMPLEMENTATION.md: keep compact six-column remote keyboard, landscape results, stale-response suppression and return focus.
- BUILD-BASELINE.md: exact released source 9278f5e mapped to workflow 39500100392. Starting checkout 74a154d retains the latest player and security changes.

## Integrated surfaces

| Requirement | Source / implementation | Verification |
|---|---|---|
| Landscape catalogue rails and stable selected anchor | Restore verified release Home and landscape list; apply responsive 16:9 contract to all catalogue rails | Responsive ratio assertions, actual Home renders and navigation tests |
| Watchlist and catalogue grids | Remove remaining tall watchlist cards; use responsive landscape artwork/scroll geometry and 16:9 catalogue grids | Shared geometry checks and GitHub analysis |
| Home/Movies/TV tabs and predictable Back | Restore header focus publication, canvas return and sidebar routing | Cinematic capture/navigation tests |
| Details scene and readable synopsis | Restore below-scene actions and Read more/less | Actual details render and remote expansion checks |
| Episodes and related titles | Landscape thumbnails with text alongside, full-row focus and scrolling | Actual episode-row and lower related-row visibility tests |
| QR-first sign-in with phone alternative | Existing activation URL/code/refresh/polling, no new backend route | QR/phone remote navigation test |
| Realistic scan illustration | Requested six-second silent looping GIF, replacing rejected outline icon; static frame for reduced motion | Asset/ratio assertion and login capture |
| Newer work retained | Compact search, logout/credential containment, player recovery/seek/logging | Existing integrated client/shared/native tests |

The scan artwork is a designed photorealistic animation, not filmed footage. Its example QR is illustrative; the separate large QR remains the actual activation link. Source asset prompts/timing are retained in the parent workspace output/qr-scan-illustration/design-v1/README.md.

No local APK compilation or Flutter build/tests. GitHub verification and capture review must pass before delivery. Hardware input, actual login, artwork quality, playback, animation performance and physical acceptance remain owner tests. No production merge, submission or device pass is claimed.

## Additional archived artwork handoff incorporated

Read archived chat Replace VJ and content posters and output/poster-alignment/ALIGNMENT-AUDIT.md plus browse-descriptions.json. The earlier source hold is resolved by the verified release mapping above. Collection cards now prefer supplied wide artwork and contain the complete portrait fallback inside a landscape tile, protecting text/logo. Focus uses the same collection artwork and existing description, with the prepared editorial copy as an ID-and-name matched fallback; unknown items clear copy. API descriptions override bundled copy. A widget regression switches collection focus and verifies stale copy disappears; helper checks cover variant selection and identity matching. Source WebP URLs remain unchanged. Dedicated new server artwork variants and publishing editorial copy to the backend are not claimed by these client fixes.
