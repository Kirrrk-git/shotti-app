import 'package:shotti_app/features/recreations/domain/recreation_pair.dart';

/// Contract for recreation pairs repository.
///
/// Ensures presentation code is decoupled from SQLite or Cloud Firestore implementations.
abstract class RecreationRepository {
  /// Fetches recent recreations sorted newest first.
  Future<List<RecreationPair>> getRecentRecreations({int limit = 200});

  /// Fetches a specific recreation pair by its unique ID.
  Future<RecreationPair?> getRecreationById(String id);

  /// Saves a new recreation pair to persistent storage.
  Future<void> saveRecreation(RecreationPair pair);

  /// Deletes a recreation pair and removes any associated app-owned media files.
  Future<void> deleteRecreation(String id);

  /// Returns the total count of saved local recreations.
  Future<int> getRecreationCount();
}
