// In plain words: downloads the symptom and fertilizer advice from the
// database.
import '../core/supabase_config.dart';
import '../models/deficiency_reference.dart';

// Reads the shared nutrient deficiency reference data (symptoms and
// fertilizer guidance), seeded via supabase/schema.sql.
class ReferenceDataService {
  const ReferenceDataService();

  // Needs network; an empty result means the seed rows in schema.sql were
  // never inserted, which makes a scan fail with a referenceData stage error.
  Future<List<DeficiencyReference>> getAll() async {
    final rows = await supabase
        .from('deficiency_reference')
        .select()
        .order('label');
    return rows.map(DeficiencyReference.fromMap).toList();
  }
}
