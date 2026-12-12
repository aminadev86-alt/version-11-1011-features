# Glass TV preview — 2026-10-20
Scope: user-approved glass treatment on TV navigation, hero actions and confirmation dialogs. Source: 2832140f43e25cfe2eee055a14c59aa231ef5533. Cinematic reference remains romano 471d8f81ea5119f0d059819bd16cd1997491d0cb.

[Green Java 17 workflow](https://github.com/Tukei1/TV-and-Phone/actions/runs/39360777352).
[APK, checksum and package inspection](https://github.com/Tukei1/TV-and-Phone/actions/runs/39360777352/artifacts/12237662615).
[14 independently inspected Flutter renders](https://github.com/Tukei1/TV-and-Phone/actions/runs/39360777352/artifacts/12237595962).
[Normalized reviewed source](https://github.com/Tukei1/TV-and-Phone/actions/runs/39360777352/artifacts/12237511185).

Verification: job 118426307187 reports 00:24 +32: All tests passed! Java 17.0.20.1 was enforced. Analysis reports zero errors, one existing unused player field warning and 60 informational findings. It is not warning/info-clean.

Existing remote tests pass with glass styling: held arrows, visible focus bounds, shelf memory, pagination deduplication, route/scroll retention, menu return, exit dismissal, enlarged text and reduced motion. Added coverage verifies opaque high-contrast chrome, disabled blur and focus restoration. An initial rendering failure exposed border insets and intermediate menu expansion overflow; the corrected source uses a foreground border, original outer width/padding animation and a stable BackdropFilter subtree. Tests passed after that correction.

All 14 screenshots were inspected at 960×540/1280×720, including high contrast, enlarged text, focus, navigation and dialog. These are actual Flutter renders with synthetic catalogue data/artwork, not hardware/live-service evidence. Glass blur is clipped to the expanded navigation/dialog; hero and shelf scrolling do not enable blur. The inherited full-screen dialog blur was replaced by a dim scrim and local frosting. Performance improvement is not claimed without device measurements.

Downloaded ZIP digest matches GitHub: c0496fb06f1c405c285fe412cd4d7268056459a2e309b9b775fe783fda7b2d38.
Extracted APK SHA-256 matches SHA256SUMS.txt: 2e1b6a781a767356db41c7c1e85a4fb06f8aad324faeb8259177270c2484ecb1.
APK size: 149306437 bytes. The binary passed the packaging verifier independently after download: com.enjogerere.app.tvpreview, TV launcher, landscape, ARM32/ARM64 Flutter runtimes, bundled fonts/license. Minimum Android SDK remains 24.

## Installation defect — open, build/systems owner
The preview signing cache missed and its post-job save failed because the configured path did not exist. APK v2 certificate comparison confirmed different certificates:
- Previous preview: 4457a2d14c44ff03620264fa8e0aa22ffd0e6d22703f60451ab5e2deb7f38f0c.
- Glass preview: 2e68e5ab510a851c5a8b9e827923afab5c8bc85be6a0b6752c4bf0e0504b2082.

This APK cannot update the previous preview in place. Uninstall only Enjogerere TV Preview, then install this APK and sign back in. Normal Enjogerere is a separate package and stays installed. The user was explicitly informed before delivery.

Before another preview build, provision/restore the preview-only keystore at an explicit cache path, wire debug signing to that exact file, require the file to exist, verify cache-save success and compare certificate fingerprints across builds. Do not publish the private key or reuse production signing. Recovering the previous preview key is not established.

API, startup, player, phone and backend sources are unchanged by this glass increment. No production merge/deployment was performed. Physical-TV blur/scroll performance, live account/entitlement/playback flows, golden baseline enforcement and inherited native ABI filtering remain open under TV_CINEMATIC_CHECKPOINT_20261020.md. Production release is not approved by this preview checkpoint.
