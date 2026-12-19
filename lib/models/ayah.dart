class Ayah {
  final int number; // unique number in the whole Quran (1 to 6236)
  final int numberInSurah; // position inside its surah
  final String text;
  final String audioUrl;
  final int page;
  final int hizbQuarter;

  Ayah({
    required this.number,
    required this.numberInSurah,
    required this.text,
    required this.audioUrl,
    required this.page,
    required this.hizbQuarter,
  });

  factory Ayah.fromJson(Map<String, dynamic> json) {
    return Ayah(
      number: json['number'] as int,
      numberInSurah: json['numberInSurah'] as int,
      // Remove the hidden BOM character that appears before the first ayah
      text: (json['text'] as String).replaceAll('\uFEFF', ''),
      // Text-only editions have no audio field, so fall back to empty string
      audioUrl: json['audio'] as String? ?? '',
      page: json['page'] as int,
      hizbQuarter: json['hizbQuarter'] as int,
    );
  }
}