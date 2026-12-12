# Prime-style TV update: verification and device handoff

Baseline: tested preview source `2d743a03b9c4064584906ffd34ea8fd75d162dc2`, with the latest documentation at `958071fa79a4d3875b0cf5a1b8cdb88656e37005`.
Isolated branch: `design/prime-tv-20261020`. Other builder branches and the separate phone project remain unchanged.

## Owner acceptance reference

The owner requests 95% similarity to Prime's television presentation, retaining Enjogerere identity and existing product rules. This is a visual acceptance target, not a measured completion percentage.

Recordings inspected: `208425.mp4` (70.48s, SHA256 `02f0445ff2697f5efe6d70231ed2984101e1e09550b884ab47c46852594c27c4`), and `208427.mp4` (60.27s, SHA256 `93372bd73ebe5bace052e3a54868d24f05e3ff13e47c7a28666df679f166eca7`). They show landscape shelves, a compact left navigation, Home/Movies/TV navigation above the cinematic scene, and rows moving through a stable leading focus anchor. Layout was compared against extracted frames; no device performance measurement is inferred from those recordings.

## Implemented scope

- Home cards use landscape geometry regardless of the backend's poster layout hint, without changing backend shelf order. Channels retain their navigation behaviour. Home tab labels use the existing API menu entries.
- Horizontal scrolling moves the selected card to a fixed leading anchor, including the last card. Vertical shelf selection moves the selected row to a consistent viewport position. Selection memory still follows content IDs.
- Guest screens show the sign-in hero. Menu and direct page routing protect sections; providers and the API client suppress unsigned section requests. Late section responses are discarded after logout/account switching. These are client guards; no server deployment or new server-side authentication mechanism is claimed.
- Movie and series navigation have distinct icons. Details expose a remote-accessible Read more/Read less control and place the section actions below the main scene. More like this uses episode-style landscape rows with text alongside the artwork. The full row, including text, receives the focus highlight and scroll reveal.
- TV Episodes use landscape thumbnail rows with titles, descriptions and progress, with the existing subscription/rental/player handoff retained.
- QR is the primary Login presentation, with illustrated phone instructions and a visible phone-number alternative. It opens the existing `/tvactivate` web route; users sign in and enter the displayed code. No code-prefill or new web authentication route is fabricated. Refresh and existing TV authorization polling remain in place.
- Shared TV colours and action typography are aligned. Inter is the bundled typeface; exact proprietary Prime font metrics are not claimed.
- VJ work is excluded. Optional intelligence remains invisible. The player engine and purchase/entitlement logic are unchanged.

## Automated evidence

The branch workflow enforces Java 17, analyzes the TV project, runs the integrated tests and produces actual Flutter renders with synthetic catalogue artwork. New coverage checks stable Home focus, off-screen related-card reveal, long-description expansion, QR/phone navigation and guest/logout request isolation. A separate actual-Episodes widget test checks scrolling to later episodes. The final run and test count are recorded in the APK handoff.

Rendered fixtures establish geometry and navigation. They do not establish live login, real image-network performance, hardware decoder behaviour or input latency.

## Physical-TV checklist

- [ ] Signed out: select Movies, TV Shows, Channels and Search. Protected catalogue sections must require login; Home retains its guest scene.
- [ ] Sign in: scan the QR, authenticate on the phone, enter the displayed code and confirm the TV session. Test Refresh and the phone-number alternative. Verify the phone activation environment matches the TV API environment.
- [ ] Home: all section cards are landscape. Hold Left/Right; the row moves under a stable selected position, including its end. Hold Up/Down; selected rows never remain below the screen.
- [ ] Navigation: Home/Movies/TV tabs, sidebar, OK and Back work without touch. Returning from Details restores the same title and scroll position.
- [ ] Details: long synopsis expands and collapses. Episodes, More like this and Cast are below the main actions. No customer-facing intelligence branding appears.
- [ ] Related/Episodes: move several rows down and back up. Artwork, text and the entire focus outline stay visible. Cast remains fully remote-accessible.
- [ ] Playback: retain login/subscription/rental checks; start with cold artwork, seek, open every options dialog, switch episodes and return. Check for flashes of Details beneath the player.
- [ ] Logout/relaunch: protected shelves do not remain visible and cannot be restored from a previous account's cache.
- [ ] On a low-spec TV, check held-key responsiveness, slow-network artwork, preview shutdown and memory stability. Record device/OS, build SHA and the exact failing step.

The owner performs physical-TV acceptance. This update does not assert production readiness or measured 95% resemblance without that review.
