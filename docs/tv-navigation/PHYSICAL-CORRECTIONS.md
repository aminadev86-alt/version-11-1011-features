# Consolidated physical-test corrections — 28 October 2026

Owner's latest instructions supersede earlier moving-canvas/sidebar acceptance. Keep five landscape cards across Home, preserve hero copy, reduce page/action/dialog containers, and keep content focus anchored while content translates. Toolbox labels overlay shadowed glass; opening it never displaces the hero or shelves.

## Implementation

- `TvAnchorScroll` centralizes content translation, reduced-motion jumps and drag settlement. Home and catalogue rails use one remote input owner and one stationary selection frame. Search results use the same owner for both grid axes. Excluded card descendants cannot become a second remote traversal system.
- Search categories remain at the top while idle, category selection opens contextual browsing, and typing replaces categories with results. Selected artwork paints behind the entire page, including keyboard and results. More like this and Cast likewise paint their backdrop outside padded content.
- Home enters its first available content rail automatically; Up enters top tabs. Toolbox return preserves the selected item. Settings handles Back/escape explicitly, exits profile editing before leaving the page, restores input after dialogs and shares its renderer with My Profile. Watchlist's competing renderer is removed. Search and Store restore their own input owner after toolbox return; empty Watchlist remains escapable.
- Smaller profile/avatar/action/dialog dimensions and fitted focused action names retain enlarged-text support. Five-card Home geometry is shared between painting and offset calculations.
- Operational QR and TV code remain positioned inside the scanning animation. Login uses matching blue tones and concise camera copy. Existing phone/web activation and device-limit checks are preserved.
- Owner-authorized29October pause view uses the current content poster, title/logo and one secondary detail (episode metadata, otherwise short description); no text-only glass panel. Controls sit at the bottom safe margin. Playback position changes rebuild elapsed time and provisional seek target.
- Disk-first artwork caching and account/Kids isolation from the verified previous candidate remain intact.

## Boundaries

Installed-phone one-tap approval is not enabled by a TV-only APK. The inspected phone/web clients still require code entry. The backend already checks device limits; companion app-link/approval changes require their own release-to-source mapping and review. Do not advertise instant approval as working.

Recovery/APK download remains documentation only, as explicitly selected by the owner. No installer permission, update endpoint or production deployment is added. Existing Admin Studio is a review implementation, not a verified deployed service. JSON changes are bounded by supported renderer components; arbitrary native behavior still requires a build.

GitHub tests and renders do not prove physical D-pad timing, actual artwork/network startup, decoder behavior, RAM, brightness or visual preference on the owner's TV. Deliver one independently verified APK after all required GitHub checks pass, with its exact source, workflow, package, variant, signing certificate and checksum.
