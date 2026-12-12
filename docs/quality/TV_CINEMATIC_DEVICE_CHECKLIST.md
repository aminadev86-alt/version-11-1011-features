# Enjogerere TV Preview — device checks

Install **Enjogerere TV Preview** beside your normal Enjogerere app. Package: com.enjogerere.app.tvpreview. The preview uses the existing roman.enjogerere.com API and normal account/entitlement routes. Test fixtures are not compiled into the app.

## 1. Start and browse
- [ ] Normal startup reaches the cinematic guest hero without any optional-intelligence login, activation or branding.
- [ ] OK on “Sign in to watch” opens the existing account login. Back returns safely.
- [ ] Sign in using your existing account. Confirm your normal subscription/rental status is respected.
- [ ] Home uses real catalogue artwork with natural proportions and readable titles; shelves keep backend ordering.
- [ ] Check 720p and 1080p output, including text enlargement. Titles, buttons and focus outlines remain visible at screen edges.

## 2. Remote focus — especially important
- [ ] Down moves from the hero to the first populated shelf.
- [ ] Left/Right stays inside the shelf. Hold Right, then reverse direction rapidly: no trap, crash or hidden selection.
- [ ] Down/Up skips empty/unsupported rows and remembers the previously selected title in each shelf.
- [ ] Left from the first item expands navigation. Up/Down highlights entries; OK activates once.
- [ ] Right from navigation returns to the originating title without changing destinations or resizing the scene.
- [ ] Open a real title with OK. Back restores the same title and horizontal/vertical position.
- [ ] Scroll into pagination, continue holding keys, and confirm new items appear without duplicates or lost focus.
- [ ] Back from a shelf returns to the hero; Back again opens the exit dialog. “No” is selected initially.
- [ ] Left/Right selects No/Yes. Back or OK on No dismisses and restores browsing focus.
- [ ] Test Search, profile, Settings, subscription and login with only the remote.

## 3. Playback and weak network
- [ ] Play authorized MKV, MP4 and HLS titles through the existing player.
- [ ] Verify rental/subscription-protected content still requires the correct entitlement.
- [ ] Back from playback/details returns to browsing normally. Scaling and player controls remain intact.
- [ ] Throttle/disconnect network, retry loading, then reconnect; normal UI entry does not depend on optional intelligence.
- [ ] Test on the low-end TV in profile mode before release: scroll frame times, first frame, memory across episode changes, image/cache and network use.

Automated fixtures verify UI geometry, key repeat, row memory, route coverage/return, pagination deduplication, menu and exit-dialog focus. They do not establish physical-TV performance or end-to-end account/payment/playback correctness.

## 4. This UX repair — acceptance checks
- [ ] If installing over the earlier preview gives a signing conflict, uninstall **only Enjogerere TV Preview** once. Keep the normal Enjogerere app and its data.
- [ ] Login is a dedicated screen with no catalogue sections. Use the remote to reach country, every keypad key, Delete/Clear, Continue, Refresh code and Back. Repeat with enlarged text, scrolling controls fully into view.
- [ ] Signed-out Movies/other backend sections navigate normally; protected playback still opens normal account login.
- [ ] Play and episode activation work before artwork is cached. Missing/corrupt artwork displays a stable placeholder and never traps focus.
- [ ] A supported direct HTTPS trailer autoplays muted after 1.2s of stable focus and fades in. Embedded YouTube/Vimeo sources retain the explicit trailer action. Low-RAM/reduced-motion devices keep artwork. Settings can disable previews.
- [ ] Open options, background the app, change title and start full playback while a preview is loading. Preview must release and never play sound or overlap the player. Preview stops after 30s.
- [ ] Details→Player has no old Details pixels during entry or exit. Repeat on cold network and repeated episodes.
- [ ] More like this and Cast use the available screen as grids. Traverse rows, open a title/person, and return to the same selection and scroll position.
- [ ] Choose quality, subtitle/audio tracks and picture mode/zoom/pan using only the remote. Back and explicit Close/Done work. Covered screens must never steal focus.

See `docs/quality/TV_UX_REPAIR_20261020.md` for evidence, additive preview policy and open release risks. A debug preview APK is for functional acceptance; performance numbers require profile mode on physical hardware.
