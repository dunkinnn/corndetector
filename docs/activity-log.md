# Activity Log

## 2026-10-21: Plain-language comments for non-developers

- Every file in `lib/` now carries an "In plain words:" line under its
  technical header, describing the part in words a client can follow.
- Added the same plain wording at the points a client asks about: the four
  steps inside `DetectionService.detect`, the 0.45 leaf threshold, the
  calibration temperature, what the background pipeline does, how a scan is
  saved, and what the High, Medium and Low bands mean.
- Comments only; no behavior changed and nothing was compiled.

## 2026-10-21: Comments across lib/ and a code map

- Added a one-line purpose header to every file in `lib/` and comments on the
  error paths, so a new developer can tell which layer a failure came from.
- Commented the detection pipeline step by step: threshold constants, the
  letterbox and un-letterbox math, NMS, temperature scaling, and each
  `DetectionFailure` stage.
- Noted the gotcha that the FutureBuilder screens read `snapshot.data ?? []`,
  so a failed load shows the empty state rather than an error.
- New `docs/code-map.md`: folder map, main flows, a symptom-to-file table and
  the two log prefixes to filter on.
- Comments only; no behavior changed and nothing was compiled.

## 2026-09-27: Result photo cropped and tags cut off

- The result header used BoxFit.cover, so part of the photo (and any box in
  it) was cropped, and box fractions no longer matched what was shown.
- `ScanPhoto` resolves the photo's real shape (`fitWhole`) and reports it via
  `onAspect`; the result screen sizes its photo band to that shape, so the
  photo fills the width with no bars and nothing is cropped. Boxes are mapped
  onto the drawn photo, so they stay correct if a very tall photo is trimmed
  by the 72%-of-screen cap.
- Confidence tags now sit inside the box (top-left, drop shadow, 12px)
  instead of above it, where the photo edge clipped them.
- A tag whose box starts off-screen is pushed in, so it stays visible.
- Result photo height follows the photo: width / aspect, min 280, max 72%
  of the screen minus the status bar.
- Status bar no longer sits on the photo: its own dark strip above the photo,
  with light status icons (AnnotatedRegion).

## 2026-09-27: Confidence calibration and duplicate leaf boxes

- Client feedback: never show 100%. `confidencePercent` in
  `lib/core/confidence.dart` shows the model's own value (one decimal at 99%
  and above, e.g. 99.8%), capped at 99.9 so nothing reads 100%. Used by Home,
  the result screen, the photo box tags, history rows and alerts.

- Every scan showed 99-100% confidence while test accuracy is 89.63%
  (Potassium recall 62.5%), so the number promised certainty the model
  does not have.
- `detection_service.dart`: added `_temperature` (softmax temperature
  scaling, applied in `_calibrate`) - 1.0 until the value is fitted; steps
  in `docs/calibration.md`. Does not change which class wins.
- NMS also drops a box that is 70% or more contained in a kept box, so one
  leaf caught by two nested boxes is no longer reported as two areas.
- New `lib/core/confidence.dart`: High / Medium / Low bands. Result screen
  shows "High confidence (87%)" and a retake notice when any detection is
  low; Home card shows the band instead of the word "Confidence".
- Not compiled: no Flutter SDK in this session.

## 2026-09-27: Circular back button

- New `lib/widgets/circle_back_button.dart`: fixed 44px circle, hairline
  border, back arrow. Centered so the AppBar `leading` slot's tight
  constraints can't stretch it into a pill (the old IconButton did).
- Used in `AppTopBar` (Settings, Edit profile, Change password, Help,
  Notifications, Nutrient guide, Fertilizer, Alerts, Scan history), the scan
  result photo header, and Forgot password (was the default plain arrow).

## 2026-09-27: Scan failures showed a misleading "check your connection"

- Tested both `.tflite` models offline with the app's exact preprocessing on
  notebook sample leaves: YOLO finds the leaf (0.87-0.94) and EfficientNet
  matches the notebook (e.g. Nitrogen 99%). Op versions are compatible with
  tflite_flutter 0.11's runtime. So the models and pipeline math are fine.
