# TV controls and status system — 27 October 2026

Owner correction: reject crowded glowing controls and poor label readability. Prime Video's clarity, restrained action hierarchy and explicit content status are the visual reference. Reference reviewed: https://www.aboutamazon.com/news/entertainment/prime-video-updated-steaming-experience. This is an Enjogerere implementation; pixel-identical reproduction of a particular Prime TV/device/version is not claimed.

- Primary actions: ivory surface, dark ink, 56px minimum height, 18px semibold Inter, 8px corner radius.
- Secondary actions: solid graphite, near-white text, same height and baseline. Remote focus uses an ivory surface and narrow cyan outline; no glow, blur, gradient or scale jump.
- Section chips: 44px minimum height, 16px text, quieter selected fill. All labels stay horizontal and single-line. Parent Wrap handles insufficient width; labels never become stacked letters.
- Status badges: compact 4px corners, 14px semibold text, pale-blue availability or charcoal metadata, no focus target. At most two on a tile. Details use the same language below the title; section controls stay below the synopsis/actions.
- New movie requires tv_ui.new_movie=true and new_movie_verified=true. Full episodes requires tv_ui.full_episodes=true and full_episodes_verified=true. Strict booleans only; omitted/unverified data stays hidden. The client cannot infer completeness from a partially loaded episode list. Backend population is separate; no badges are fabricated for existing catalogue entries.
- Existing language metadata and independently verified match data remain optional. No invented HD/4K/HDR/audio availability, rankings, Prime branding, subscription claims or narrator biography is introduced.

Regression evidence: actual Flutter details captures at 960x540 and 1280x720, separate status-chip capture, equal-height/baseline/single-line/no-shadow assertions, remote activation/focus movement and metadata cache round-trip checks. Existing playback, login, entitlement and landscape contracts remain covered. GitHub-only tests/builds; owner physical acceptance remains required.
