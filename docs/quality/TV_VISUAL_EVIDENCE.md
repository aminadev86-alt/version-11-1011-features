# Reproducing the cinematic baseline

Branch: design/tv-cinematic-review-20261019.
App UI under test is pinned to 3fe3af13f2330cf0c19173b158290801255d0ebd; this branch currently adds documentation and a capture harness only.

Run the **TV cinematic visual audit** workflow, or, with Flutter 3.47.7 and the test Inter fonts bundled as described in that workflow:
```sh
cd enjogeleletv
flutter pub get
flutter test test/tv_cinematic_capture_test.dart --update-goldens --reporter expanded
```

The workflow produces guest and signed-in TVHome captures at 1280x720, devicePixelRatio 1. Images use deterministic synthetic mountain/sunset artwork drawn in Dart, fictional titles, injected catalogue provider data, mock Firebase configuration and mock local preferences. No real account credentials or live catalogue API requests are involved.

Scope: these are actual renders of the existing **TVHome body**, with its existing shelves and hero. The outer Home route, SideMenu, real sign-in, backend authorization and player are not exercised. These images must not be presented as device captures, complete app-shell verification, or the redesigned app. Guest data deliberately includes shelves to expose whether the existing widget leaks authenticated catalogue state into its guest presentation.

The SVG direction is an annotated design diagram, not a Flutter render. Neither the diagram nor these baseline captures approves release readiness. Add separate reviewed renders and interaction tests for the new composition after design approval.

Hardware verification is separate: capture real 720p/1080p output, exercise only a physical remote, verify Back and restored positions, and measure frame timings/memory in profile mode on low-end hardware. A successful debug widget capture cannot establish 60fps or decoder performance.
