# Physical corrections after Preview1096

Baseline35fa59d/1096, owner latest instruction: complete and push an update, Amazon Prime Android TV as the visual reference. Preserve the existing Prime Search key matrix; no new keyboard layout. No Mac APK builds.

## Implementation and validation

1. Genuine title logos: original posters plus transparent title-logo artwork within the card, no text synthesis. Uploaded artwork wins, followed by saved TMDB match, then a unique normalized exact title AND catalogue release-year match. Ambiguous/missing artwork stays blank. Strict documented TMDB movie/TV search, no fuzzy matching and no catalogue/database rewrites. Logo failures do not poison the match cache. Hero/details show VJ, quality, year, rating, content kind and supplied factual badges. Poster metadata tags are off by default; explicit owner admin overrides remain focus-only and single-tag.
2. Home: cards20% larger in BOTH shelf paint and remote-scroll geometry. Back closes an active navigation layer, then restores initial hero/scroll selection, then offers Exit on the next Back. A stale shelf selection cannot immediately trigger Exit. The exit confirmation is compact, rounded and deduplicated; cancelling restores focus.
3. Navigation: remove rectangular sidebar surface and row outlines. Labels render in a left-to-right depth gradient; the hero canvas does not move. Rail icons and pushed-route Home share a48px alignment lane. No floating Home before sign-in or on the root banner/login canvas.
4. Profile: centred bounded account/preferences composition, consistent gutters, readable hierarchy and aligned editable profile/playback/storage/updates/sign-out controls. Separate paint boundaries for stable account/preferences rendering. Keyboard/modal focus and listener cleanup retained. Verify every row is on screen and actionable, not only present in the widget tree.
5. Sign-in: phone number and six-digit OTP use the SAME inline three-column numeric keypad beside the existing activation canvas. No phone route, no legacy OTP screen. Existing Firebase verification and existing server reviewer OTP authority retained. Busy/error/resend/Back/edit states stay inline. Polling cannot race the selected phone path; callbacks are guarded and no numbers/codes are logged. Real SMS/device-account flows need owner testing; do not send synthetic production OTPs.
6. Search: retain the Prime key matrix and D-pad behavior; halve keyboard width, key height, gaps and input chrome; keep the depth surface. Search cards remain16:9 with cover-fit regardless of source image proportions. Returning from results restores keyboard focus.
7. Release: GitHub full client/analyzer/render and shared/native checks. Inspect final Profile/Search/inline phone/Exit/sidebar captures. Verify package/source/signer/checksum/version/ARM32+ARM64 AOT. Publish the owner-requested TV Preview update only after verification. Preserve the original-media buffering fix and disabled Back-specific progress save. The main site's held older banner/layout bundle stays held.

## Physical checklist

- Cold Home/Details: genuine title artwork loads; Smallville is the missing-match regression case. VJ only in hero/details. Original artwork never gets generated font captions.
- Larger cards, unchanged anchor, no sidebar panel border; labels over shadow and aligned Home icon. No Home over pre-login/activation graphics.
- Back from deep shelf→initial Home→compact Exit; Cancel returns initial focus, Yes exits. Hold Back cannot open multiple dialogs.
- Profile all controls visible and aligned at960x540/1280x720 and enlarged text; edit/cache modal Back works.
- Phone option slides within activation; digits→Continue→OTP without route push; invalid code/error/resend/edit/Back reachable. QR/code flow still works.
- Search compact original keyboard, correct shadow, landscape film cards even with portrait images; all keys/results remain reachable.
- Playback, pause/background retention, account isolation and live progress unchanged; no Back progress flush restored.
