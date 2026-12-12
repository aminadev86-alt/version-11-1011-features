# Roman playback alignment — 29 October 2026

## Selected implementation

Preserve the existing cinematic Flutter player and Android API24 support. Implement behavior in the existing shared engine rather than importing the GPLv3/API26 OWN TV engine. Reference repositories inspected: ahXN00/OwnTV 33a553d and OwnTV_Core b57837a. No OWN TV source was copied.

## Changes

- Detect a decoder whose position stops advancing even while it reports playing without buffering. A separate progress_timeout_ms (default45 seconds, configurable1–120 seconds) leads to bounded recovery. Pause, background, seeking and genuine progress cancel/reset deadlines appropriately.
- Preserve safe initialization error categories even before a controller error value exists. Decoder fallback can run when explicitly enabled, and access denial cannot become an indiscriminate network retry.
- Clear pre-failure progress evidence; dismiss recovery controls and report automatic recovery only after fresh position progress. Preserve remote focus and prevent duplicate manual retries.
- Show queued versus backend-acknowledged support reports beside the attempt reference. No receipt claim is made before the entire batch is acknowledged. Receipt state is bounded and cleared on logout/opt-out.
- Include version plus build number in reports. Include source frame rate, requested playback speed, resolution, bitrate, position, decoder and Android API level in safe native metrics. Source frame rate and position are not proof of rendered-frame smoothness or audio synchronization.
- Send registered device_id with content_detail, season-episode and shorts-episode requests, retaining user/content identity. Roman remains the configured origin.

## Playback capability coverage

| Capability | Evidence / limit |
|---|---|
| Existing cinematic UI, remote recovery, seeking, resume, quality, speed, picture modes, tracks/captions | Existing implementation retained; regression/build and physical acceptance are separate |
| Hardware-first decoding and optional software-only fallback | Existing native codec policy retained; no new libmpv/FFmpeg decoder capability |
| Startup / rebuffer / frozen-position recovery | Shared engine regression tests added/retained |
| DRM and media headers | Existing driver plumbing retained; no claim of real-license acceptance |
| Roman source selection | Device identity added and HTTP adapter regression verifies origin/fields |
| Authenticated diagnostics, offline replay and support receipt | Client tests verify stable replay and whole-batch acknowledgement; owner-approved single synthetic HTTPS ingestion accepted202, stored with authenticated identity, and rendered in admin timeline |
| Platform native crashes | Existing Dart reporting cannot report after process death; platform crash-report integration remains separate |
| OWN TV libmpv codec coverage, automatic engine switching, auto frame-rate matching, PiP/multiview | Not imported; no claim of 100% OWN TV feature parity |

## Testing handoff

Install only the independently verified GitHub TV preview APK and sign in once to obtain a Roman-scoped reporting grant. Check normal playback/speed/audio/picture; lose network, observe bounded error and D-pad Retry/Back; check the shown support reference in Roman Player / Frontend Logs. Confirm queued becomes received after reconnection, with the same attempt and a recovery event after actual progress. Repeat retry and background/resume. Physical decoder, smoothness and account compatibility remain owner acceptance gates.

Production backend remains d6a5c6b; this client change requires no new backend endpoint or schema. Unauthenticated public collector/dashboard checks returned401. Fresh owner-approved synthetic HTTPS ingestion passed:202/accepted1, stored identity verified, admin timeline rendered. Reference5d9b9b78-5eb7-47f8-9eb1-e56fcf649d56. The labelled event is retained; no purge/deletion ran. This verifies transport and dashboard behavior, not playback on an installed TV.


## Final validation checkpoint

App implementation94b38f7c1b5965322e08e96f0f5c49654e40a0fd. Local132 TV tests passed, one external fixture skipped, using the repository workflow's --update-goldens setting; generated captures are not approved visual regression baselines.78 core checks and11 shared recovery tests passed.10 focused identity/recovery/reporting tests passed. Analysis completed under the existing non-fatal advisory policy;220 advisories remain. Credential boundary and diff checks passed.

GitHub APK run40899050697 and playback40899060783 failed before job steps executed; no build log or APK was produced. Annotation access returned403. Runner/account startup cause remains unverified. Do not substitute the earlier preview APK or claim a new build. The physical-test handoff requires a successful GitHub build and independent artifact identity/signature verification first.

## Follow-up: Auto sizing, identity refresh and captured native crash

TV startup now ranks available labelled renditions by physical display height and respects the configured height cap, rather than taking the first catalogue entry. Adaptive Auto manifests retain native adaptation. Auto picture mode scales against the actual viewport while preserving the complete frame; legacy TV Original-size preferences migrate to Auto, while new explicit Original choices and phone legacy preferences remain intact. Removed the misleading1920×1080 label from the16:9 aspect control: changing aspect mode is not a stream-resolution change.

Profile refresh clears stale display state and rejects responses for a different account or a superseded request. Valid current-account responses update the cached label. Confirmed source chain: get_profile.full_name → ProfileProvider → Settings, plus username storage. Roman account2024 now has Play Reviewer. Byamukama/Arthur was not found in selected current TV preferences or current Roman/main account2024 names; an exact historical origin is not proven and must not be asserted as a confirmed cache cause.

Nine focused startup-quality/profile/recovery tests passed; three Auto geometry/migration tests and79 core checks passed. No follow-up code was installed.

At20:45:50–54 Kampala the existing debug ARM32 TV preview crashed in Dart virtual_memory_posix.cc:85 with mmap failed:1(Operation not permitted), SIGABRT. Installed APK SHA25618484cb73fa8be1da6959176852bfe900897a7c55fa117a6e683c02dff39e39d. TV is Android11/API30, approximately929000kB RAM, ARM32 only. Kernel lowmemorykiller activity immediately precedes/concurrs with the crash; Android last reported PSS395MB/RSS219MB, native-crash reason/status6. Resource pressure is strongly implicated; a specific allocation leak, memory-limit root cause or debug-runtime cause is not established. Current auto/profile edits were uninstalled and cannot be the cause. No crash fix is claimed. Original-source testing continues with Roman online remux disabled.

## Search resource investigation — 29 October

Owner reports the crash is reproducible around Search. Treat Search as a concrete reproduction lead, not an established leak root cause. Inspection found stale result generations were ignored but transports/parsers could overlap without a bound; SearchProvider is app-scoped and retained the last result graph after route disposal. Added one active loader with newest-generation coalescing and explicit route-exit release/invalidation. No source identity changes are needed to investigate this path; retain artifact identity only for comparison traceability. Added regressions for40 rapid edits, page exit with pending work, and disposal without late notifications. Exact physical trigger and memory-cycle comparison remain pending. Existing image cache/decode sizing, listener cleanup and lazy grid are already bounded in source; no confirmed image/decoder leak is asserted.