- `scan_screen.dart` caught every error with "Check your connection", hiding
  the real cause. Now logs `[Scan] analyze failed: ...` with the stack trace,
  shows a stage-specific message, and in debug builds shows the raw error.
- `DetectionService` wraps each stage in `DetectionFailure` (loadModels /
  referenceData / inference), no longer caches a failed model load forever,
  logs `[Detection]` results, and reports a missing `deficiency_reference`
  row instead of silently dropping the leaf (which made saveScan throw).
- Backups of both files: `build/_claude_test/*.orig`. Not run through
  `flutter analyze` (no Flutter SDK in this session).

## 2026-09-27: Real on-device detection (YOLOv8 + EfficientNet-B0)

- Replaced the mock in `lib/services/detection_service.dart` with the notebook
  pipeline: YOLOv8 finds leaves, each crop is padded to 224x224 and classified
  by EfficientNet-B0. Runs in a background isolate via `tflite_flutter`.
- Added `tflite_flutter` and `image` dependencies and the `assets/models/`
  folder; `isSample` is now false, so the sample notices are hidden.
- Scan screen shows a retake message when no leaf is detected.
- Leaf confidence threshold raised from the notebook's 0.25 to 0.45.
- Model files are not in the repo yet; export steps in `docs/model-export.md`.
- Not verified on device: no Flutter SDK in this session; run `flutter pub get`
  and `flutter analyze` locally.

## 2026-09-21: Latest scan photo not updating

- Home reused the same `ScanPhoto` after a new scan, and its signed URL was
  only fetched in `initState`, so the old photo stayed. Added
  `didUpdateWidget` to refetch on a new `imagePath`, and keyed the Home
  thumbnail by scan id.

## 2026-09-21: Throttled Home and Profile refresh

- Spamming pull-to-refresh fired a new Supabase request every time.
- New `lib/core/throttled_loader.dart`: runs one load at a time and skips
  repeats within 5 seconds. Home and Profile use it for initial load and
  pull-to-refresh; a saved scan forces a reload past the cooldown.

## 2026-09-21: Profile section redesigned

- Profile: brand header, "Profile" page heading, dark hero card (corn avatar,
  name, email, scan totals that reload on save), Account / Support lists,
  separate red Sign out row; restyled sign-out dialog.
- Edit profile, Change password, Settings, Help & about: back-only top bar,
  page heading, shared list rows and dark primary button. Help has numbered
  scan steps and a corn-tinted disclaimer.
- New shared widgets: `PageHeading` + `SectionTitle` (page_heading.dart),
  `ListGroup` + `ListRow` (list_group.dart), `PrimaryButton`. Home now uses
  SectionTitle and ListGroup instead of its own copies.
- `AppTopBar`: `showBack` without a title shows only a bordered back button.
- `BrandTextField`: white fill, 14px radius, palette border (affects login
  and signup too). `EmptyState` restyled.
- Home title changed to "Welcome, Farmer"; summary bar fixed (Row needed
  cross-axis stretch for childless ColoredBox segments).

## 2026-09-21: Scan works end to end in sample mode

- No trained model exists yet (`assets/models` empty; paper plans YOLOv8 +
  EfficientNetB0 TFLite). User chose a clearly labeled sample mode so the
  full flow can be demoed.
- New `lib/services/detection_service.dart`: `DetectionService.detect(photo)`
  returns detections built from the `deficiency_reference` table with
  simulated labels, confidences and boxes. `isSample = true` drives every
  "Sample" label; swap `detect` for TFLite inference and set it to false.
- Scan tab: Detect & Classify now analyzes (overlay spinner), saves the scan
  and photo via `ScanService`, then opens the result screen; returning
  resets the tab. Coming-soon step removed.
- `ScanService.changes` notifier bumps on save; Home listens and reloads.
- Result screen shows a "Sample result" notice; Home latest card kicker
  adds "SAMPLE". Sample scans are stored like real ones (no DB flag), so
  clear them from history once the real model ships.

## 2026-09-21: Visual redesign based on the logo

