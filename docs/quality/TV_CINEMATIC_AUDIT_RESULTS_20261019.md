# TV cinematic audit milestone — 2026-10-19

## Decision
Design checkpoint ready for owner review. CINEMA01 remains open; this is not approval of the delivered APK or a claim that the redesign is implemented.

## Evidence
- Visual audit run: https://github.com/Tukei1/TV-and-Phone/actions/runs/39334679379
- Tested commit: c38c942c882bebb527ab95fa373b443a6fda55d4.
- Existing production TVHome source: unchanged from 3fe3af13f2330cf0c19173b158290801255d0ebd.
- Two capture tests passed: guest and signed-in; test output ends with `00:01 +2: All tests passed!`.
- Actual Flutter capture ZIP: https://github.com/Tukei1/TV-and-Phone/actions/runs/39334679379/artifacts/12225872396
- ZIP SHA256: e2f6ce8b6152d01f3d46bd118cd8bc46088204a2cbedea40d8ad235215c37214.
- Flutter 3.47.7; 1280x720 logical/physical pixels at DPR 1.
- Both PNGs downloaded and independently inspected. Synthetic artwork is present; guest and signed-in fixtures both render the same shelves in the existing body. This confirms the missing guest presentation guard under injected catalogue state.
- Required source reference remains aminadev86-alt/romano at 471d8f81ea5119f0d059819bd16cd1997491d0cb.
- Only documentation, a test and its workflow changed. No worker branch or production Dart/Android/API/player file was modified. No APK was built.

## Interpretation limits
These are the actual existing TVHome widget renders with injected providers and decoded synthetic image fixtures. Image transport/cache correctness, real catalogue content, outer Home/SideMenu, login, authorizations, player behaviour and hardware frame times are not exercised. Runtime test fonts are bundled Inter; the workflow downloads them from the upstream Google Fonts main branch and should pin that source before promotion into a reproducibility gate.
The annotated SVG is a design diagram; it is not the proposed UI running in Flutter.
Initial capture attempts failed due harness Firebase setup, cache housekeeping, import ambiguity and asynchronous fixture loading; they are retained in Actions history. The passing run uses decoded image fixtures and does not hide framework exceptions.

## Open defects and risks
| ID | Severity | Owner | Status / required evidence |
| --- | --- | --- | --- |
| CINEMA01 | Merge blocker | TV UI | Open: restore reference guest state, hero proportions, remote-led scene and integrated shelf composition; inspect actual post-change renders |
| FOCUS01 | High | TV UI | Open: key repeats, focus during build, stable item/offset return, unknown/empty shelves and dialog restoration need targeted tests |
| PERF01 | Release blocker | Integration QA | Pending: low-end profile-mode frame, memory, image/cache and network measurements |
| AUTH01 | Release verification | Integration QA + backend | Pending: real legacy login/subscription/rental/play authorization regression; unchanged source is not proof of end-to-end correctness |

## Proposed implementation order
1. Restore cinematic reference composition in TV widgets, without copying reference service or video-preview code.
2. Correct TV remote focus ownership, key repeats, stable shelf/item restoration and overlay navigation.
3. Add actual post-change Flutter renders and meaningful remote interaction tests; include empty/error/dialog and enlarged-text cases.
4. Review evidence before any separately authorized APK. Java 17 remains mandatory for packaging; hardware checks remain a distinct release gate.
