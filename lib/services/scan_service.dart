// In plain words: uploads the leaf photo and saves each scan into the
// history.
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/supabase_config.dart';
import '../models/scan_result.dart';

// Persists leaf scan results and photos, and reads them back per user. A
// scan can hold more than one detection (a photo with more than one leaf
// or symptom area), so this writes one `scans` row plus one
// `scan_detections` row per detection.
class ScanService {
  const ScanService();

  static const _bucket = 'scan-photos';

  // Bumped after every save so screens showing history can reload.
  static final ValueNotifier<int> changes = ValueNotifier(0);

  // Saves one scan and its detections, uploading the photo first. Any
  // failure here throws and the scan screen shows a save error.
  // In plain words: the photo is uploaded to the user's own storage, then
  // the result is written to history so it can be opened again later.
  Future<ScanResult> saveScan({
    required List<Detection> detections,
    File? photo,
  }) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) throw StateError('No signed-in user.');
    if (detections.isEmpty) {
      throw ArgumentError('A scan needs at least one detection.');
    }

    // Upload first: a failed upload must not leave a scan row with no photo.
    String? imagePath;
    if (photo != null) {
      imagePath = '$userId/${DateTime.now().microsecondsSinceEpoch}.jpg';
      await supabase.storage.from(_bucket).upload(imagePath, photo);
    }

    final scanRow = await supabase
        .from('scans')
        .insert({'user_id': userId, 'image_path': imagePath})
        .select()
        .single();
    final scanId = scanRow['id'] as String;

    // One row per detected leaf; a failure here leaves the scan row with no
    // detections, which breaks primaryDetection when it is read back.
    final detectionRows = await supabase
        .from('scan_detections')
        .insert([
          for (final detection in detections)
            {
              'scan_id': scanId,
              'user_id': userId,
              ...detection.toInsertMap(),
            },
        ])
        .select();

    changes.value++;
    return ScanResult.fromMap({...scanRow, 'scan_detections': detectionRows});
  }

  // Newest first, with the detections joined in; returns an empty list
  // when signed out instead of throwing, so Home just shows its empty state.
  Future<List<ScanResult>> getHistory() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return [];
    final rows = await supabase
        .from('scans')
        .select('*, scan_detections(*)')
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.map(ScanResult.fromMap).toList();
  }

  // Signed URL for a stored photo, valid for one hour; it expires while a
  // screen stays open, which shows as a broken image until the next reload.
  Future<String> photoUrl(String imagePath) {
    return supabase.storage.from(_bucket).createSignedUrl(imagePath, 3600);
  }
}
