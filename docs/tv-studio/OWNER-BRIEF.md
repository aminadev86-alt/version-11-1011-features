Act as the product design lead, senior Flutter TV engineer, native playback engineer, and admin-platform architect for Enjogerere TV.

Deliver a coherent, premium television experience based on the owner’s attached physical-test photographs and requirements below. Treat these as acceptance criteria. Do not replace design judgment with generic components, oversized controls, empty panels, or superficial styling changes.

The photographs show rejected behavior and may represent different APK versions. Establish which implementation produced each relevant screen before claiming an issue is fixed.

1. Establish the design and implementation baseline

Read the repository instructions, implementation plans, previous chats’ handoff notes, and approved design decisions. Verify the APK-to-source mapping, workflow, package, variant, and signing certificate before build preparation.

Preserve working authentication, entitlements, native playback, account isolation, and landscape presentation. Keep this work strictly about the TV experience and library integration.

Research Prime Video’s actual television interfaces using credible references. Record what was observed, its platform/version where identifiable, and what remains an owner-specific design decision. Do not invent Prime behavior or claim pixel-perfect replication from memory.

2. Use the screen as a television canvas

Home should occupy approximately 98% of the usable canvas, with only a narrow margin for Search, Home, and Settings icons. Interpret these percentages as visual intent while retaining readable icons, usable remote targets, and TV-safe margins.

The expanded toolbox appears only when the user navigates into the margin icons. The content should then adjust smoothly to accommodate it. Closing the toolbox restores the canvas and previous selection.

Keep Home, Movies, and TV Shows in the top navigation. Do not duplicate those destinations in a permanently expanded sidebar.

Apply this principle to complete pages—including Watchlist, Store, category results, and Cast. A small hero panel inside a mostly empty page does not satisfy a full-page hero requirement.

Use restrained typography, consistent alignment, landscape artwork, subtle gradients, and clear hierarchy. No glowing controls or rounded rectangular button tiles. Circular person portraits are appropriate; an additional outer card is not.

3. Standardize remote navigation

Use one browsing model throughout: content moves beneath a stable focus anchor.

Apply it consistently to horizontal and vertical catalogue navigation, Search results, Watchlist, Episodes, related titles, Store, and Cast filmography. Input keyboards and settings forms may use conventional key/option focus.

Preserve the selected item and scroll position when returning from another page. Define boundary behavior, toolbox entry/exit, Back behavior, pagination, and held-key handling. Do not retain two competing navigation implementations.

4. Rebuild Search around discovery

Move all category collections currently shown on Home into Search, at the top of discovery, ahead of personal history and editorial suggestions.

Place a small Home icon at the upper-left, adjacent to the keyboard. Remove the duplicate Home control below it.

Remove “Find your next watch” and other unnecessary instructional copy. Use compact personal search history with recall, individual deletion, and clear-history support. Keep admin-curated discovery separate from personal history.

Label results meaningfully—for example, “Top results.” Use proper category artwork and names; investigate missing images instead of accepting permanent placeholder tiles.

5. Correct content Details

Retain the full-page cinematic hero and compact primary playback actions.

Place Episodes, More like this, and Cast together in one aligned lower navigation row, below the primary playback actions and near the bottom of the page. Cast belongs at the far right. Episodes must not remain mixed into the primary playback controls.

Keep primary controls icon-led, with names revealed on remote focus. Avoid excessive spacing and oversized invisible containers.

Place the synopsis expansion chevron inline beside the final ellipsis, not on a separate row beneath the description. It must remain accessible and reveal the complete synopsis.

Remove the generic “Audio” metadata label from Details. Preserve useful, accurate information such as the VJ’s name without mislabelling it.

6. Design Cast as a complete destination

Replace the current oversized circular face hovering above a portrait strip.

Create a full-page person/filmography composition: suitable hero artwork, selected person’s name and biography where available, and associated movies and shows integrated into the same page.

Focusing a filmography card updates its contextual information coherently. Selecting it opens the correct content. Returning restores the previous person, title, and position.

Use portrait imagery respectfully: no stretched faces, accidental crops, overlapping circles, duplicated roles, or invented biographies.

7. Give account and subscription pages a TV purpose

Replace the current TV purchase-oriented subscription screen with an account-and-access destination.

Show accurate membership status, expiry, access information, and a phone/web handoff for managing or renewing membership where supported. Remove irrelevant purchase cards, unsupported claims, and decorative marketing clutter. Never fabricate account information.

