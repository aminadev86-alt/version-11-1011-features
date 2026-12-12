# JSON presentation and administrator studio contract

## Ownership and scope

TV presentation JSON is a separate versioned document from catalogue payloads and player-engine configuration. Native code, renderer components, authentication, entitlements, account/Kids scoping, trusted update validation and API authority remain compiled and tested. New native functionality still requires an APK. Labels, tokens, layout composition, artwork mappings, approved navigation, visibility and section order within supported components do not.

## Schema v1

The executable v1 envelope is schema_version, renderer_min/max, revision, audience(adult/kids), rollout(integer percentage), tokens, pages, labels, hidden and artwork. Publication state and actor/history live in backend records, outside the client document. No support-update field is accepted. The bundled assets/ui/presentation-v1.json and client TvPresentation.slots are the exact current contract; the backend validator mirrors them. Page component lists select registered compiled components. JSON cannot introduce executable actions, routes, API methods or native features.

Implemented composition bindings currently cover Home layers, Search groups, shared catalogue/results, Episodes, Details primary content, Cast person/filmography, account and Settings groups. Home and shared rails consume card width, spacing, focus and artwork bindings. Player title/seek/actions now use registered composition slots and skip hidden zones during remote traversal. The lower Details section row has a group visibility binding, but its bottom position remains compiled and is not freely repositionable in v1. Dedicated device checks for player-zone edits remain required. A full generic screen authoring studio is not delivered by this allowlisted v1 renderer.

Layout uses one960×540 logical reference with bounded scaling for1080p; safe margins and large text are renderer responsibilities. Constraints reject NaN, negative or excessive dimensions, unsupported actions/components, unknown schema versions, invalid color syntax, oversized strings/documents, duplicate IDs, invalid audience and out-of-range rollout. Keys that would change auth, payment or entitlement policy are rejected.

## Delivery, preview and resilience

Load a bundled baseline first. Fetch only from the existing authenticated/trusted service contract; validate schema and renderer compatibility before replacing runtime presentation. Persist one active and one previous validated document with a validated revision. A fetch or validation failure keeps the last-known-good document; corrupt persisted data falls back to bundled config. Adult config must not substitute for Kids config. Do not change the focused component mid-keypress; apply compatible changes at a route/frame boundary and preserve stable component/item identity.

Admin Studio keeps immutable revision history. Draft editing and validation are distinct from publishing. Preview-on-device uses an expiring device-scoped preview selection, not a global published overwrite. Publish records actor/time/base revision, rejects a stale edit lease, selects cohort percentage, and can roll back to a previously validated compatible revision. Rollback creates an auditable revision; it does not erase history. A config can be withdrawn immediately, with fallback behavior explicit.

Studio preview must show960×540 and1920×1080 viewports, grid/alignment guides, focus anchor, type/card/spacing tokens and normal/focused/loading/empty/error states. Preview fixtures are labelled synthetic and cannot impersonate live membership or content facts. JSON export/import and schema errors must be usable without inspecting server logs. No unauthenticated write endpoint.

## Recovery/update entry — required owner note

Provide a discreet Support entry with admin-controlled visibility and an explicit support activation gesture documented for the owner. It is not an authentication backdoor. An update manifest may contain approved HTTPS URL, package, version code, min SDK, SHA256, expected certificate fingerprint, release notes and withdrawn status. Backend source URLs are restricted to administrator-approved hosts; client rejects userinfo/non-HTTPS/mismatched package/downgrade/hash/signature. Validate the downloaded APK before opening Android's user-confirmed installer. Never silently install, uninstall, erase data or bypass unknown-source consent. Recheck withdrawal before download and before installation handoff. If no supported installer capability exists, offer the approved download handoff and report the limitation instead of faking installation.

## Hardware acceleration and brightness

Inspect actual driver/ExoPlayer support. Report hardware codec capability and current decoder facts read-only unless a tested native selector supports changes. An enabled-looking switch without driver behavior is forbidden. Window brightness is distinct from panel backlight: use only supported native window APIs and restore the prior window setting on player exit; device-level limitations remain explicit.

## Status

This file specifies required implementation and verification, not completion. Persist draft/publish/rollback, renderer/LKG, admin authorization and update validation tests before claiming those features delivered. Backend deployment and physical performance/acceptance remain separate evidence.

## Owner decision — recovery/download, 28 October

Owner explicitly selected: **Keep download/recovery as documentation only for now.** Do not add an APK installer, installation permission, hidden download endpoint, or production self-update path in this pass. Future distribution design must distinguish a separately distributed support build from the Play build. Google's current permission policy prohibits ordinary self-updates using REQUEST_INSTALL_PACKAGES: https://support.google.com/googleplay/android-developer/answer/16558241?hl=en&rd=2.

Native app-window brightness follows Android WindowManager.LayoutParams.screenBrightness semantics (negative means system preference,0–1 means window override): https://developer.android.com/reference/android/view/WindowManager.LayoutParams. It does not establish TV panel-backlight support on every model.

## Review evidence

Backend Studio draft: https://github.com/aminadev86-alt/romano/pull/17, initial source88dd4fc1c65ea377c63c261b8c0e3166a6768be3, stacked on Search editor PR16. Contract checks40621763718 and40621788985 passed, as did Search editor checks40621788968. These checks do not yet establish a deployed authenticated admin session or device preview integration. Existing authadmin behavior was inspected; the new Studio controller adds an explicit Auth::guard('admin')->check() boundary to protect AJAX requests.

Browser preview is explicitly synthetic and does not claim pixel parity with Flutter. Device-scoped preview is the actual-renderer review route. Complete renderer coverage is tracked separately; unsupported controls must not be advertised as remotely editable.


Latest backend integration verification: source5e3d7ae346e0dc0afc3a21807070c42efae0e39e passed Studio contract/Laravel integration run40622941010 and40622945511, and Search checks40622945621. Follow-up6130b1a980edb17b46430d3d424103ef5c3bdf14 fixes composition import validation against the renderer allowlist; its CI is separate. No deployment has been performed.


## Verified client checkpoint — 28 October

Final app source df93385 (full SHA in delivery evidence) passed GitHub TV build/render run40643515897 and playback/native probe run40643521601. Actual captures cover both TV sizes with enlarged text, restored toolbox position and live card-width/spacing edits retaining the selected item and focus. The shelf uses explicit item extents; reduced-motion scrolling jumps immediately. Home card titles wrap/fit; Cast no longer duplicates the selected portrait. Native Android application compilation completed in the APK build. These checks do not replace physical decoder/brightness/RAM/frame-time tests.

Studio source6130b1a980edb17b46430d3d424103ef5c3bdf14 passed runs40627597211,40627602323 and40627602325. It remains draft PR17, not deployed. Browser preview is synthetic; authenticated live Studio/device-preview acceptance is outstanding. Recovery/download remains documentation only.

## Poster loading mode

Optional JSON field `artwork_loading`: `reveal_together` (owner default) or `card_first`. Omitted values default to reveal together. The Studio selector saves this with the existing draft/preview/publish/rollback document, separately for adult/Kids. Card geometry, semantic labels, activation and focus remain available during loading. Successful cached/network frames or a terminal image fallback reveal the complete card; failures never leave the card permanently blank. Mode changes affect presentation only. The Studio additions are prepared locally; backend deployment remains separate and unclaimed.
