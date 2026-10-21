# Code map

Where things live in `lib/`, and where each kind of error shows up. Read this
first if you are new to the project.

## Folders

| Folder | What is in it |
| --- | --- |
| `core/` | App-wide constants and small helpers: palette and fonts, confidence formatting, form validators, Supabase keys, reload throttle. No UI, no network. |
| `models/` | Plain data classes that mirror the Supabase tables: `ScanResult`, `Detection`, `DetectionBox`, `UserProfile`, `DeficiencyReference`. |
| `services/` | Everything that talks to Supabase or the TFLite models. Screens never call Supabase directly. |
| `widgets/` | Shared UI pieces used by more than one screen. |
| `screens/` | One file per screen, each owning its own state and error messages. |

## Main flows

- Launch: `main.dart` starts Supabase, `app.dart` builds the theme,
  `splash_screen.dart` routes to `root_tab_screen.dart` or the login screen.
- Tabs: `root_tab_screen.dart` keeps Home, Scan and Profile alive in one
  IndexedStack, with `widgets/app_bottom_nav.dart` as the bar.
- Scan: `scan_screen.dart` takes the photo, `services/detection_service.dart`
  runs YOLOv8 and EfficientNet-B0, `services/scan_service.dart` uploads and
  saves it, then `scan_history_screen.dart` shows the result.

## Where errors come from

| Symptom | Look here |
| --- | --- |
| Black screen on launch | `core/supabase_config.dart` keys, or the await in `main.dart`. |
| "Could not load the detection model" | `assets/models/` is missing a `.tflite` file, or it is not listed in `pubspec.yaml`; thrown in `DetectionService.detect` as `DetectionStage.loadModels`. |
| "Analysis failed on this photo" | `DetectionStage.inference`: the model output shape no longer matches `_detectLeaves`, or the photo could not be decoded. |
| "Could not load nutrient reference data" | `DetectionStage.referenceData`: no network, or the `deficiency_reference` rows from `supabase/schema.sql` were never inserted. |
| "No corn leaf found" | Not an error: YOLO scored every box under `_leafConfThreshold` in `detection_service.dart`. |
| "Could not save this scan" | `services/scan_service.dart`: photo upload, the `scans` insert, or the `scan_detections` insert. |
| Wrong sign-in or sign-up message | `services/auth_service.dart` throws `AuthException`; the text comes from Supabase and is shown by the auth screens. |
| A list is empty that should have rows | The `FutureBuilder` screens read `snapshot.data ?? []` and do not read the error, so a failed load looks the same as no data. |
| Photo missing on a saved scan | The signed URL in `ScanService.photoUrl` lasts one hour; `widgets/scan_photo.dart` falls back to a leaf icon. |
| Boxes land on the wrong part of the photo | `widgets/scan_photo.dart`: boxes are fractions of the whole photo and are mapped onto the drawn photo there. |

## Logs to watch

Run with `flutter run` and filter the console:

- `[Detection]` - one line per scan with each leaf's label and raw score.
- `[Scan] analyze failed:` - the real error and stack trace behind a scan
  failure message.