- Client said the app looked plain; first pass (gold accents, gradients,
  rainbow icon tiles) was rejected as generic. Replaced with a system built
  from the logo: leaf green, corn yellow, soil navy, and the logo's N (blue),
  P (orange), K (purple) dots as the color code for every result.
- Mockup approved first: `maisnutri-redesign-mockup.png` (session output).
- Fonts: bundled Bricolage Grotesque (headings) and Inter (body) as static
  TTFs in `assets/fonts` with OFL licenses; registered in `pubspec.yaml`.
- `core/colors.dart`: new palette, `AppColors.nutrient(label)` and
  `nutrientLetter(label)` replace the per-screen `_getNutrientColor`
  copies (which had N green, K blue - opposite of the logo). `AppFonts` added.
- New widgets: `NutrientDot`, `ScanPhoto` (photo with NPK-colored detection
  boxes), `DetectionAlertCard` (shared by Alerts and Notifications),
  `BrandWordmark` (top bar, login, signup, splash).
- Home rebuilt: dark latest-scan card with photo thumbnail, NPK summary of
  the last 12 scans, plain tools list, first-scan card with a Scan button
  (`HomeScreen.onScan` wired from `RootTabScreen`), pull to refresh.
- Scan History detail rebuilt as the result view: full-width photo, sheet
  with result, "What we see" and "What to apply" cards.
- Bottom nav flat with hairline border; scan button corn yellow. Top bar
  solid (no frosted glass). Soft drop shadows removed app-wide in favor of
  hairline borders; grey shades mapped to palette tokens.
- Scan tab restyled to match Home: brand header, "Step 1 of 2" heading,
  dark viewfinder with corn-yellow corners, plain tip card, corn button.
  Old capsule step indicator removed.
- Not verified with `flutter analyze` (no Flutter SDK reachable from the
  session) - run `flutter pub get` and `flutter analyze` before committing.

## 2026-08-22: Re-enabled Detect & Classify

- Scan screen's "Detect & Classify" button was disabled (`onPressed: null`)
  earlier since no real detection model was wired up. User asked to have
  the app detect, classify, and show a result again.
- No real ML model exists yet, so this re-enables the existing mock
  pipeline that was already fully built (analysis step, bounding boxes,
  classification card, fertilizer recommendation, save-to-history) -
  `_analyze` was already implemented, only unreachable. Re-wired
  `onPressed` to `_analyze` (enabled once a photo is picked), removed the
  `// ignore: unused_element` marker and the "Detection coming soon" caption
  under the button.
- `_analyze`'s TODO comment kept in place: swap the simulated delay +
  random mock outcome for a real on-device or API-based nutrient-deficiency
  model when one exists.

## 2026-08-20: Login/signup tagline copy

