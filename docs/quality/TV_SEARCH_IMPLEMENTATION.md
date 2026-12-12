# TV search: Improved_code

Repository: Tukei1/Improved_code. App root: enjogeleletv/. Target: main; no PR.
Migration baseline: ae809b1927b43135e94ba6ce994ae2182f69c841.

## Workflow

Commit directly to main -> Search UI verification and preview
(.github/workflows/tv-search-preview.yml) -> analyzer, search/controller regression
checks, Flutter capture evidence -> isolated ARM TV preview APK -> physical TV acceptance.
The original cinematic workflow remains historical and targets its original branch.
The new repository has its own Actions cache, so its preview signing key can differ
from the old repository’s preview. An update signature conflict requires removing
only the old Preview app, never the normal production app.
The new workflow does not depend on the backend-only commit that was not imported
into this repository. It does not claim to validate the Luna backend producer.

## Implemented scope

- Proportional 24.5% keyboard column, alphabet arranged in six columns, six
  character/number rows, space/delete/clear action row, muted dark background,
  blue focused key, no large glass/blur keyboard enclosure.
- Three-column lazy landscape grid; landscape URL preferred over portrait
  thumbnail, bounded image decoding, visible focus border without covering art
  with a play button, title gradient, or duplicate title overlay.
- Three catalogue title shortcuts above results. These come from actual returned
  titles and open details; they are not backend spelling/query suggestions.
- D-pad traversal across keyboard, title shortcuts and results. Partial final
  rows remain reachable. Back returns from results to the keyboard. Details
  return restores the owning zone and selected result. Repeat OK cannot open
  stacked detail routes; covered screens ignore remote input.
- Native input is read-only during D-pad navigation; select the query field to
  open the device keyboard. Down returns to the compact keyboard. Hardware text
  input and backspace work while the compact keyboard has focus. Voice is
  available only through an installed keyboard that supports it.
- 280ms debounce with immediate request-generation invalidation on edits and
  clearing. Empty/short queries never fetch the full catalogue. Initial loading,
  no matches, transport failure and page-loading failure have distinct UI.
  Pagination errors retain current results and permit Down to retry.
- Existing details routes, entitlement checks and server ordering are preserved.
  No speculative backend endpoint, fabricated availability badge or ranking.

## Verification

New tests cover debounce-window races, HTTP page failures/retry, empty vs failed
search, keyboard proportions and remote typing at 960x540 and 1280x720, fixed
landscape geometry, partial rows, clearing, title-shortcut navigation, and render
captures. Capture fixtures use empty artwork URLs/placeholders; they establish
layout and focus, not production artwork quality. CI generates PNG evidence;
these are not committed, manually approved golden baselines.

Check the actual GitHub Actions run before claiming tests or APK success.
This authoring environment has no Flutter/Dart SDK and its HTTP proxy is
unreachable. The supplied MP4 could not be viewed; the supplied photograph is the
visual reference used here. Pixel identity, live API search/voice, native IME
behaviour, real remote Back mapping, safe areas and low-memory TV performance
require physical TV acceptance. No production build or release is implied.

## First CI result

Run https://github.com/Tukei1/Improved_code/actions/runs/39997097180
passed on ccc5c210248e1c684020759f3fae0a84a51c3fbd: 29 tests passed,
zero analyzer errors (150 advisory findings), generated Flutter capture evidence,
and built/verified the isolated ARM preview APK. Later focus/retry refinements
require their own run; this result is not asserted for a different source SHA.
