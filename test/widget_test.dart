import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:works_without_signal/main.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('opens the today’s visits screen', (tester) async {
    await tester.pumpWidget(const WorksWithoutSignalApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Today’s visits'), findsOneWidget);
    expect(find.text('Add visit'), findsOneWidget);
  });
}
