# TV player reliability — implementation

Owner approved Improved_code's current UI on 25 October 2026; see root BUILD-BASELINE.md. No home/search/catalogue layouts are changed.

Changes: one runtime/initial recovery path with Retry focus, explicit Back and sanitized category/support reference; duplicate manual-retry guard; separate initialization/startup/rebuffer deadlines, canceled on pause/background/replacement/disposal; coalesced hold/release seek targets and play/pause intent restoration; existing authenticated frontend collector contract restored with bounded offline records, secure grant storage, origin binding, redirect rejection and logout cleanup. Native decoder/first-frame/drop/buffer observations are polled at startup and at most every 30 seconds while foregrounded; position progress is not labelled first frame.

The original frontend collector accepts these support fields and native observations as sanitized detail on a playbackProgress event; this does not add a server metric schema. Records are accepted only with the existing scoped login reporting grant. Missing grants mean no upload, while local support references remain visible. A 202 response must acknowledge the entire batch through accepted+duplicates before removing stable event IDs. Existing API credentials and user IDs are not substituted for reporting authorization.

Verification is performed by GitHub Playback checks, including coalesced seek checks, fake-driver deadline/seek tests, recovery-focus widget test, offline reporting tests, existing TV regressions, analysis and selected native JVM tests/probe build. Results and exact candidate source will be recorded after CI. No installed TV artifact or production signing is implied by the isolated plugin probe.

Owner acceptance still required: remote-only startup/runtime Retry and Back, unreachable source and network loss, short/held/repeated rewind, pause during seek, background/resume, tracks/scaling and sustained playback. Confirm an authenticated real device event with its support reference in the existing admin timeline before claiming end-to-end reporting. Production Play source/signing and a device candidate's certificate remain separate release gates.

Deferred: full Luna offer codec/DRM/header mapping; native construction-failure cleanup investigation; optional engine alternatives; Player Lab orchestration. This change does not claim those larger workstreams complete.