- Updated the tagline under the "MaisNutri" wordmark on both
  `login_screen.dart` and `signup_screen.dart` - old copy ("Scan corn
  leaves. Detect deficiencies. Grow healthier crops.") didn't reflect the
  app's actual focus and used different wording than the in-app "Detect &
  Classify" action button.
- New copy: "Detect & classify nutrient deficiencies. Grow healthier
  corn." Same style (`fontSize: 12`, `AppColors.brandGreen`, `height:
  1.4`, centered) - text only change.

## 2026-08-19: App launcher icon and display name (MaisNutri)

- User asked to implement the app logo and the "MaisNutri" name at the
  platform level - previously only `AppTopBar`'s in-app wordmark used the
  brand; the actual home-screen icon and label were still Flutter/project
  defaults ("corn_detection" / "Corn Detection", generic Flutter icon).
- Generated all launcher icon sizes from `assets/images/logo.png` (which is
  transparent-background artwork) by cropping to its content bounds,
  compositing it centered with padding onto an opaque white square, then
  resizing per platform - avoids the black-icon issue Apple's icon compiler
  causes on PNGs with an alpha channel, and keeps the mark legible at small
  sizes. Replaced in place (same filenames, no Contents.json/manifest
  structure changes needed):
  - `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`
  - `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-*.png` (all 15
    sizes, including the 1024x1024 App Store icon).
- `android/app/src/main/AndroidManifest.xml`: `android:label` "corn_detection"
  -> "MaisNutri" (the name shown under the icon on the home screen and in
  the app switcher).
- `ios/Runner/Info.plist`: `CFBundleDisplayName` "Corn Detection" ->
  "MaisNutri" (left `CFBundleName` as the internal bundle identifier,
  unchanged).
- `lib/app.dart`: `MaterialApp.title` "Corn Leaf Nutrient Detector" ->
  "MaisNutri", for consistency with the above.
- Not done: Android adaptive icons (foreground/background layers for the
  themed/monochrome icon Android 13+ supports) - these are still simple
  legacy square PNGs. Can add later if it looks inconsistent next to
  adaptive-icon apps on a real device.

## 2026-08-19: Disabled mock detection - real model comes later

- User asked to remove "automatic detect" since the real AI model will be
  wired in separately later; the current detection was always a mock
  (random pick + simulated delay, per the existing TODO on `_analyze`).
- `scan_screen.dart`: the "Detect & Classify" button on the capture step is
  now permanently disabled (`onPressed: null`) instead of running
  `_analyze`'s mock random-pick logic, with its caption changed to
  "Detection coming soon - the AI model isn't wired up yet". Capture/upload
  (camera + gallery) is untouched and still fully works.
- Left `_analyze`, `_pickMockOutcomes`, `_mockOutcomes`, and the
  analysis/result step UI in place rather than deleting them - the plan is
  to swap `_analyze`'s internals for a real model call and re-wire the
  button's `onPressed` back to it, reusing this flow instead of rebuilding
  it. `_analyze` is currently unused (expect an `unused_element` lint until
  it's re-wired).

## 2026-08-19: Persistent tab shell (fixes reload-on-every-tab-switch)

- User reported the app "always refreshes" when switching screens - root
  cause: Home, Scan, and Profile were each their own `Scaffold`, and
  `AppBottomNav` switched between them with `Navigator.pushReplacement`,
  destroying and rebuilding the target screen every time. Since each one
  fetches its data in `initState` (`ScanService.getHistory()`,
  `ProfileService.getCurrentProfile()`, etc.), every tab switch re-ran that
  fetch and showed a loading spinner again.
- Added `lib/screens/root_tab_screen.dart` (`RootTabScreen`): single
  `Scaffold` hosting Home/Scan/Profile in an `IndexedStack`, with the one
  shared `AppBottomNav` now switching the visible index instead of
  navigating. All three tabs are built once and stay mounted, so their
  state and already-fetched data survive tab switches; only a real refresh
  (e.g. pull-to-refresh, or first mount) triggers a fetch.
- `lib/widgets/app_bottom_nav.dart`: reworked from building/pushing a page
  per tab to a `required ValueChanged<AppTab> onTabSelected` callback the
  shell uses to change the stack index. No longer imports the three screens
  or `noTransitionRoute`.
- `home_screen.dart` / `profile_screen.dart` / `scan_screen.dart`: removed
  their own `bottomNavigationBar: AppBottomNav(...)` - the shell now owns
  the single shared bottom bar. Each screen keeps its own nested `Scaffold`
  for its `AppTopBar`/background, which is a normal pattern for tabs nested
  inside a parent Scaffold.
- `scan_screen.dart`: added `onRegisterLeaveGuard`, called in `initState`
  with `_confirmLeaveIfUnsaved` (and again with `null` in `dispose`), so
  `RootTabScreen` can still warn about an unsaved scan result before
  switching away from the Scan tab - same protection as before, just
  relocated since Scan no longer owns the bottom nav that used to gate it.
  The existing `PopScope` back-gesture guard on the same unsaved state was
  untouched.
- `app.dart`, `login_screen.dart`, `signup_screen.dart`: now route to
  `RootTabScreen` instead of `HomeScreen` after a session check / successful
  login / successful signup, since `HomeScreen` alone no longer renders a
  bottom nav on its own.

## 2026-08-12: Center scan button redesigned to sit flush in the navbar notch

- User reported the camera FAB looked like it was "floating"/loose instead
  of anchored to the bottom bar - not an actual layout bug (position was
  identical and static across Home/Profile/Scan, all three use the same
  `FloatingActionButtonLocation.centerDocked` + `AppScanButton` wiring),
  just a visual read.
- `lib/widgets/app_bottom_nav.dart`, `AppScanButton`: replaced the oversized
  76dp translucent green halo (`_primaryColor` alpha 0.15 circle with a
  blurred colored shadow) with a 68dp solid white ring matching the bar's
  own surface color, a subtle neutral shadow (black alpha 0.08 instead of
  colored), and lower elevation (2 -> 1) on the inner button. The white
  ring reads as a continuation of the bar surface wrapping the notch,
  instead of a separate glowing circle hovering above it. Icon size
  26 (was 32) to match the smaller button.

## 2026-08-12: Multi-detection support (multiple leaves/regions per scan)

- Follow-up to the bounding box entry below - user asked what happens with
  "too many leaves" in one photo, then chose full multi-result support:
  each detected region gets its own label/confidence/box/recommendation,
  saved per region instead of per scan.
- `lib/models/scan_result.dart`: reworked. Added `Detection` (label,
  confidence, symptom, fertilizer, rate, timing, note, optional
  `DetectionBox`) and `DetectionBox` (fractional left/top/width/height).
  `ScanResult` is now id/createdAt/imagePath/`List<Detection> detections`
  (previously the single-detection fields lived directly on ScanResult).
  Added `ScanResult.isHealthy` (true only if every detection is Healthy)
  and `ScanResult.primaryDetection` (highest-confidence non-healthy
  detection, or the first one if the whole scan is healthy) for callers
  that need one representative result.
- `supabase/schema.sql`: `scans` is now photo-level only (id, user_id,
  image_path, created_at). Added `scan_detections` (one row per detected
  region: label, confidence, symptom, fertilizer, rate, timing, note,
  box_left/top/width/height, scan_id FK, user_id denormalized for RLS).
  Added `supabase/migrations/002_multi_detection_scans.sql` for the
  already-deployed project - backfills existing `scans` rows into
  `scan_detections` (box_* left null, no detection had a location before
  this) before dropping the old columns from `scans`. Safe to run twice.
  **User must run this migration manually in the Supabase SQL Editor -
  this session cannot reach *.supabase.co (see the 2026-08-12 Supabase
  wiring entry below).** Existing scan history is preserved by the
  backfill, not lost.
- `lib/services/scan_service.dart`: `saveScan` now takes
  `List<Detection> detections` and writes one `scans` row plus a batch
  insert into `scan_detections`. `getHistory` now selects
  `'*, scan_detections(*)'` so each `ScanResult` comes back with its full
  detection list already joined.
- `lib/screens/scan_screen.dart`: `_analyze()` now calls
  `_pickMockOutcomes()` instead of picking one outcome. Healthy is still
  never mixed with a deficiency (a photo is either all-healthy, 35% odds,
  or has 1-3 distinct deficiency detections - kept distinct so their fixed
  mock boxes, one per label, don't sit on top of each other; a real
  YOLOv8 model would give each detection its own real box instead).
  `_outcome` (single) is now `_outcomes` (list) throughout. Analysis and
  result steps draw one bounding box per outcome. Result step shows a
  "N regions detected" heading (only when >1) then one classification +
  recommendation card pair per detection; extracted the classification
  summary into `_buildOutcomeCard` so it can repeat per detection.
- `lib/screens/scan_history_screen.dart`: each history card now shows a
  Wrap of one chip per detection (label + confidence) instead of a single
  label/confidence pair.
- `lib/screens/deficiency_alerts_screen.dart`: alerts are now flattened to
  one card per non-healthy detection across all scans (new private
  `_AlertItem` pairing a `Detection` with its parent scan's date), instead
  of one card per non-healthy scan - a scan with one healthy and one
  deficient detection now correctly surfaces the deficient one here.
- `lib/screens/home_screen.dart`: `_latestResult`/`_latestConfidence` now
  read `_scans.first.primaryDetection` instead of fields that no longer
  exist directly on `ScanResult`. `_latestResult` appends `+N` when the
  latest scan has more than one detection (e.g. "Nitrogen Deficiency +1").
  `_healthyCount`/`_deficientCount` are unchanged (still scan-level via
  `ScanResult.isHealthy`, which now means "every detection in the scan is
  healthy").
- Not done / worth flagging: no dedicated UI yet for a scan that mixes a
  healthy leaf with a deficient one in the same photo (currently just
  shows both cards) - fine for a thesis-scope mock, worth a design pass
  once the real YOLOv8 model can actually produce this mix. Also, this
  sandbox cannot run `flutter analyze` (Flutter/Dart not installed here) -
  changes were checked by hand (brace/paren balance, grep for stale
  references to the old single-detection fields) but not compiled; run
  `flutter analyze` locally before trusting this fully.

## 2026-08-12: Mocked bounding box overlay + bigger scan-screen image

- User asked for the scan screen to show a bounding box drawn directly on the
  photo, and for the photo display to be bigger from the capture step through
  the result step so the box is clearly visible. The paper (`CORNLEAFNUTRIENTDEFICIENCIESDETECTIONPAPER.pdf`)
  specifies YOLOv8 for real detection/localization + EfficientNetB0 for
  classification, but neither is wired up yet - `_analyze()` is still the
  existing mock (random pick from `_mockOutcomes`, see its TODO). There is no
  real detection output to draw a box from yet.
- Added `_BoundingBox` (fractional left/top/width/height, 0.0-1.0) and a
  `box` field on `_ScanOutcome`, with one hand-picked mock rect per outcome
  (healthy/N/P/K) in `scan_screen.dart`. `_analyze()` now picks the outcome
  upfront instead of after the fake delay, so the box is already known while
  the analysis step "runs", not just at the result step.
- Added `_buildBoundingBoxOverlay` (LayoutBuilder + Positioned + Container
  border, no new dependency) drawn on top of the photo in both the analysis
  and result steps, with a colored label chip matching the outcome.
- Enlarged the photo container across all three steps: capture 260 -> 320,
  analysis 240 -> 320, result 200 -> 300 (now a Stack instead of a bare
  `Image.file` so the overlay can sit on top).
- Not real detection: the box position is a fixed mock per outcome, not
  computed from the photo. Swapping `_analyze()` for a real YOLOv8 call
  (per the TODO) should return real bounding box coordinates and populate
  `_ScanOutcome.box` (or a separate per-scan box) from that instead of the
  hand-picked mock values here.

## 2026-08-12: Replaced camera capture with in-app live preview (camera package)

- Root cause of a long-running bug: "Take Photo" used image_picker's
  `ImageSource.camera`, which launches the system Camera app via intent and
  backgrounds this app while it's open. Android was killing the app's
  process while backgrounded (common on real devices, not just an emulator
  quirk), losing the in-progress navigation state and the captured photo.
  Two rounds of trying to recover from this after the fact (a pending-capture
  flag + `ImagePicker().retrieveLostData()` in `home_screen.dart`, then
  dropping the picker's `maxWidth`/`imageQuality` resize) did not make
  recovery reliable - confirmed by testing on-device.
- Fix: added `lib/screens/scan/camera_capture_screen.dart`, a full-screen
  live preview using the `camera` package. `scan_screen.dart`'s "Take Photo"
  now pushes this screen and gets the file back via `Navigator.pop`, instead
  of calling the picker with `ImageSource.camera`. This keeps the app in the
  foreground for the whole capture, so there's no external app to lose focus
  to and nothing to recover - Android has no reason to kill it.
- Removed the now-unnecessary recovery plumbing: `ScanScreen.initialImage`,
  `HomeScreen._recoverLostCapture`/`_checkingRecovery` and its loading
  screen, and `lib/core/pending_capture.dart` (now unused - **should be
  deleted manually**, this session can't delete files on the user's machine).
  Gallery upload (`_pickFromGallery`) is unchanged and still uses image_picker.
- Added `camera: ^0.12.0+2` to `pubspec.yaml`.
- Re-added `android.permission.CAMERA` to `AndroidManifest.xml`. Note this
  directly reverses the 2026-08-03 entry below ("Removed
  `android.permission.CAMERA`...") - that removal was correct for the old
  intent-based capture, which delegated permission handling to the system
  Camera app. The `camera` package opens the hardware directly from within
  this app, so it now needs and must request this permission itself. If a
  future change reintroduces intent-based capture, re-remove it as before.
- Also fixed a separate, unrelated UI bug found during this work: the
  camera FAB (`AppScanButton` in `app_bottom_nav.dart`) twitched when
  navigating between screens because every instance shared Flutter's
  default `heroTag`. Fixed with `heroTag: null`.
- Not yet done: no flash toggle or front/back camera switch in the new
  camera screen (kept minimal - back camera only, matches the leaf-scanning
  use case). Photos are captured at full camera resolution (no
  resize/compress before upload) - worth revisiting if upload size/time to
  Supabase becomes a problem.

## 2026-08-12: Fixed deprecated withOpacity() calls in profile_screen.dart

- Replaced 3 uses of the deprecated `Color.withOpacity()` with
  `Color.withValues(alpha:)` (background accent circle, avatar ring, card
  shadow) per the analyzer's `deprecated_member_use` warnings. Note: the
  file's `_buildUserHeader` was restructured (now `_buildModernUserHeader`,
  a hero-card style with badge overlay, edit access moved to the Account
  Management tile below) since the last entry - not this session's change.

## 2026-08-12: Profile header redesign

- `profile_screen.dart`, `_buildUserHeader`: bigger avatar (radius 28 -> 30),
  added `maxLines`/`overflow` to name and email so a long value truncates
  instead of wrapping and breaking the row layout, and replaced the cramped
  "Edit" text link with a rounded icon button (matches the icon-box style
  already used in the settings tiles below it).

## 2026-08-12: Home screen always shows "Farmer" instead of the real name

- `home_screen.dart`: removed the `ProfileService` lookup and the
  fallback-to-"Farmer" logic; `_displayName` is now a fixed `'Farmer'` string,
  per user request - the greeting no longer shows the signed-in user's real
  name.

## 2026-08-12: Verified Supabase wiring, fixed missing release INTERNET permission

- Confirmed `supabase-keys.json` and `lib/core/supabase_config.dart` hold matching
  project URL/publishable key, and `main.dart` calls `SupabaseConfig.initialize()`
  on startup - the app is wired to reach the Supabase project.
- Note: `supabase_config.dart` now hardcodes the URL/key instead of reading them
  via `String.fromEnvironment` from `--dart-define-from-file` as originally built
  on 2026-08-11 (see `docs/supabase-setup.md`). Left as-is since the publishable/
  anon key is safe to ship in client code, but flagged to the user as a deviation
  from the documented setup - worth reverting if `supabase-keys.json` should stay
  the single source of truth.
- Fixed `android/app/src/main/AndroidManifest.xml`: added the `INTERNET`
  permission. The debug/profile manifests already grant it (Flutter tooling
  adds it for hot reload), so `flutter run` worked, but release builds only use
  the main manifest and would have silently failed all Supabase network calls.
- Could not verify the `supabase/schema.sql` tables exist from this session -
  this sandbox's network is allowlisted and does not include `*.supabase.co`.
  User should confirm via the Supabase dashboard Table Editor.
- User ran `flutter pub get` and `flutter analyze` locally: clean resolve, no
  analyzer issues. Confirms the wiring compiles cleanly; still need to confirm
  it works at runtime against the live project.

## 2026-08-11: Supabase backend wired up (auth, scans, reference data)

- Added `supabase_flutter` dependency and `lib/core/supabase_config.dart`
  (client init from `--dart-define`, see `docs/supabase-setup.md`); credentials
  are never hardcoded.
- Added `supabase/schema.sql`: `profiles`, `scans`, `deficiency_reference`
  tables with row-level security, a `scan-photos` storage bucket, and a
  trigger that creates a profile row on sign up.
- Added service layer (`lib/services/`): `auth_service.dart`,
  `profile_service.dart`, `scan_service.dart`, `reference_data_service.dart`,
  and matching models in `lib/models/`.
- Wired `login_screen.dart`, `signup_screen.dart`, `forgot_password_screen.dart`
  to real Supabase Auth. Login no longer saves the password in
  `SharedPreferences` in plaintext - "Save Password" is now "Remember Email"
  and only stores the email; the session itself persists via Supabase's own
  secure local storage. `main.dart`/`app.dart` now initialize Supabase and
  route straight to Home if a session already exists.
- Wired `profile_screen.dart` (real name/email, logout calls
  `AuthService.signOut`) and `edit_profile_screen.dart` (loads/saves the real
  profile; removed the non-functional "Change Photo" button - avatar upload
  isn't implemented yet; email field is read-only since changing it needs a
  separate confirmation flow).
- `scan_screen.dart`: detection is still the existing mock (see its TODO -
  wiring a real model is a separate task), but each mocked result and photo
  now get saved to `scans` / `scan-photos` after analysis.
- `scan_history_screen.dart` and `deficiency_alerts_screen.dart` now list the
  signed-in user's real scans instead of a static empty state.
  `home_screen.dart`'s latest-detection card and scan counts now read from
  the same data instead of hardcoded placeholders.
- `nutrient_guide_screen.dart` and `fertilizer_recommendations_screen.dart`
  now read from the `deficiency_reference` table (seeded in schema.sql)
  instead of showing a static empty state.
- Not done: the actual Supabase project has to be created on supabase.com
  by the user (see `docs/supabase-setup.md`) - this can't be automated
  since it requires their account login.

## 2026-08-03: Scan screen offers Take Photo / Upload from Gallery choice

- Replaced the auto-opening camera with a bottom sheet (`_showImageSourceSheet`) offering "Take Photo" or "Upload from Gallery", triggered by tapping the photo tile, the "Change Photo" pill, or the FAB - the user picks the source instead of the camera opening automatically.
- Generalized `_captureFromCamera` into `_pickImage(ImageSource source)` shared by both paths, with the same re-entrancy guard and error handling (now also covers `photo_access_denied` for the gallery).

## 2026-08-03: Scan screen reworked to auto-open camera; fixed camera_access_denied

- Reworked `scan_screen.dart` to a capture-only flow (no gallery choice): camera opens automatically via `initState`'s post-frame callback, and again after "Scan Another Leaf".
- Removed `android.permission.CAMERA` from `AndroidManifest.xml` - image_picker launches the system Camera app via intent and doesn't need this permission; declaring it forced Android to require a runtime grant that nothing in the app requested, causing every capture to fail with `camera_access_denied`.
- Added a re-entrancy guard and try/catch with a SnackBar around the picker call so permission/hardware failures show a message instead of failing silently.

## 2026-08-03: Scan flow (Upload -> Analysis -> Result)

- Added `lib/screens/scan_screen.dart`: 3-step scan flow (upload photo via camera/gallery, simulated analysis, mocked deficiency result), reusing the existing `AppTopBar` header and the Home/Monitoring bottom nav + center FAB pattern.
- Added `image_picker` dependency for camera/gallery photo selection; added iOS `NSCameraUsageDescription` / `NSPhotoLibraryUsageDescription` to `Info.plist`.
- Wired the center FAB on Home and Monitoring screens to navigate to `ScanScreen` (previously a no-op state change).
- Detection result is a mocked random pick (`_mockOutcomes` in `scan_screen.dart`) - no real model wired up yet (deferred, see TODO on `_analyze`).

## 2026-08-01: Sign up / login screens (UI only)

- Added `lib/app.dart` as the root widget (theme + initial route), replacing the default counter app in `main.dart`.
- Added `lib/core/validators.dart` with shared form validation (email, password, confirm password, name).
- Added `lib/screens/auth/login_screen.dart` and `lib/screens/auth/signup_screen.dart` with local form validation, no backend wired up yet.
- Added `lib/screens/home_screen.dart` as a placeholder landing screen after successful login/signup.
- No auth backend chosen yet (deferred: Firebase Auth vs local on-device auth vs other). Current submit handlers just validate and navigate.
