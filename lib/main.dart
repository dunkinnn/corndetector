// App entry point: starts Supabase, then hands off to App in app.dart.
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/supabase_config.dart';

void main() async {
  // Required before any plugin call, including Supabase.initialize below.
  WidgetsFlutterBinding.ensureInitialized();
  // Throws if the URL or key in core/supabase_config.dart is wrong, which
  // shows as a black screen on launch with the error in the console.
  await SupabaseConfig.initialize();
  runApp(const App());
}
