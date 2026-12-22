enum MistakeType { forgot, tashkeel, wrongWord }

extension MistakeTypeX on MistakeType {
  String get label => switch (this) {
        MistakeType.forgot => 'Forgot',
        MistakeType.tashkeel => 'Tashkeel',
        MistakeType.wrongWord => 'Wrong word',
      };

  static MistakeType fromName(String? name) {
    for (final type in MistakeType.values) {
      if (type.name == name) return type;
    }
    return MistakeType.wrongWord;
  }
}

class Mistake {
  final String id;
  final int ayahNumber; // unique number in the whole Quran
  final int numberInSurah; // shown to the user
  final MistakeType type;
  final String note;

  Mistake({
    required this.id,
    required this.ayahNumber,
    required this.numberInSurah,
    required this.type,
    required this.note,
  });

  factory Mistake.fromJson(String id, Map<String, dynamic> json) {
    return Mistake(
      id: id,
      ayahNumber: json['ayahNumber'] as int,
      numberInSurah: json['numberInSurah'] as int,
      type: MistakeTypeX.fromName(json['type'] as String?),
      note: json['note'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'ayahNumber': ayahNumber,
        'numberInSurah': numberInSurah,
        'type': type.name,
        'note': note,
      };
}