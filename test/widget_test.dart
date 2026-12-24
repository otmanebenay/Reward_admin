import 'package:flutter_test/flutter_test.dart';
import 'package:reward_admin/main.dart';

void main() {
  testWidgets('shows the Reward Admin sign-in screen', (tester) async {
    await tester.pumpWidget(const RewardAdminApp(configured: false));

    expect(find.text('Reward Admin'), findsOneWidget);
    expect(find.text('بوابة المشرفين المستقلة'), findsOneWidget);
    expect(find.text('البريد الإلكتروني'), findsOneWidget);
  });
}
