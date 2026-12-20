// 지금여기 — 기본 확인용 테스트 (flutter test 로 실행)
import 'package:flutter_test/flutter_test.dart';
import 'package:jigeumyeogi/main.dart';

void main() {
  test('전국 17개 시·도와 시·군·구 목록이 들어 있다', () {
    expect(kRegions.length, 17);
    for (final entry in kRegions.entries) {
      expect(entry.value, isNotEmpty, reason: entry.key);
    }
    expect(kRegions['부산']!.contains('강서구'), isTrue);
    expect(kRegions['부산']!.contains('사하구'), isTrue);
    expect(kRegions['서울']!.length, 25);
  });

  test('혼잡도 4단계와 도우미 함수', () {
    expect(CrowdLevel.fromValue(1).label, '여유');
    expect(CrowdLevel.fromValue(2).label, '보통');
    expect(CrowdLevel.fromValue(3).label, '혼잡');
    expect(CrowdLevel.fromValue(4).label, '웨이팅');
    expect(formatNumber(0), '0');
    expect(formatNumber(500), '500');
    expect(formatNumber(1234567), '1,234,567');
    expect(parseQuestionCount([
      {'count': 3}
    ]), 3);
    expect(parseQuestionCount(null), 0);
  });

  testWidgets('Supabase 설정 안내 화면이 그려진다', (tester) async {
    await tester.pumpWidget(const ConfigNeededApp());
    expect(find.text('⚙️ Supabase 설정이 필요해요'), findsOneWidget);
  });
}
