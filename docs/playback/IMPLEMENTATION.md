# Playback engine handoff — 2026-10-18

Repository: Tukei1/TV-and-Phone. Branch: playback-engine-20261018.
Base: UI commit 422697e6a13d4296d988f6a386a6724b9e9d030f (PR #1).
This branch preserves that worker's completion event and does not edit their branch.
Review playback changes against tv-ui-stability-20261018; integrate UI first or
rebase the playback-only commits after UI lands. Do not independently merge the
same UI patch twice. No production deployment or Play upload is included.

## Architecture and ownership

`packages/enjogerere_playback` is the shared TV/phone engine boundary. The state
machine is the command/lifecycle authority; it observes decoder status and
serializes replacements. Legacy overlays retain a video_player controller view
for rendering and existing progress/subtitle integrations. They must not allocate
replacement decoders independently. New remote integrations use PlaybackEngine,
never route directly to the widget's controller.

TV and phone use the shared session. Phone IMA and cast behavior remain in the
phone overlay; initial media preparation stays after its existing device gate.
Incoming Activity interruption pauses without automatic foreground restart.
Replacement captures position and desired play/pause state, awaits release, then
initializes the successor. Exit invalidates pending work. Phone PiP positions are
milliseconds. TV periodic legacy resume reporting is bounded; exit waits at most
two seconds for its legacy server write.

## Engine choice

Keep video_player / Android Media3 1.9.2 as primary. Native codecs are ordered
hardware first. Initialization fallback uses available platform decoders;
`fallback_enabled` additionally permits a single software-only MediaCodec retry
after a decoder failure. The old decoder is released first. This does not bundle
FFmpeg, mpv or VLC and cannot create a missing HEVC/DTS decoder. Software fallback
is disabled by default and cannot bypass DRM or security caps.

Media3 is the smallest integration change to the existing app and retains ABR,
Android audio focus and Widevine integration. media_kit/libmpv and libVLC remain
alternatives if the physical corpus proves missing codec coverage; adding their
native binaries requires size/license verification and surface integration.
No exact APK size or device-performance claim is made without a measured build.

## Native extension

Both Android outputs consume bounded buffer profiles. Low-RAM devices cap
compressed sample buffering at 8 MiB and 15 seconds; other devices cap at 32 MiB
and 60 seconds. These are ceilings, not process-RAM measurements or reserved RAM.
Profiles come through a one-use, expiring nonce consumed inside the local plugin;
the nonce header is stripped before network requests. All remote requests,
including HLS segments/keys and external text subtitles, require HTTPS; redirects
cannot downgrade protocols. Offline file/content sources use a separate local
asset path. No certificate bypass is introduced.

The optional `enjogerere/playback` bridge provides capability enumeration,
configuration, track selection, text cues and first-frame/dropped-frame/decoder
metrics. Probe results describe advertised capability, not proven playback.
Widevine license URI/headers are ephemeral optional hooks; no license credentials
are compiled into source. HDR/Dolby Vision remain device-dependent; prefer a
backend SDR rendition when unsupported. Frame-rate matching and Watch Next are
not implemented by this patch.

## Picture and subtitles

Fit, fill/crop, stretch, original, 16:9, 4:3, 21:9, custom and zoom share tested
geometry. Crop is represented by clipped zoom plus bounded pan, not re-encoding.
TV has D-pad/touch settings for zoom, pan and custom ratio; A cycles picture mode.
Phone's picture button cycles modes. Mode/settings persist under the current
account key. Profile/title-specific persistence requires the real profile key;
no client-generated profile identity is introduced.

Only video is transformed; captions remain in an inset overlay. The Android
video_player value supplies normalized dimensions; geometry tests also cover
pixel aspect and rotation normalization. Both clients expose native multi-audio/embedded-subtitle and adaptive-quality menus.
Native text cues support embedded text;
external SRT/WebVTT/ASS/SSA selection infers MIME from the URL path extension.
Signed URLs without a subtitle extension need explicit backend MIME metadata.
ASS layout/fonts/effects and bitmap subtitle rendering are NOT guaranteed; the
current Flutter caption bridge renders plain text. This is an explicit release
limitation, not claimed full libass support.

## Backend and integration contracts

`PlayerConfig.parse` accepts Integration PR #2's schema_version `1.0` envelope,
merges defaults → global → profile → title, then caps/kill switch. Bad fields retain
previous safe values. Expired/incompatible envelopes use local defaults. Unknown
keys are ignored. New controls, picture, language, buffer/ABR, seek, next-episode
and marker fields are typed/range-checked; the existing candidate schema only
lists a subset and needs Integration-owner review of these additive fields.
`emergency_disable` selects conservative defaults and disables fallback/autoplay.

Backend's numeric `schema_version: 1` player response is a DIFFERENT envelope.
`LunaPlayerOffer` is an explicit adapter for its source/profile/position contract;
it rejects stale/insecure sources and selects conservative startup within caps.
Do not pass that response directly into PlayerConfig.parse. The backend worker
owns bearer issuance, URL refresh and entitlement. TV exposes an optional
refreshSource callback; a 403 is not automatically treated as expired entitlement.
No caller may use a user_id or legacy Api-Token as proof of Luna authorization.
No new endpoint is enabled until the real bearer adapter and producer/consumer
fixtures are verified.

Resume currently preserves the existing Continue Watching service; Luna resume
has revision/idempotency semantics and must not replace it until the Backend/UI
migration is verified. Title config is not inherited into the next episode.
Completion bridge remains decoder-confirmed final-episode completion in the UI
worker's complete-season launch path. Back is not completion. Autoplay next
countdown defaults OFF unless enabled by validated config. Validated intro/recap markers render explicit skip buttons in both clients when
the corresponding control is enabled; timestamps are never inferred. Seek-preview
sprites remain pending a backend descriptor and UI integration.

## Phone remote and telemetry

PlaybackRemote accepts a verified-session authorizer and durable atomic
RemoteLedger. Messages are expiring, sequenced, bounded and cannot select URLs.
The ledger must atomically claim before action, survive restarts and persist
results; the test fake is not a production ledger. This is an execution adapter,
not a deployed relay or new pairing service. Existing activation is not remote
permission. Relay pairing/session issuance, TV approval and both-screen transport
are blocked on the Backend/UI contract and remain disabled.

QoE callbacks and an account-scoped bounded queue are available. No collection is
enabled by default. Limits: 100 events, 1 MiB, 24 hours, max 20 per batch, stable IDs,
allow-listed fields, no raw URLs/tokens/exceptions. Clear on logout. The queue is
in-memory; durable persistence/consent/identity and wire-envelope mapping are owned
by the authenticated transport adapter. Integration's retention/batch policy and
Backend's different policy require explicit reconciliation before enabling.
Native first_frame_ms is actual renderer observation; startup_position is a
separate position-observed metric and MUST NOT be called first-frame time.
selected_video_bitrate is not measured average network bitrate. Upload, native
crash capture, abandonment delivery and admin display remain integration gates.

## Verification and remaining device gates

Run `dart packages/enjogerere_playback/test/core_checks.dart` for fake-driver
state/config/geometry/retry/fallback/remote/queue/offer checks. Flutter tests verify
that all picture modes retain the video surface. CI analyzes both clients and
compiles the actual plugin in an isolated Android probe app. It does not produce
a signed Enjogerere release binary or run a physical decoder.

Generate reproducible synthetic fixtures:
`python3 tools/playback/make_corpus.py /tmp/enjogerere-corpus`
Local ffprobe verified five MP4/MKV fixtures, including HEVC 10-bit/AC3, MP3/AAC
multi-audio, SRT/ASS, E-AC3 and anamorphic video; HLS ABR and broken MP4 are generated.
These are structural checks only. Host fixtures on authenticated/trusted HTTPS
for device tests. A rolling HLS live fixture, DTS, real HDR/DV and representative
customer MKVs must be added to the lab corpus before release.

Required hardware: 1–2 GiB TV box, mid-range TV/streamer, Android phone. Record
model/SoC/Android/RAM/build SHA and ffprobe stream properties. Test: good network,
1 Mbps cap, 300 ms RTT, packet loss/disconnect, expiry, seek, tracks, each scaling
mode, subtitles, incoming call/background, 30 episode switches and two-hour play.
Collect Perfetto/adb gfxinfo plus process/native/graphics PSS. Proposed gates:
good-network p95 first frame <=2 s; p95 control response <=100 ms; no sustained
memory growth after warmup; no reproducible overlay frame-drop regression.
Performance budgets, APK size, physical playback and live telemetry are NOT YET
VERIFIED. No 100% completion or release approval is implied by source/CI success.

### Additional lifecycle verification

Shared sessions reject play while interrupted and never auto-resume on foreground.
The Android MediaSession is created only for core-owned playback profiles, released
on Activity interruption and recreated without playing on foreground. Audio focus
and becoming-noisy handling are native; no background service is introduced.
Backend bitrate/height caps are applied before preparation; manual embedded-track
selection cannot override them. A conservative initial bandwidth estimate starts
ABR at 800 kbit/s; it is an estimate, not a measured customer throughput.
HTTPS JVM tests reject child HTTP/file/credential-bearing requests before I/O.

### Device capture command

`python3 tools/playback/measure_device.py --serial YOUR_ADB_SERIAL --package YOUR_VERIFIED_PACKAGE --seconds 7200 --output /tmp/playback-device.json`

This read-only sampler records model/SoC/Android, process PSS every 15 seconds and
gfxinfo while you perform the manual corpus/episode/lifecycle scenarios. It does
not install, launch, clear logs, alter network settings, or declare success. Its
first-frame field stays null until renderer evidence is supplied. Verify the
package/build SHA first; do not confuse the TV and phone package identities.
