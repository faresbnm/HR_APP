import 'package:flutter_test/flutter_test.dart';

import '../lib/main.dart';

void main() {
  testWidgets('App builds', (tester) async {
    await tester.pumpWidget(const RecruitRoleApp());
    await tester.pumpAndSettle();

    expect(find.byType(RecruitRoleApp), findsOneWidget);
  });
}
