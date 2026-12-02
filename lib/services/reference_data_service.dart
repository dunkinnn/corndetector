// In plain words: loads the symptom and fertilizer advice shown with a result.
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/deficiency_reference.dart';

// Reads the nutrient deficiency reference data (symptoms and fertilizer
// guidance). The rows ship inside the app, so a scan needs no network; the
// same rows are seeded into Supabase by supabase/schema.sql for the optional
// backup, and the two must stay in step.
class ReferenceDataService {
  const ReferenceDataService();

  static const _asset = 'assets/data/deficiency-reference.json';

  // Parsed once and reused, since the file never changes while running.
  static List<DeficiencyReference>? _cached;

  // Throws if the asset is missing from pubspec.yaml or its JSON is broken,
  // which the scan screen reports as a referenceData stage failure.
  Future<List<DeficiencyReference>> getAll() async {
    final cached = _cached;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString(_asset);
    final rows = (jsonDecode(raw) as List<dynamic>)
        .cast<Map<String, dynamic>>();
    return _cached = rows.map(DeficiencyReference.fromMap).toList()
      ..sort((a, b) => a.label.compareTo(b.label));
  }
}
