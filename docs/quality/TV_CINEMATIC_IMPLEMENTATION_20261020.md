# Cinematic TV implementation — 2026-10-20 (Kampala)

Owner approved design and APK delivery in chat. Work stays on design/tv-cinematic-review-20261019, based on 993ce70e2518d80196dc0d1cec0692b48203749a. Reference: romano 471d8f81ea5119f0d059819bd16cd1997491d0cb. Worker branch heads were independently re-read and unchanged.

TVHome owns remote focus outside widget builds, accepts arrow repeat while suppressing repeat activation, remembers shelf selections by content ID, skips unsupported/empty rows and retains mounted route scroll state. HomeProvider adds one TV-only atomic transition to avoid exposing a new row with an invalid old item index. SideMenu is an overlay with one remote focus owner and explicit Right/Back restoration. Home Android Back dismisses navigation, returns from shelves to the hero, then offers the existing exit confirmation. The confirm callback and normal account/detail/player routes remain authoritative.

Playback/API files, startup, phone code and backend contracts remain unchanged. Shared HomeProvider changes are additive TV focus publication plus redundant-notification guards; shared shelf/dialog changes concern focus, semantics, scroll persistence and reduced motion. No reference video preview or second decoder is introduced. Hero metadata does not render internal classification fields. Inter is bundled with its OFL license at a pinned upstream revision so the TV UI can display its type without a font download.

The new .tvpreview package installs beside the normal app and the prior test package. Existing Java 17/AGP packaging fixes are reused through a TV-only wrapper. No production deployment or merge is performed.

Acceptance requires passing interaction tests, inspected actual full-shell Flutter renders and a green Java-17 APK build with a checksum. Hardware performance and real account/payment/playback verification remain owner device checks; no synthetic capture is presented as hardware evidence.
