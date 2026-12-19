import 'ayah.dart';

class SurahDetail {
  final int number;
  final String name;
  final String englishName;
  final int numberOfAyahs;
  final List<Ayah> ayahs;

  SurahDetail({
    required this.number,
    required this.name,
    required this.englishName,
    required this.numberOfAyahs,
    required this.ayahs,
  });

  factory SurahDetail.fromJson(Map<String, dynamic> json) {
    final list = json['ayahs'] as List<dynamic>;
    return SurahDetail(
      number: json['number'] as int,
      name: json['name'] as String,
      englishName: json['englishName'] as String,
      numberOfAyahs: json['numberOfAyahs'] as int,
      // Convert each JSON item in the list into an Ayah object
      ayahs: list
          .map((e) => Ayah.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}