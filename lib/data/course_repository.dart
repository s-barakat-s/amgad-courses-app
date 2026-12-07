import '../models/models.dart';

/// Serves the bundled course catalogue.
///
/// V1 ships its data with the app (local-first, no server). The Ramadan 1448
/// course mirrors amgadsamir.com: same phases, same weekly Hijri unlock
/// schedule, and the two already-public lessons with their real YouTube IDs
/// and PDF links. Lessons 3-17 stay locked placeholders — their titles are
/// not public yet, so none are invented here.
///
/// Note: the exact distribution of lessons across each month's four weekly
/// unlocks is provisional (2/2/2/1 in Rajab, 2/2/2/2 in Shaaban) and will be
/// corrected as the site unlocks each week.
class CourseRepository {
  static const String _pdfBase = 'https://www.amgadsamir.com/programs/ramadan/';

  List<Course> loadCourses() => [
        _ramadan1448(),
        const Course(
          id: 'ihdina',
          title: 'اهدنا',
          description: 'سلسلة من مجالس الشيخ أمجد سمير — تُضاف كدورة منظمة قريبًا.',
          comingSoon: true,
        ),
        const Course(
          id: 'seerah',
          title: 'السيرة النبوية',
          description: 'مجالس في سيرة النبي ﷺ — تُضاف كدورة منظمة قريبًا.',
          comingSoon: true,
        ),
        const Course(
          id: 'qasas-alanbiyaa',
          title: 'قصص الأنبياء',
          description: 'مجالس في قصص الأنبياء عليهم السلام — تُضاف كدورة منظمة قريبًا.',
          comingSoon: true,
        ),
      ];

  Course _ramadan1448() {
    Lesson locked(int n, HijriDate unlock) => Lesson(
          id: 'ramadan-1448-l$n',
          number: n,
          unlockDate: unlock,
        );

    return Course(
      id: 'ramadan-1448',
      title: 'الاستعداد لرمضان ١٤٤٨',
      description:
          'دورة مجانية أسبوعية من ١٧ درسًا، تُفتح دروسها أسبوعيًا بالتواريخ '
          'الهجرية كما في موقع الشيخ، مع ملخص وتشجير لكل درس وشهادة إتمام '
          'بعد إتمام جميع الدروس.',
      isFeatured: true,
      phases: [
        Phase(
          id: 'intro',
          title: 'التمهيد قبل رجب',
          lessons: [
            Lesson(
              id: 'ramadan-1448-l1',
              number: 1,
              title: 'الاستعداد لرمضان',
              youtubeId: 'EvnGxEeOc5o',
              summaryPdfUrl: '${_pdfBase}al-istiadad-li-ramadan-summary.pdf',
              mindmapPdfUrl: '${_pdfBase}al-istiadad-li-ramadan-mindmap.pdf',
              durationSeconds: 3968, // 1:06:08
              unlockDate: const HijriDate(1448, 6, 22),
            ),
            Lesson(
              id: 'ramadan-1448-l2',
              number: 2,
              title: 'الأشهر الحُرم وقضية الاختيار',
              youtubeId: 'p9JHt35QTT4',
              summaryPdfUrl: '${_pdfBase}al-ashhur-al-hurum-summary.pdf',
              mindmapPdfUrl: '${_pdfBase}al-ashhur-al-hurum-mindmap.pdf',
              durationSeconds: 4446, // 1:14:06
              unlockDate: const HijriDate(1448, 6, 22),
            ),
          ],
        ),
        Phase(
          id: 'rajab',
          title: 'رجب',
          lessons: [
            locked(3, const HijriDate(1448, 7, 1)),
            locked(4, const HijriDate(1448, 7, 1)),
            locked(5, const HijriDate(1448, 7, 8)),
            locked(6, const HijriDate(1448, 7, 8)),
            locked(7, const HijriDate(1448, 7, 15)),
            locked(8, const HijriDate(1448, 7, 15)),
            locked(9, const HijriDate(1448, 7, 22)),
          ],
        ),
        Phase(
          id: 'shaaban',
          title: 'شعبان',
          lessons: [
            locked(10, const HijriDate(1448, 8, 1)),
            locked(11, const HijriDate(1448, 8, 1)),
            locked(12, const HijriDate(1448, 8, 8)),
            locked(13, const HijriDate(1448, 8, 8)),
            locked(14, const HijriDate(1448, 8, 15)),
            locked(15, const HijriDate(1448, 8, 15)),
            locked(16, const HijriDate(1448, 8, 22)),
            locked(17, const HijriDate(1448, 8, 22)),
          ],
        ),
        const Phase(
          id: 'ramadan',
          title: 'رمضان — شهر الحصاد',
          lessons: [],
        ),
      ],
    );
  }
}
