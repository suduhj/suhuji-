import 'package:flutter_test/flutter_test.dart';
import 'package:xiuxian_app/main.dart';

void main() {
  testWidgets('App renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const XiuxianApp());
    expect(find.text('运动修仙'), findsOneWidget);
  });

  testWidgets('Cultivation tab renders realm details', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const XiuxianApp());

    await tester.tap(find.text('修为'));
    await tester.pumpAndSettle();

    expect(find.text('阶段进度'), findsOneWidget);
    expect(find.text('境界速查'), findsOneWidget);
  });

  testWidgets('Residence tab renders settings and local data', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const XiuxianApp());

    await tester.tap(find.text('仙府'));
    await tester.pumpAndSettle();

    expect(find.text('主题偏好'), findsOneWidget);
    expect(find.text('身体参数'), findsOneWidget);
    expect(find.text('本地数据'), findsOneWidget);
    expect(find.text('数据管理'), findsOneWidget);
  });
}
