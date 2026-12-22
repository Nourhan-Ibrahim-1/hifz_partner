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
    final number = json['number'] as int;
    final list = json['ayahs'] as List<dynamic>;

    // Convert each JSON item in the list into an Ayah object
    final ayahs = list
        .map((e) => Ayah.fromJson(e as Map<String, dynamic>))
        .toList();

    // The API puts the Basmala at the start of the first ayah of most surahs.
    // It is not part of that ayah, so it is removed here.
    // Al-Fatiha (1) is excluded because the Basmala is its first ayah,
    // and At-Tawbah (9) has no Basmala.
    if (number != 1 && number != 9 && ayahs.isNotEmpty) {
      ayahs[0] = _withoutBasmala(ayahs[0]);
    }

    return SurahDetail(
      number: number,
      name: json['name'] as String,
      englishName: json['englishName'] as String,
      numberOfAyahs: json['numberOfAyahs'] as int,
      ayahs: ayahs,
    );
  }

  static Ayah _withoutBasmala(Ayah ayah) {
    final words = ayah.text.split(' ');
    // Compare without diacritics, so "بِسْمِ" and "بِّسْمِ" both match
    final firstWord =
        words.first.replaceAll(RegExp(r'[\u064B-\u0652\u0670]'), '');

    // The Basmala is exactly 4 words
    if (words.length <= 4 || firstWord != 'بسم') return ayah;

    return Ayah(
      number: ayah.number,
      numberInSurah: ayah.numberInSurah,
      text: words.skip(4).join(' '),
      audioUrl: ayah.audioUrl,
      page: ayah.page,
      hizbQuarter: ayah.hizbQuarter,
    );
  }
}