Organize Settings into compact, clearly aligned groups:
- Profile and account.
- Playback preferences.
- Storage and cache.
- Device information and support.
Make autoplay a small, useful toggle. Make Sign out red, clearly labelled, and visually unmistakable, with confirmation.

Add Clear cache with a precise explanation of what it removes. It must not silently erase credentials, viewing progress, or unrelated data.

Expose hardware decoding/acceleration only if the actual player integration supports controlling it. Verify current behavior first. Do not add a cosmetic toggle disconnected from the decoder; explain any restart requirement or device limitation.

8. Redesign the player as a premium OTT player

Replace the boxed Audio, Subtitles, Quality, Aspect Ratio, and Speed controls with a restrained icon-based overlay. Study the owner’s intended OWN TV reference; if an exact reference is unavailable, identify that gap rather than inventing its appearance.

Show Audio, Subtitle, and Quality controls only when backend metadata and the active playback engine confirm usable options. Hide empty menus and meaningless single-choice controls.

Remove generic audio UI from Details and avoid permanently advertising audio options in the player.

Aspect ratio should use its established icon, with a name on focus. Include a 1920×1080 / 16:9 presentation option, clearly distinguishing display fit from actual stream resolution. Do not imply that scaling converts a lower-resolution stream into Full HD.

During seeking, immediately display:
- The provisional seek position.
- The moving scrubber and progress.
- The target timestamp and duration.
These must update while the user holds Left/Right or drags the seekbar—not only after committing the seek. Preserve cancellation, bounded seeks, and the existing engine’s seek-coalescing behavior. Show thumbnails only where real preview data exists.

Add easily accessible brightness adjustment where the device supports it. Prefer app-window brightness control; do not claim to change the TV’s physical backlight when that is unsupported. Do not hijack normal navigation or volume keys.

9. Make artwork suitable for TV

Audit poster URLs, aspect ratios, naming, category artwork, hero crops, fallbacks, and cache behavior.

Use dedicated landscape TV assets where available. Do not stretch portrait posters or obscure artwork containing titles. Keep title-logo artwork with a smaller, complete text fallback.

Load focused and nearby artwork early with bounded memory use. Measure cold navigation, warm return, memory pressure, and scrolling performance. Do not claim performance improvements solely from widget tests.

10. Build a JSON-driven UI system and admin studio

This is a core architectural requirement:

Routine visual changes must not require another APK.

Create a versioned, validated JSON presentation contract covering supported:
- Page layouts and section order.
- Containers, cards, rails, spacing, and alignment.
- Typography, colors, icons, and focus appearance.
- Hero composition and artwork assignments.
- Labels, visibility rules, and approved navigation actions.
The Flutter client remains a tested renderer of supported components. JSON must not execute arbitrary code or bypass authentication and entitlement checks.

Build an administrator-facing visual studio with:
- A TV-sized preview.
- Component and layout editing.
- Alignment guides and reusable design tokens.
- Normal, focused, loading, empty, and error-state previews.
- Drafts, preview-on-device, publication, version history, and rollback.
- Compatibility validation and staged rollout.
- A cached last-known-good configuration and bundled fallback.
Keep presentation configuration separate from catalogue data and playback capabilities. Explain which changes become remotely editable and which genuinely require new native functionality or an APK.

11. Document an admin-controlled recovery/update entry

Record this explicitly in the implementation notes.

Provide a discreet support entry for an administrator-supplied APK download or recovery flow. Treat it as a documented support feature—not an authentication backdoor or arbitrary installer.

Require an approved HTTPS source, package/signature compatibility checks, release metadata, and explicit user confirmation through Android’s installation flow. Do not silently install APKs or bypass platform restrictions. Allow the administrator to withdraw an update.

12. Deliver evidence, not assurances

First produce a requirement-to-screen matrix and a cohesive visual specification. Then implement the complete flows and inspect actual Flutter renders before presenting another physical-test APK.

Verify at 960×540 and 1920×1080 layouts, including enlarged text. Test stable focus, Back restoration, held keys, missing metadata, failed images, empty states, offline configuration fallback, and JSON rollback.

Build APKs and run associated tests on GitHub only. Report the exact source commit, workflow, package, variant, certificate, and checksum.

Clearly distinguish:
- Implemented and verified.
- Implemented but awaiting physical testing.
- Dependent on backend deployment.
- Unsupported on particular hardware.
- Still requiring an owner decision.
Passing tests alone do not establish good design. The final experience must reflect the owner’s composition, navigation, and visual hierarchy—not merely contain the requested controls.