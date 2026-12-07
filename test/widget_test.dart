import 'package:amgad_courses_app/main.dart';
import 'package:amgad_courses_app/state/app_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('home opens with the featured course listed', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore();
    await store.load();
    await tester.pumpWidget(AmgadCoursesApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('دورات الشيخ أمجد سمير'), findsOneWidget);
    expect(find.text('الاستعداد لرمضان ١٤٤٨'), findsWidgets);
  });
}
