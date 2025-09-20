class Surahs {
  String? surahName;
  String? surahNameArabic;
  String? surahNameArabicLong;
  String? surahNameTranslation;
  String? revelationPlace;
  int? totalAyah;

  Surahs(
      {this.surahName,
      this.surahNameArabic,
      this.surahNameArabicLong,
      this.surahNameTranslation,
      this.revelationPlace,
      this.totalAyah});

  Surahs.fromJson(Map<String, dynamic> json) {
    surahName = json['surahName'];
    surahNameArabic = json['surahNameArabic'];
    surahNameArabicLong = json['surahNameArabicLong'];
    surahNameTranslation = json['surahNameTranslation'];
    revelationPlace = json['revelationPlace'];
    totalAyah = json['totalAyah'];
  }

  Map<String, dynamic> toJson() {
    // ignore: prefer_collection_literals
    final Map<String, dynamic> data = Map<String, dynamic>();
    data['surahName'] = surahName;
    data['surahNameArabic'] = surahNameArabic;
    data['surahNameArabicLong'] = surahNameArabicLong;
    data['surahNameTranslation'] = surahNameTranslation;
    data['revelationPlace'] = revelationPlace;
    data['totalAyah'] = totalAyah;
    return data;
  }
}