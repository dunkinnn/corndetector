// Shared SharedPreferences key marking that a camera capture is in
// progress, so Home can tell a lost-capture recovery apart from a normal
// launch. Set by ScanScreen before opening the camera, cleared once the
// picker returns or HomeScreen finishes recovering.
// In plain words: remembers that a photo was being taken, in case the app
// closes in the middle of it.
const String pendingCaptureKey = 'pending_capture';
