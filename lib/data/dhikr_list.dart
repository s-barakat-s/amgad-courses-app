/// Short daily adhkar for the optional «تذكير يومي بذكر» (Phase 4).
///
/// A tiny bundled list of well-known, public-domain adhkar. The reminder
/// picks one deterministically per day — the same dhikr all day, a
/// different one the next day (see [dhikrForDay]).
const List<String> dailyDhikr = [
  'سُبْحَانَ اللهِ وَبِحَمْدِهِ، سُبْحَانَ اللهِ العَظِيمِ',
  'أَسْتَغْفِرُ اللهَ العَظِيمَ وَأَتُوبُ إِلَيْهِ',
  'لَا إِلَهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ المُلْكُ وَلَهُ الحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
  'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
  'سُبْحَانَ اللهِ، وَالحَمْدُ لِلهِ، وَلَا إِلَهَ إِلَّا اللهُ، وَاللهُ أَكْبَرُ',
  'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللهِ',
  'حَسْبِيَ اللهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ العَرْشِ العَظِيمِ',
];

/// The dhikr suggested for [day] — deterministic per day.
String dhikrForDay(DateTime day) {
  final date = DateTime(day.year, day.month, day.day);
  final dayNumber = date.difference(DateTime(2026, 1, 1)).inDays;
  return dailyDhikr[dayNumber % dailyDhikr.length];
}
