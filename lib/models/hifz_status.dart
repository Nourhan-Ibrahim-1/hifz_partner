/// How far the user is with memorizing a surah.
enum HifzStatus { learning, memorized }

extension HifzStatusX on HifzStatus {
  String get label => switch (this) {
        HifzStatus.learning => 'Learning',
        HifzStatus.memorized => 'Memorized',
      };

  /// Converts the value stored in Firestore back to the enum.
  static HifzStatus? fromName(String? name) {
    for (final status in HifzStatus.values) {
      if (status.name == name) return status;
    }
    return null;
  }
}