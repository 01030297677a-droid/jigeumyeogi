// ============================================================================
//  지금여기 — 실시간 혼잡도 · 웨이팅 공유 앱 (Flutter + Supabase)
//  lib/main.dart
// ============================================================================

import 'dart:async';
import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

// ============================================================================
//  ★★★ 여기 두 줄만 Supabase 프로젝트 값으로 바꿔 주세요. ★★★
//  Supabase 대시보드 > Project Settings > API 에서 복사할 수 있어요.
//  (자세한 순서는 README.md 참고)
// ============================================================================

// ignore: constant_identifier_names
const String SUPABASE_URL = 'https://pjezdmfgovtqekhjjyud.supabase.co';
// ignore: constant_identifier_names
const String SUPABASE_ANON_KEY = 'sb_publishable_c32fL_X2SWtkKNZIfS7iYg_B31taD1c';

// ============================================================================

/// 이용약관 화면에 보여줄 문의 이메일이에요.
// ignore: constant_identifier_names
const String SUPPORT_EMAIL = '01030297677a@gmail.com';

bool get isSupabaseConfigured =>
    !SUPABASE_URL.contains('YOUR-') && !SUPABASE_ANON_KEY.contains('YOUR-');

// ----------------------------------------------------------------------------
//  색상 · 디자인 토큰
// ----------------------------------------------------------------------------
class AppColors {
  static const Color yellow = Color(0xFFFEE500); // 상단 배너 노란색
  static const Color ink = Color(0xFF191919); // 진한 검정
  static const Color bg = Color(0xFFF2F4F8); // 화면 바탕
  static const Color card = Color(0xFFFFFFFF); // 카드 바탕
  static const Color fill = Color(0xFFF3F5F9); // 입력창 · 칩 바탕
  static const Color text = Color(0xFF111214); // 기본 글자
  static const Color quiet = Color(0xFF6B7078); // 보조 글자
  static const Color faint = Color(0xFF9AA0A8); // 흐린 글자
  static const Color line = Color(0xFFE6E9EF); // 구분선
  static const Color blue = Color(0xFF2563EB); // 포인트/질문 강조
  static const Color blueSoft = Color(0xFFEFF4FF);
  static const Color red = Color(0xFFDC2626);
  static const Color redSoft = Color(0xFFFCE8E8);
  static const Color green = Color(0xFF0E8A55);
  static const Color greenSoft = Color(0xFFE3F4EC);
}

// ----------------------------------------------------------------------------
//  앱 진입점
// ----------------------------------------------------------------------------
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  if (!isSupabaseConfigured) {
    runApp(const ConfigNeededApp());
    return;
  }

  try {
    // ignore: deprecated_member_use
    await Supabase.initialize(url: SUPABASE_URL, anonKey: SUPABASE_ANON_KEY);
    runApp(const JigeumyeogiApp());
  } catch (e) {
    runApp(ConfigNeededApp(error: e.toString()));
  }
}

class JigeumyeogiApp extends StatelessWidget {
  const JigeumyeogiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.yellow,
        brightness: Brightness.light,
      ),
    );
    return MaterialApp(
      title: '지금여기',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        textTheme: base.textTheme.apply(
          bodyColor: AppColors.text,
          displayColor: AppColors.text,
        ),
      ),
      home: const TermsGate(),
    );
  }
}

/// SUPABASE_URL / SUPABASE_ANON_KEY 를 아직 안 바꿨을 때 보여주는 안내 화면
class ConfigNeededApp extends StatelessWidget {
  const ConfigNeededApp({super.key, this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '⚙️ Supabase 설정이 필요해요',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'lib/main.dart 파일 맨 위의 두 줄을 Supabase에서 복사한 값으로 바꿔 주세요.\n\n'
                      "const String SUPABASE_URL = 'https://내-프로젝트.supabase.co';\n"
                      "const String SUPABASE_ANON_KEY = '내-anon-key';\n\n"
                      '자세한 순서는 README.md에 있어요.',
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        fontWeight: FontWeight.w600,
                        color: AppColors.quiet,
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        '오류: $error',
                        style: const TextStyle(fontSize: 12, color: AppColors.red),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
//  공통 도우미
// ----------------------------------------------------------------------------
/// Supabase 오류 메시지에서 사람이 읽을 문구만 뽑아요. ('CODE|문구' 형식)
String errorMessage(Object error) {
  if (error is PostgrestException) {
    final parts = error.message.split('|');
    if (parts.length > 1) {
      return parts.sublist(1).join('|').trim();
    }
    return error.message.isEmpty ? '요청을 처리하지 못했어요.' : error.message;
  }
  return '연결에 문제가 있어요. 잠시 후 다시 시도해 주세요.\n($error)';
}

OverlayEntry? _toastEntry;
Timer? _toastTimer;

/// 열려 있는 시트보다 위에 안내 문구를 잠깐 보여줘요.
void showAppToast(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _toastTimer?.cancel();
  _toastEntry?.remove();

  final entry = OverlayEntry(
    builder: (ctx) {
      final media = MediaQuery.of(ctx);
      return Positioned(
        left: 24,
        right: 24,
        bottom: media.viewInsets.bottom + media.padding.bottom + 24,
        child: IgnorePointer(
          child: Material(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.yellow,
                  fontSize: 13.5,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  _toastEntry = entry;
  overlay.insert(entry);
  _toastTimer = Timer(const Duration(milliseconds: 2600), () {
    entry.remove();
    if (_toastEntry == entry) _toastEntry = null;
  });
}

String relativeTime(DateTime? time) {
  if (time == null) return '방금';
  final diff = DateTime.now().difference(time);
  if (diff.isNegative || diff.inMinutes < 1) return '방금';
  if (diff.inMinutes < 60) return '${diff.inMinutes}분 전';
  if (diff.inHours < 24) return '${diff.inHours}시간 전';
  if (diff.inDays < 30) return '${diff.inDays}일 전';
  final mm = time.month.toString().padLeft(2, '0');
  final dd = time.day.toString().padLeft(2, '0');
  return '${time.year}.$mm.$dd';
}

String formatNumber(int value) {
  final negative = value < 0;
  final s = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return '${negative ? '-' : ''}$buf';
}

String emojiForCategory(String category) {
  switch (category) {
    case '쇼핑몰':
      return '🛍️';
    case '공항':
      return '✈️';
    case '병원':
      return '🏥';
    case '맛집':
      return '🍽️';
    case '카페':
      return '☕';
    default:
      return '📍';
  }
}

DateTime? parseTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value.toLocal();
  final s = value.toString();
  if (s.isEmpty) return null;
  return DateTime.tryParse(s)?.toLocal();
}

/// `questions(count)` 임베드 결과에서 질문 수를 꺼내요.
int parseQuestionCount(dynamic value) {
  if (value is List && value.isNotEmpty && value.first is Map) {
    final count = (value.first as Map)['count'];
    if (count is num) return count.toInt();
  }
  if (value is num) return value.toInt();
  return 0;
}

// ----------------------------------------------------------------------------
//  혼잡도 4단계
// ----------------------------------------------------------------------------
enum CrowdLevel {
  free(1, '여유', Color(0xFF0E8A55), Color(0xFFE3F4EC)),
  normal(2, '보통', Color(0xFF1D5FD6), Color(0xFFE6EFFC)),
  busy(3, '혼잡', Color(0xFFC26B00), Color(0xFFFDF1DF)),
  wait(4, '웨이팅', Color(0xFFDC2626), Color(0xFFFCE8E8));

  const CrowdLevel(this.value, this.label, this.color, this.softBg);

  final int value;
  final String label;
  final Color color;
  final Color softBg;

  static CrowdLevel fromValue(int? value) {
    for (final level in CrowdLevel.values) {
      if (level.value == value) return level;
    }
    return CrowdLevel.normal;
  }
}

// ----------------------------------------------------------------------------
//  대한민국 전국 17개 시·도 + 전체 시·군·구
// ----------------------------------------------------------------------------
const String kAllCity = '전국';
const String kAllDistrict = '전체';

const Map<String, List<String>> kRegions = {
  '서울': [
    '강남구', '강동구', '강북구', '강서구', '관악구', '광진구', '구로구', '금천구', '노원구',
    '도봉구', '동대문구', '동작구', '마포구', '서대문구', '서초구', '성동구', '성북구', '송파구',
    '양천구', '영등포구', '용산구', '은평구', '종로구', '중구', '중랑구',
  ],
  '부산': [
    '강서구', '금정구', '기장군', '남구', '동구', '동래구', '부산진구', '북구', '사상구',
    '사하구', '서구', '수영구', '연제구', '영도구', '중구', '해운대구',
  ],
  '대구': ['군위군', '남구', '달서구', '달성군', '동구', '북구', '서구', '수성구', '중구'],
  '인천': ['강화군', '계양구', '남동구', '동구', '미추홀구', '부평구', '서구', '연수구', '옹진군', '중구'],
  '광주': ['광산구', '남구', '동구', '북구', '서구'],
  '대전': ['대덕구', '동구', '서구', '유성구', '중구'],
  '울산': ['남구', '동구', '북구', '울주군', '중구'],
  '세종': ['세종시'],
  '경기': [
    '가평군', '고양시', '과천시', '광명시', '광주시', '구리시', '군포시', '김포시', '남양주시',
    '동두천시', '부천시', '성남시', '수원시', '시흥시', '안산시', '안성시', '안양시', '양주시',
    '양평군', '여주시', '연천군', '오산시', '용인시', '의왕시', '의정부시', '이천시', '파주시',
    '평택시', '포천시', '하남시', '화성시',
  ],
  '강원': [
    '강릉시', '고성군', '동해시', '삼척시', '속초시', '양구군', '양양군', '영월군', '원주시',
    '인제군', '정선군', '철원군', '춘천시', '태백시', '평창군', '홍천군', '화천군', '횡성군',
  ],
  '충북': [
    '괴산군', '단양군', '보은군', '영동군', '옥천군', '음성군', '제천시', '증평군', '진천군',
    '청주시', '충주시',
  ],
  '충남': [
    '계룡시', '공주시', '금산군', '논산시', '당진시', '보령시', '부여군', '서산시', '서천군',
    '아산시', '예산군', '천안시', '청양군', '태안군', '홍성군',
  ],
  '전북': [
    '고창군', '군산시', '김제시', '남원시', '무주군', '부안군', '순창군', '완주군', '익산시',
    '임실군', '장수군', '전주시', '정읍시', '진안군',
  ],
  '전남': [
    '강진군', '고흥군', '곡성군', '광양시', '구례군', '나주시', '담양군', '목포시', '무안군',
    '보성군', '순천시', '신안군', '여수시', '영광군', '영암군', '완도군', '장성군', '장흥군',
    '진도군', '함평군', '해남군', '화순군',
  ],
  '경북': [
    '경산시', '경주시', '고령군', '구미시', '김천시', '문경시', '봉화군', '상주시', '성주군',
    '안동시', '영덕군', '영양군', '영주시', '영천시', '예천군', '울릉군', '울진군', '의성군',
    '청도군', '청송군', '칠곡군', '포항시',
  ],
  '경남': [
    '거제시', '거창군', '고성군', '김해시', '남해군', '밀양시', '사천시', '산청군', '양산시',
    '의령군', '진주시', '창녕군', '창원시', '통영시', '하동군', '함안군', '함양군', '합천군',
  ],
  '제주': ['서귀포시', '제주시'],
};

// ----------------------------------------------------------------------------
//  데이터 모델
// ----------------------------------------------------------------------------
class AnonUser {
  const AnonUser({required this.id, required this.nickname, required this.points});

  final String id;
  final String nickname;
  final int points;

  factory AnonUser.fromMap(Map<String, dynamic> map) => AnonUser(
        id: map['id'].toString(),
        nickname: (map['nickname'] ?? '익명').toString(),
        points: (map['points'] as num?)?.toInt() ?? 0,
      );
}

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.city,
    required this.district,
    required this.areaLabel,
    required this.category,
    required this.currentLevel,
    required this.latestQuote,
    required this.latestReportAt,
    required this.questionCount,
  });

  final String id;
  final String name;
  final String city;
  final String district;
  final String areaLabel;
  final String category;
  final int currentLevel;
  final String latestQuote;
  final DateTime? latestReportAt;
  final int questionCount;

  CrowdLevel get level => CrowdLevel.fromValue(currentLevel);

  String get displayArea => areaLabel.trim().isEmpty ? '$city $district' : areaLabel;

  factory Place.fromMap(Map<String, dynamic> map) {
    return Place(
      id: map['id'].toString(),
      name: (map['name'] ?? '').toString(),
      city: (map['city'] ?? '').toString(),
      district: (map['district'] ?? '').toString(),
      areaLabel: (map['area_label'] ?? '').toString(),
      category: (map['category'] ?? '기타').toString(),
      currentLevel: (map['current_level'] as num?)?.toInt() ?? 2,
      latestQuote: (map['latest_quote'] ?? '').toString(),
      latestReportAt: parseTime(map['latest_report_at']),
      questionCount: parseQuestionCount(map['questions']),
    );
  }
}

class Question {
  const Question({
    required this.id,
    required this.placeId,
    required this.userId,
    required this.content,
    required this.answer,
    required this.createdAt,
    required this.answeredAt,
  });

  final String id;
  final String placeId;
  final String userId;
  final String content;
  final String? answer;
  final DateTime? createdAt;
  final DateTime? answeredAt;

  bool get hasAnswer => answer != null && answer!.trim().isNotEmpty;

  factory Question.fromMap(Map<String, dynamic> map) => Question(
        id: map['id'].toString(),
        placeId: (map['place_id'] ?? '').toString(),
        userId: (map['user_id'] ?? '').toString(),
        content: (map['content'] ?? '').toString(),
        answer: map['answer']?.toString(),
        createdAt: parseTime(map['created_at']),
        answeredAt: parseTime(map['answered_at']),
      );
}

class ReportResult {
  const ReportResult({required this.points, required this.awarded, required this.quote});

  final int points;
  final int awarded;
  final String quote;
}

class QuestionResult {
  const QuestionResult({required this.points, required this.used});

  final int points;
  final int used;
}

// ----------------------------------------------------------------------------
//  Supabase 통신
// ----------------------------------------------------------------------------
class AppApi {
  AppApi(this._db);

  final SupabaseClient _db;

  static const int reportReward = 500;
  static const int questionCost = 100;

  static const String _placeColumns =
      'id, name, city, district, area_label, category, current_level, '
      'latest_quote, latest_report_at';

  /// 기기 UUID로 익명 사용자를 찾고, 없으면 기본 0P로 새로 등록해요.
  Future<AnonUser> fetchOrCreateUser(String id, String nickname) async {
    final existing = await _db
        .from('users_anon')
        .select('id, nickname, points')
        .eq('id', id)
        .maybeSingle();
    if (existing != null) {
      return AnonUser.fromMap(Map<String, dynamic>.from(existing));
    }

    try {
      final inserted = await _db
          .from('users_anon')
          .insert({'id': id, 'nickname': nickname, 'points': 0})
          .select('id, nickname, points')
          .single();
      return AnonUser.fromMap(Map<String, dynamic>.from(inserted));
    } on PostgrestException catch (e) {
      // 같은 UUID가 동시에 두 번 들어온 경우 한 번 더 조회해요.
      if (e.code == '23505') {
        final again = await _db
            .from('users_anon')
            .select('id, nickname, points')
            .eq('id', id)
            .maybeSingle();
        if (again != null) {
          return AnonUser.fromMap(Map<String, dynamic>.from(again));
        }
      }
      rethrow;
    }
  }

  Future<List<Place>> fetchPlaces() async {
    final data = await _db
        .from('places')
        .select('$_placeColumns, questions(count)')
        .order('latest_report_at', ascending: false);
    return (data as List)
        .map((row) => Place.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<List<Question>> fetchQuestions(String placeId) async {
    final data = await _db
        .from('questions')
        .select('id, place_id, user_id, content, answer, created_at, answered_at')
        .eq('place_id', placeId)
        .order('created_at', ascending: false);
    return (data as List)
        .map((row) => Question.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  /// 현장 상태 제보 → +500P 적립 (RPC 안에서 제보 저장·장소 갱신·포인트 적립을 한 번에)
  Future<ReportResult> submitReport({
    required String userId,
    required String placeId,
    required CrowdLevel level,
    String? comment,
  }) async {
    final trimmed = (comment ?? '').trim();
    final res = await _db.rpc('submit_report', params: {
      'p_user_id': userId,
      'p_place_id': placeId,
      'p_level': level.value,
      'p_comment': trimmed.isEmpty ? null : trimmed,
    });
    await _registerAuthor(userId, ContentTarget.quote, placeId);
    final map = Map<String, dynamic>.from(res as Map);
    return ReportResult(
      points: (map['points'] as num?)?.toInt() ?? 0,
      awarded: (map['awarded'] as num?)?.toInt() ?? reportReward,
      quote: (map['quote'] ?? '').toString(),
    );
  }

  // ---- 신고 · 차단 (supabase_safety.sql 필요) ----

  /// 답변·한 줄 제보를 누가 썼는지 서버에만 기록해요. (작성자 차단에 사용)
  Future<void> _registerAuthor(String userId, String kind, String targetId) async {
    try {
      await _db.rpc('register_content_author', params: {
        'p_user_id': userId,
        'p_kind': kind,
        'p_target_id': targetId,
      });
    } catch (_) {
      // 글은 이미 저장됐으니 조용히 넘어가요.
    }
  }

  Future<void> reportContent({
    required String userId,
    required ContentTarget target,
    required String reason,
    required String detail,
  }) async {
    await _db.rpc('report_content', params: {
      'p_user_id': userId,
      'p_kind': target.kind,
      'p_target_id': target.id,
      'p_reason': reason,
      'p_detail': detail.trim(),
      'p_snapshot': target.snapshot,
    });
  }

  /// 결과: 'blocked'(차단됨) · 'self'(내 글) · 'unknown'(작성자 기록 없음)
  Future<String> blockAuthor({required String userId, required ContentTarget target}) async {
    final res = await _db.rpc('block_content_author', params: {
      'p_user_id': userId,
      'p_kind': target.kind,
      'p_target_id': target.id,
    });
    return res.toString();
  }

  Future<void> unblockAll(String userId) async {
    await _db.rpc('unblock_all_authors', params: {'p_user_id': userId});
  }

  /// 내가 차단한 사람들이 쓴 글 목록 ('종류:ID' 형식)
  Future<Set<String>> fetchHiddenContent(String userId) async {
    final res = await _db.rpc('hidden_content', params: {'p_user_id': userId});
    return (res as List).map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      return '${map['kind']}:${map['target_id']}';
    }).toSet();
  }

  /// 실시간 질문 작성 → -100P 차감 (100P 미만이면 서버가 거절해요)
  Future<QuestionResult> submitQuestion({
    required String userId,
    required String placeId,
    required String content,
  }) async {
    final res = await _db.rpc('submit_question', params: {
      'p_user_id': userId,
      'p_place_id': placeId,
      'p_content': content.trim(),
    });
    final map = Map<String, dynamic>.from(res as Map);
    return QuestionResult(
      points: (map['points'] as num?)?.toInt() ?? 0,
      used: (map['used'] as num?)?.toInt() ?? questionCost,
    );
  }

  Future<void> submitAnswer({
    required String questionId,
    required String userId,
    required String answer,
  }) async {
    await _db.rpc('submit_answer', params: {
      'p_question_id': questionId,
      'p_user_id': userId,
      'p_answer': answer.trim(),
    });
    await _registerAuthor(userId, ContentTarget.answer, questionId);
  }

  /// 새 장소 등록
  Future<Place> createPlace({
    required String userId,
    required String name,
    required String city,
    required String district,
  }) async {
    final payload = <String, dynamic>{
      'name': name.trim(),
      'city': city,
      'district': district,
      'area_label': '$city $district',
      'category': '기타',
      'current_level': CrowdLevel.normal.value,
      'latest_quote': '방금 등록된 장소예요. 현장 상태를 제보해 주세요!',
      'latest_report_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (userId.isNotEmpty) {
      payload['created_by'] = userId;
    }
    final row = await _db
        .from('places')
        .insert(payload)
        .select(_placeColumns)
        .single();
    return Place.fromMap(Map<String, dynamic>.from(row));
  }
}

// ----------------------------------------------------------------------------
//  신고 · 차단
// ----------------------------------------------------------------------------
const String kHiddenText = '신고하거나 차단해서 숨긴 글이에요.';

const List<String> kReportReasons = [
  '거짓 정보예요',
  '욕설 · 비방 · 혐오 표현이에요',
  '광고 · 도배예요',
  '음란하거나 불쾌한 내용이에요',
  '개인정보가 들어 있어요',
  '기타',
];

/// 신고하거나 차단할 수 있는 글 하나를 가리켜요.
class ContentTarget {
  const ContentTarget({
    required this.kind,
    required this.id,
    required this.snapshot,
    this.stamp = '',
  });

  static const String place = 'place';
  static const String quote = 'quote';
  static const String question = 'question';
  static const String answer = 'answer';

  final String kind;
  final String id;

  /// 신고 당시의 내용 (나중에 바뀌어도 운영자가 확인할 수 있게 함께 보내요)
  final String snapshot;

  /// 한 줄 제보는 계속 바뀌므로, 숨길 때 제보 시각까지 함께 구분해요.
  final String stamp;

  String get blockKey => '$kind:$id';
  String get localKey => stamp.isEmpty ? blockKey : '$blockKey:$stamp';

  factory ContentTarget.ofPlace(Place p) =>
      ContentTarget(kind: place, id: p.id, snapshot: p.name);

  factory ContentTarget.ofQuote(Place p) => ContentTarget(
        kind: quote,
        id: p.id,
        snapshot: p.latestQuote,
        stamp: (p.latestReportAt?.millisecondsSinceEpoch ?? 0).toString(),
      );

  factory ContentTarget.ofQuestion(Question q) =>
      ContentTarget(kind: question, id: q.id, snapshot: q.content);

  factory ContentTarget.ofAnswer(Question q) =>
      ContentTarget(kind: answer, id: q.id, snapshot: q.answer ?? '');
}

/// 숨긴 글을 관리해요. 신고한 글은 이 기기에, 차단한 사람은 서버에 저장돼요.
class SafetyStore extends ChangeNotifier {
  SafetyStore(this._api);

  static const String _prefsKey = 'jigeumyeogi_hidden_v1';

  final AppApi _api;
  String _userId = '';
  Set<String> _local = {};
  Set<String> _blocked = {};
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool isHidden(ContentTarget target) =>
      _local.contains(target.localKey) || _blocked.contains(target.blockKey);

  Future<void> init(String userId) async {
    _userId = userId;
    final prefs = await SharedPreferences.getInstance();
    _local = (prefs.getStringList(_prefsKey) ?? const <String>[]).toSet();
    _notify();
  }

  Future<void> refresh() async {
    if (_userId.isEmpty) return;
    try {
      final next = await _api.fetchHiddenContent(_userId);
      if (next.length == _blocked.length && next.containsAll(_blocked)) return;
      _blocked = next;
      _notify();
    } catch (_) {
      // 목록을 못 불러와도 앱은 계속 쓸 수 있게 해요.
    }
  }

  Future<void> report(ContentTarget target, String reason, String detail) async {
    await _api.reportContent(
      userId: _userId,
      target: target,
      reason: reason,
      detail: detail,
    );
    await _hideLocally(target);
  }

  Future<String> block(ContentTarget target) async {
    final status = await _api.blockAuthor(userId: _userId, target: target);
    if (status == 'blocked') {
      _blocked = {..._blocked, target.blockKey};
      _notify();
      await refresh();
    } else if (status == 'unknown') {
      await _hideLocally(target);
    }
    return status;
  }

  Future<void> resetAll() async {
    await _api.unblockAll(_userId);
    _local = {};
    _blocked = {};
    await _save();
    _notify();
  }

  Future<void> _hideLocally(ContentTarget target) async {
    _local = {..._local, target.localKey};
    _notify();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, _local.toList());
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }
}

/// 신고·차단을 진행하고, 글이 숨겨졌으면 true를 돌려줘요.
Future<bool> runSafetyAction({
  required BuildContext context,
  required String action,
  required SafetyStore safety,
  required ContentTarget target,
  required ValueChanged<String> onToast,
}) async {
  if (action == _SafetyMenu.report) {
    final draft = await showModalBottomSheet<_ReportDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ReportSheet(target: target),
    );
    if (draft == null) return false;
    try {
      await safety.report(target, draft.reason, draft.detail);
      onToast('신고를 접수하고 글을 숨겼어요.');
      return true;
    } catch (e) {
      onToast('신고를 보내지 못했어요. ${errorMessage(e)}');
      return false;
    }
  }

  final ok = await _confirm(
    context,
    title: '작성자를 차단할까요?',
    message: '이 사람이 쓴 장소·제보·질문·답변이 모두 보이지 않게 돼요.',
    confirmLabel: '차단하기',
  );
  if (!ok) return false;
  try {
    final status = await safety.block(target);
    switch (status) {
      case 'blocked':
        onToast('작성자를 차단했어요.');
        return true;
      case 'self':
        onToast('내가 쓴 글이에요.');
        return false;
      default:
        onToast('작성자 기록이 없어 이 글만 숨겼어요.');
        return true;
    }
  } catch (e) {
    onToast('차단하지 못했어요. ${errorMessage(e)}');
    return false;
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(
        title,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
      ),
      content: Text(
        message,
        style: const TextStyle(
          fontSize: 14,
          height: 1.5,
          fontWeight: FontWeight.w600,
          color: AppColors.quiet,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text(
            '취소',
            style: TextStyle(color: AppColors.quiet, fontWeight: FontWeight.w700),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.ink,
            foregroundColor: AppColors.yellow,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// 글 옆에 붙는 ⋮ 메뉴 (신고하기 / 작성자 차단하기)
class _SafetyMenu extends StatelessWidget {
  const _SafetyMenu({required this.onSelected});

  static const String report = 'report';
  static const String block = 'block';

  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.text,
    );
    return PopupMenuButton<String>(
      tooltip: '신고 · 차단',
      color: AppColors.card,
      icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppColors.quiet),
      onSelected: onSelected,
      itemBuilder: (ctx) => const [
        PopupMenuItem<String>(value: report, child: Text('신고하기', style: style)),
        PopupMenuItem<String>(value: block, child: Text('작성자 차단하기', style: style)),
      ],
    );
  }
}

class _ReportDraft {
  const _ReportDraft({required this.reason, required this.detail});

  final String reason;
  final String detail;
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.target});

  final ContentTarget target;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final TextEditingController _detailController = TextEditingController();
  String? _reason;

  @override
  void dispose() {
    _detailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final reason = _reason;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '신고하는 이유를 골라 주세요',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '"${widget.target.snapshot}"',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.quiet,
                  ),
                ),
                const SizedBox(height: 12),
                ...kReportReasons.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: item == reason ? AppColors.yellow : AppColors.fill,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _reason = item),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                              if (item == reason)
                                const Icon(Icons.check_rounded, size: 20, color: AppColors.ink),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: _detailController,
                  maxLength: 200,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '자세한 내용 (선택)',
                    hintStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.faint,
                    ),
                    filled: true,
                    fillColor: AppColors.fill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.red,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFB9BCC2),
                      disabledForegroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: reason == null
                        ? null
                        : () => Navigator.of(context).pop(
                              _ReportDraft(reason: reason, detail: _detailController.text),
                            ),
                    child: const Text(
                      '신고하기',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
//  이용약관 동의
// ----------------------------------------------------------------------------
const String _termsPrefsKey = 'jigeumyeogi_terms_v1';

const String kTermsText = '''
1. 서비스 소개
지금여기는 사용자들이 장소의 혼잡도와 대기 상황을 서로 알려 주는 앱이에요. 사용자가 올린 정보는 실제와 다를 수 있어요.

2. 올리면 안 되는 내용
· 사실이 아닌 제보나 다른 사람을 속이는 내용
· 욕설, 비방, 괴롭힘, 차별·혐오 표현
· 음란하거나 폭력적인 내용, 불법적인 내용
· 전화번호, 주소, 차량 번호 같은 개인정보
· 광고, 도배, 포인트를 얻기 위한 반복 제보

3. 신고와 차단
글 옆의 ⋮ 메뉴에서 신고하거나 작성자를 차단할 수 있어요. 운영자는 신고 내용을 확인해 약관을 어긴 글을 삭제하고, 작성자의 이용을 제한할 수 있어요.

4. 포인트
포인트는 앱 안에서 질문할 때만 쓸 수 있고, 현금으로 바꿀 수 없어요. 앱을 지우면 포인트가 이어지지 않을 수 있어요.

5. 저장하는 정보
앱이 자동으로 만든 사용자 ID, 닉네임, 포인트와 작성한 장소·제보·질문·답변, 신고·차단 기록을 저장해요. 작성한 장소·제보·질문·답변은 다른 사용자에게 공개돼요.
''';

/// 약관에 동의하기 전에는 앱을 쓸 수 없어요.
class TermsGate extends StatefulWidget {
  const TermsGate({super.key});

  @override
  State<TermsGate> createState() => _TermsGateState();
}

class _TermsGateState extends State<TermsGate> {
  bool? _agreed;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var agreed = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      agreed = prefs.getBool(_termsPrefsKey) ?? false;
    } catch (_) {
      // 읽지 못하면 다시 동의를 받아요.
    }
    if (!mounted) return;
    setState(() => _agreed = agreed);
  }

  Future<void> _agree() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_termsPrefsKey, true);
    } catch (_) {
      // 저장하지 못하면 다음에 열 때 다시 물어봐요.
    }
    if (!mounted) return;
    setState(() => _agreed = true);
  }

  @override
  Widget build(BuildContext context) {
    final agreed = _agreed;
    if (agreed == null) {
      return const Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(child: CircularProgressIndicator(color: AppColors.ink)),
      );
    }
    return agreed ? const HomePage() : TermsPage(onAgree: _agree);
  }
}

/// [onAgree]가 있으면 동의 버튼을, 없으면 닫기 버튼을 보여줘요.
class TermsPage extends StatelessWidget {
  const TermsPage({super.key, this.onAgree});

  final VoidCallback? onAgree;

  @override
  Widget build(BuildContext context) {
    final agree = onAgree;
    return Scaffold(
      backgroundColor: AppColors.card,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 24, 22, 12),
              child: Text(
                '지금여기 이용약관',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.text,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                child: Text(
                  SUPPORT_EMAIL.isEmpty ? kTermsText : '$kTermsText\n문의: $SUPPORT_EMAIL',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.65,
                    fontWeight: FontWeight.w500,
                    color: AppColors.text,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    foregroundColor: AppColors.yellow,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: agree ?? (() => Navigator.of(context).pop()),
                  child: Text(
                    agree == null ? '닫기' : '동의하고 시작하기',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
//  홈 화면
// ----------------------------------------------------------------------------
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final AppApi _api = AppApi(Supabase.instance.client);
  late final SafetyStore _safety = SafetyStore(_api);
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<int> _liveTick = ValueNotifier<int>(0);
  final Uuid _uuid = const Uuid();

  bool _loading = true;
  String? _error;
  AnonUser? _user;
  List<Place> _places = [];
  String _selectedCity = '부산';
  String _selectedDistrict = kAllDistrict;
  String _searchQuery = '';
  RealtimeChannel? _channel;
  Timer? _reloadTimer;

  static const List<String> _nickAdjectives = [
    '빠른', '용감한', '산뜻한', '반짝이는', '든든한', '다정한',
    '씩씩한', '영리한', '느긋한', '활기찬', '포근한', '명랑한',
  ];
  static const List<String> _nickNouns = [
    '물음표', '지도핀', '신호등', '산책자', '구름', '호랑이',
    '고양이', '바람', '나침반', '등대', '해바라기', '별사탕',
  ];

  @override
  void initState() {
    super.initState();
    _safety.addListener(_onSafetyChanged);
    _bootstrap();
  }

  void _onSafetyChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _reloadTimer?.cancel();
    _searchController.dispose();
    _liveTick.dispose();
    _safety.removeListener(_onSafetyChanged);
    _safety.dispose();
    final channel = _channel;
    if (channel != null) {
      Supabase.instance.client.removeChannel(channel);
    }
    super.dispose();
  }

  String _randomNickname() {
    final r = Random();
    final a = _nickAdjectives[r.nextInt(_nickAdjectives.length)];
    final n = _nickNouns[r.nextInt(_nickNouns.length)];
    return '$a $n';
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _ensureUser();
      await _loadPlaces();
      _subscribeLive();
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Supabase에서 정보를 불러오지 못했어요.\n\n'
            '① supabase_schema.sql을 Supabase SQL Editor에서 실행했는지\n'
            '② lib/main.dart 맨 위의 SUPABASE_URL / SUPABASE_ANON_KEY가 맞는지\n'
            '확인한 뒤 다시 시도해 주세요.\n\n(${errorMessage(e)})';
      });
    }
  }

  /// 무가입 익명 세션: 기기 UUID를 로컬에 저장하고 users_anon에 등록(기본 0P)
  Future<void> _ensureUser() async {
    final prefs = await SharedPreferences.getInstance();

    var id = prefs.getString('jigeumyeogi_user_id');
    if (id == null || id.isEmpty) {
      id = _uuid.v4();
      await prefs.setString('jigeumyeogi_user_id', id);
    }

    var nickname = prefs.getString('jigeumyeogi_nickname');
    if (nickname == null || nickname.trim().isEmpty) {
      nickname = _randomNickname();
      await prefs.setString('jigeumyeogi_nickname', nickname);
    }

    final user = await _api.fetchOrCreateUser(id, nickname);
    await _safety.init(user.id);
    if (!mounted) return;
    setState(() => _user = user);
  }

  Future<void> _loadPlaces() async {
    final list = await _api.fetchPlaces();
    await _safety.refresh();
    if (!mounted) return;
    setState(() => _places = list);
  }

  Future<void> _reloadSilently() async {
    try {
      await _loadPlaces();
    } catch (_) {
      // 조용히 넘어가요. (다음 새로고침 때 다시 불러와요)
    }
  }

  Future<void> _refreshAll() async {
    try {
      await _loadPlaces();
      final user = _user;
      if (user != null) {
        final refreshed = await _api.fetchOrCreateUser(user.id, user.nickname);
        if (mounted) setState(() => _user = refreshed);
      }
    } catch (e) {
      if (mounted) _showToast('새로고침에 실패했어요. ${errorMessage(e)}');
    }
  }

  /// 장소·질문이 바뀌면 실시간으로 바로 새로고침해요.
  void _subscribeLive() {
    if (_channel != null) return;
    _channel = Supabase.instance.client
        .channel('jigeumyeogi-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'places',
          callback: (payload) {
            _scheduleLiveReload();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'questions',
          callback: (payload) {
            _scheduleLiveReload();
          },
        )
        .subscribe();
  }

  void _scheduleLiveReload() {
    _reloadTimer?.cancel();
    _reloadTimer = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      await _reloadSilently();
      if (!mounted) return;
      _liveTick.value = _liveTick.value + 1;
    });
  }

  void _updatePoints(int points) {
    final user = _user;
    if (user == null || !mounted) return;
    setState(() {
      _user = AnonUser(id: user.id, nickname: user.nickname, points: points);
    });
  }

  void _showToast(String message) {
    if (!mounted) return;
    showAppToast(context, message);
  }

  // ---- 목록 필터 -----------------------------------------------------------

  List<Place> get _visiblePlaces {
    final q = _searchQuery.trim().toLowerCase();
    final places = _places.where((p) => !_safety.isHidden(ContentTarget.ofPlace(p)));
    if (q.isNotEmpty) {
      // 검색 중에는 지역 필터와 상관없이 전국에서 찾아요.
      return places.where((p) {
        return p.name.toLowerCase().contains(q) ||
            p.displayArea.toLowerCase().contains(q) ||
            p.city.toLowerCase().contains(q) ||
            p.district.toLowerCase().contains(q);
      }).toList();
    }
    return places.where((p) {
      final matchCity = _selectedCity == kAllCity || p.city == _selectedCity;
      final matchDistrict = _selectedCity == kAllCity ||
          _selectedDistrict == kAllDistrict ||
          p.district == _selectedDistrict;
      return matchCity && matchDistrict;
    }).toList();
  }

  String get _regionLabel {
    if (_selectedCity == kAllCity) return '전국 전체';
    if (_selectedDistrict == kAllDistrict) return '$_selectedCity 전체';
    return '$_selectedCity $_selectedDistrict';
  }

  // ---- 시트 열기 -----------------------------------------------------------

  Future<void> _pickCity() async {
    final options = <String>[kAllCity, ...kRegions.keys];
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _OptionSheet(
        title: '시·도 선택',
        options: options,
        selected: _selectedCity,
        labelBuilder: (value) => value == kAllCity ? '전국 (모든 지역 보기)' : value,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedCity = picked;
      _selectedDistrict = kAllDistrict;
    });
  }

  Future<void> _pickDistrict() async {
    final districts = kRegions[_selectedCity] ?? const <String>[];
    if (districts.isEmpty) return;
    final options = <String>[kAllDistrict, ...districts];
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _OptionSheet(
        title: '$_selectedCity 시·군·구 선택',
        options: options,
        selected: _selectedDistrict,
        labelBuilder: (value) => value == kAllDistrict ? '$_selectedCity 전체' : value,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDistrict = picked);
  }

  Future<void> _openDetailSheet(Place place) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x8C0F172A),
      builder: (ctx) => _PlaceDetailSheet(
        api: _api,
        safety: _safety,
        place: place,
        user: _user ?? const AnonUser(id: '', nickname: '익명', points: 0),
        liveTick: _liveTick,
        onPointsChanged: _updatePoints,
        onPlaceChanged: _reloadSilently,
        onToast: _showToast,
      ),
    );
  }

  Future<void> _openAddPlaceSheet({String? prefillName}) async {
    final created = await showModalBottomSheet<Place>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x8C0F172A),
      builder: (ctx) => _AddPlaceSheet(
        api: _api,
        userId: _user?.id ?? '',
        initialName: prefillName ?? '',
        initialCity: _selectedCity == kAllCity ? '부산' : _selectedCity,
        initialDistrict: _selectedDistrict == kAllDistrict ? null : _selectedDistrict,
      ),
    );
    if (created == null || !mounted) return;
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedCity = created.city;
      _selectedDistrict = created.district;
    });
    await _reloadSilently();
    if (!mounted) return;
    _showToast('새 장소를 등록했어요!');
    await _openDetailSheet(created);
  }

  // ---- 화면 ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refreshAll,
          color: AppColors.ink,
          backgroundColor: AppColors.yellow,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              _buildBanner(),
              const SizedBox(height: 12),
              _buildSearchCard(),
              const SizedBox(height: 12),
              _buildRegionCard(),
              const SizedBox(height: 12),
              ..._buildBody(),
              const SizedBox(height: 8),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    const style = TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
      color: AppColors.quiet,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (ctx) => const TermsPage()),
          ),
          child: const Text('이용약관', style: style),
        ),
        TextButton(
          onPressed: _resetSafety,
          child: const Text('차단 · 숨김 해제', style: style),
        ),
      ],
    );
  }

  Future<void> _resetSafety() async {
    final ok = await _confirm(
      context,
      title: '차단 · 숨김 해제',
      message: '차단한 사람과 숨긴 글을 모두 다시 볼 수 있게 돼요.',
      confirmLabel: '모두 해제',
    );
    if (!ok || !mounted) return;
    try {
      await _safety.resetAll();
      _showToast('차단과 숨김을 모두 해제했어요.');
    } catch (e) {
      _showToast(errorMessage(e));
    }
  }

  Widget _buildBanner() {
    final points = _user?.points ?? 0;
    final q = _searchQuery.trim();
    final count = _visiblePlaces.length;
    final countLabel = q.isNotEmpty ? "'$q' 검색 결과 $count곳" : '$count곳의 실시간 정보';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(color: Color(0x59FEE500), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 왼쪽: 검은 사각 라운드 물음표(?) 마크
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '?',
                  style: TextStyle(
                    color: AppColors.yellow,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '지금여기',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                        height: 1.15,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      '실시간 혼잡도 · 웨이팅 공유',
                      style: TextStyle(
                        color: Color(0xFF4A3F00),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // 내 보유 포인트 배지
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'P ${formatNumber(points)}',
                  style: const TextStyle(
                    color: AppColors.yellow,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // 새 장소 등록 버튼
              Expanded(
                child: Material(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _openAddPlaceSheet(),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, color: AppColors.yellow, size: 20),
                          SizedBox(width: 4),
                          Text(
                            '새 장소 등록',
                            style: TextStyle(
                              color: AppColors.yellow,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xB8FFFFFF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    countLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF29200C),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            '가기 전에 톡 물어보고, 현장에서 꾹 눌러 알려줘요',
            style: TextStyle(
              color: Color(0xFF42370A),
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Color(0x0D0F172A), blurRadius: 10, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.search_rounded, size: 17, color: AppColors.blue),
              SizedBox(width: 6),
              Text(
                '궁금한 곳 찾기',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            textInputAction: TextInputAction.search,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
            decoration: InputDecoration(
              hintText: '장소, 맛집, 카페, 동네 이름을 입력해 보세요',
              hintStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.faint,
              ),
              filled: true,
              fillColor: AppColors.fill,
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.blue, size: 21),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: '검색어 지우기',
                      icon: const Icon(Icons.close_rounded, size: 19, color: AppColors.quiet),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.blue, width: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionCard() {
    final isNationwide = _selectedCity == kAllCity;
    final districts = kRegions[_selectedCity] ?? const <String>[];
    final chips = isNationwide ? kRegions.keys.toList() : <String>[kAllDistrict, ...districts];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Color(0x0D0F172A), blurRadius: 10, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '지역별 보기',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _regionLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.blue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PickerField(
                  label: '시·도',
                  value: _selectedCity,
                  onTap: _pickCity,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PickerField(
                  label: '시·군·구',
                  value: isNationwide
                      ? '전국 전체'
                      : (_selectedDistrict == kAllDistrict ? '$_selectedCity 전체' : _selectedDistrict),
                  enabled: !isNationwide,
                  onTap: _pickDistrict,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: chips.length,
              separatorBuilder: (context, index) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final name = chips[index];
                final selected = !isNationwide && name == _selectedDistrict;
                return _QuickChip(
                  label: name,
                  selected: selected,
                  onTap: () {
                    setState(() {
                      if (isNationwide) {
                        _selectedCity = name;
                        _selectedDistrict = kAllDistrict;
                      } else {
                        _selectedDistrict = name;
                      }
                    });
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildBody() {
    if (_loading) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator(color: AppColors.ink)),
        ),
      ];
    }

    if (_error != null) {
      return [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              const Icon(Icons.cloud_off_rounded, size: 36, color: AppColors.faint),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: AppColors.quiet,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    foregroundColor: AppColors.yellow,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _bootstrap,
                  child: const Text(
                    '다시 시도',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ];
    }

    final places = _visiblePlaces;
    if (places.isEmpty) {
      final q = _searchQuery.trim();
      return [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Text(q.isEmpty ? '📍' : '🔎', style: const TextStyle(fontSize: 34)),
              const SizedBox(height: 10),
              Text(
                q.isEmpty
                    ? "아직 이 지역에 등록된 장소가 없어요.\n위 '새 장소 등록' 버튼으로 첫 장소를 추가해 보세요!"
                    : "아직 '$q' 정보가 없어요.\n검색어 그대로 새 장소로 등록하고 물어보세요!",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.quiet,
                ),
              ),
              if (q.isNotEmpty) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      foregroundColor: AppColors.yellow,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => _openAddPlaceSheet(prefillName: q),
                    child: Row(
                      children: [
                        const Icon(Icons.add_location_alt_rounded, size: 19),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "'$q' 새 장소로 등록하고 물어보기",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ];
    }

    return [
      ...places.map(
        (place) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _PlaceCard(
            place: place,
            quoteHidden: _safety.isHidden(ContentTarget.ofQuote(place)),
            onTap: () => _openDetailSheet(place),
          ),
        ),
      ),
    ];
  }
}

// ----------------------------------------------------------------------------
//  장소 카드
// ----------------------------------------------------------------------------
class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.place, required this.quoteHidden, required this.onTap});

  final Place place;
  final bool quoteHidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final level = place.level;
    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.fill,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      emojiForCategory(place.category),
                      style: const TextStyle(fontSize: 21),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.text,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          place.displayArea,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.quiet,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _LevelBadge(level: level),
                ],
              ),
              const SizedBox(height: 13),
              // 4칸 신호등 게이지
              Row(
                children: List.generate(4, (index) {
                  final on = index < level.value;
                  return Expanded(
                    child: Container(
                      height: 7,
                      margin: EdgeInsets.only(right: index == 3 ? 0 : 5),
                      decoration: BoxDecoration(
                        color: on ? level.color : const Color(0xFFE5E9F0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 11),
              Text(
                quoteHidden ? kHiddenText : '"${place.latestQuote}"',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF33373F),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    '최근 제보 ${relativeTime(place.latestReportAt)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.faint,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '질문 ${place.questionCount}건',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});

  final CrowdLevel level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: level.softBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: level.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            level.label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: level.color,
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------------------
//  지역 선택 도우미 위젯
// ----------------------------------------------------------------------------
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fill,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.faint,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: enabled ? AppColors.text : AppColors.faint,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.expand_more_rounded,
                size: 20,
                color: enabled ? AppColors.quiet : AppColors.faint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.ink : AppColors.fill,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.yellow : AppColors.quiet,
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionSheet extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
    this.labelBuilder,
  });

  final String title;
  final List<String> options;
  final String selected;
  final String Function(String value)? labelBuilder;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.72;
    final builder = labelBuilder;
    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.quiet),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final value = options[index];
                  final isSelected = value == selected;
                  final label = builder == null ? value : builder(value);
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.of(context).pop(value),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                      margin: const EdgeInsets.only(bottom: 2),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.yellow : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_rounded, size: 20, color: AppColors.ink),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
//  장소 상세 시트 (혼잡도 제보 +500P / 실시간 질문·답변 -100P)
// ----------------------------------------------------------------------------
class _PlaceDetailSheet extends StatefulWidget {
  const _PlaceDetailSheet({
    required this.api,
    required this.safety,
    required this.place,
    required this.user,
    required this.liveTick,
    required this.onPointsChanged,
    required this.onPlaceChanged,
    required this.onToast,
  });

  final AppApi api;
  final SafetyStore safety;
  final Place place;
  final AnonUser user;
  final ValueNotifier<int> liveTick;
  final ValueChanged<int> onPointsChanged;
  final Future<void> Function() onPlaceChanged;
  final ValueChanged<String> onToast;

  @override
  State<_PlaceDetailSheet> createState() => _PlaceDetailSheetState();
}

class _PlaceDetailSheetState extends State<_PlaceDetailSheet> {
  final TextEditingController _commentController = TextEditingController();
  final TextEditingController _questionController = TextEditingController();

  late CrowdLevel _selectedLevel;
  late int _points;
  List<Question> _questions = [];
  bool _loadingQuestions = true;
  bool _submittingReport = false;
  bool _submittingQuestion = false;
  String? _questionWarning;

  @override
  void initState() {
    super.initState();
    _selectedLevel = widget.place.level;
    _points = widget.user.points;
    widget.liveTick.addListener(_onLiveTick);
    widget.safety.addListener(_onSafetyChanged);
    _loadQuestions();
  }

  void _onSafetyChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _runSafety(String action, ContentTarget target) async {
    final hidden = await runSafetyAction(
      context: context,
      action: action,
      safety: widget.safety,
      target: target,
      onToast: widget.onToast,
    );
    if (!hidden || !mounted) return;
    // 장소 자체를 신고·차단했다면 상세 화면도 닫아요.
    if (widget.safety.isHidden(ContentTarget.ofPlace(widget.place))) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    widget.liveTick.removeListener(_onLiveTick);
    widget.safety.removeListener(_onSafetyChanged);
    _commentController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  void _onLiveTick() {
    if (!mounted) return;
    _loadQuestions(silent: true);
  }

  Future<void> _loadQuestions({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() => _loadingQuestions = true);
    }
    try {
      final list = await widget.api.fetchQuestions(widget.place.id);
      await widget.safety.refresh();
      if (!mounted) return;
      setState(() {
        _questions = list;
        _loadingQuestions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingQuestions = false);
    }
  }

  void _applyPoints(int points) {
    setState(() => _points = points);
    widget.onPointsChanged(points);
  }

  Future<void> _submitReport() async {
    if (_submittingReport) return;
    setState(() => _submittingReport = true);
    try {
      final result = await widget.api.submitReport(
        userId: widget.user.id,
        placeId: widget.place.id,
        level: _selectedLevel,
        comment: _commentController.text,
      );
      _applyPoints(result.points);
      await widget.onPlaceChanged();
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onToast('+${result.awarded}P 적립됐어요!');
    } catch (e) {
      if (!mounted) return;
      setState(() => _submittingReport = false);
      widget.onToast(errorMessage(e));
    }
  }

  Future<void> _submitQuestion() async {
    if (_submittingQuestion) return;

    final content = _questionController.text.trim();
    if (content.isEmpty) {
      setState(() => _questionWarning = '질문 내용을 입력해 주세요.');
      return;
    }
    if (_points < AppApi.questionCost) {
      setState(() => _questionWarning = '포인트가 부족해요! 현장 제보로 +500P를 모아 보세요.');
      return;
    }

    setState(() {
      _submittingQuestion = true;
      _questionWarning = null;
    });

    try {
      final result = await widget.api.submitQuestion(
        userId: widget.user.id,
        placeId: widget.place.id,
        content: content,
      );
      _applyPoints(result.points);
      _questionController.clear();
      await _loadQuestions(silent: true);
      await widget.onPlaceChanged();
      if (!mounted) return;
      setState(() => _submittingQuestion = false);
      widget.onToast('-${result.used}P 사용했어요!');
    } catch (e) {
      if (!mounted) return;
      final msg = errorMessage(e);
      setState(() {
        _submittingQuestion = false;
        _questionWarning = msg.contains('포인트') ? msg : null;
      });
      if (!msg.contains('포인트')) {
        widget.onToast(msg);
      }
    }
  }

  Future<void> _promptAnswer(Question question) async {
    var draft = '';
    final answer = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text(
            '답변 달기',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '"${question.content}"',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.quiet,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                autofocus: true,
                maxLines: 3,
                onChanged: (value) => draft = value,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: '예: 지금은 자리 3개 남았어요',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.faint,
                  ),
                  filled: true,
                  fillColor: AppColors.fill,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.blue, width: 1.4),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                '취소',
                style: TextStyle(color: AppColors.quiet, fontWeight: FontWeight.w700),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                foregroundColor: AppColors.yellow,
              ),
              onPressed: () => Navigator.of(ctx).pop(draft.trim()),
              child: const Text('답변 등록', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    );

    if (answer == null || answer.isEmpty || !mounted) return;

    try {
      await widget.api.submitAnswer(
        questionId: question.id,
        userId: widget.user.id,
        answer: answer,
      );
      await _loadQuestions(silent: true);
      await widget.onPlaceChanged();
      if (!mounted) return;
      widget.onToast('답변을 등록했어요!');
    } catch (e) {
      if (!mounted) return;
      widget.onToast(errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final sheetMaxHeight = MediaQuery.of(context).size.height * 0.9;
    final quoteTarget = ContentTarget.ofQuote(place);
    final questions = _questions
        .where((q) => !widget.safety.isHidden(ContentTarget.ofQuestion(q)))
        .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: sheetMaxHeight),
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.line,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            place.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.text,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            place.displayArea,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.quiet,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _SafetyMenu(
                      onSelected: (action) =>
                          _runSafety(action, ContentTarget.ofPlace(place)),
                    ),
                    IconButton(
                      tooltip: '닫기',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: AppColors.quiet),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _LevelBadge(level: place.level),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '최근 제보 ${relativeTime(place.latestReportAt)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.faint,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '내 포인트 P ${formatNumber(_points)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AppColors.yellow,
                        ),
                      ),
                    ),
                  ],
                ),
                if (place.latestQuote.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 4, 2, 4),
                    decoration: BoxDecoration(
                      color: AppColors.fill,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.safety.isHidden(quoteTarget)
                                ? kHiddenText
                                : '"${place.latestQuote}"',
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                              color: AppColors.quiet,
                            ),
                          ),
                        ),
                        if (widget.safety.isHidden(quoteTarget))
                          const SizedBox(width: 12, height: 40)
                        else
                          _SafetyMenu(
                            onSelected: (action) => _runSafety(action, quoteTarget),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // ---- 현장 상태 제보 (+500P) ----
                const _SectionLabel(text: '지금 현장 상태 제보하기', trailing: '+500P'),
                const SizedBox(height: 10),
                Row(
                  children: CrowdLevel.values.map((level) {
                    final isLast = level == CrowdLevel.values.last;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: isLast ? 0 : 6),
                        child: _LevelButton(
                          level: level,
                          selected: level == _selectedLevel,
                          onTap: () => setState(() => _selectedLevel = level),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _commentController,
                  maxLength: 80,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '한 줄 제보 (예: 대기 5팀, 15분 정도 걸려요)',
                    hintStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.faint,
                    ),
                    filled: true,
                    fillColor: AppColors.fill,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.ink, width: 1.4),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      foregroundColor: AppColors.yellow,
                      disabledBackgroundColor: const Color(0xFFB9BCC2),
                      disabledForegroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _submittingReport ? null : _submitReport,
                    child: Text(
                      _submittingReport ? '제보 중...' : '제보하고 +500P 받기',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),

                const SizedBox(height: 22),
                const Divider(height: 1, color: AppColors.line),
                const SizedBox(height: 18),

                // ---- 실시간 질문/답변 (-100P) ----
                const _SectionLabel(text: '궁금해요 · 실시간 질문/답변', trailing: '1회 -100P'),
                const SizedBox(height: 10),
                if (_points < AppApi.questionCost)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.redSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '질문에는 100P가 필요해요. 현장 제보로 +500P를 모아 보세요!',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.red,
                      ),
                    ),
                  ),
                if (_questionWarning != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _questionWarning!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.red,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _questionController,
                        maxLength: 200,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                        onSubmitted: (value) => _submitQuestion(),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '예: 지금 주차장 자리 있나요?',
                          hintStyle: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.faint,
                          ),
                          filled: true,
                          fillColor: AppColors.fill,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.blue, width: 1.4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.blue,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFB9BCC2),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _submittingQuestion ? null : _submitQuestion,
                        child: Text(
                          _submittingQuestion ? '...' : '질문 -100P',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_loadingQuestions)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.ink),
                      ),
                    ),
                  )
                else if (questions.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.fill,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      '아직 올라온 질문이 없어요. 첫 질문을 남겨 보세요!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.quiet,
                      ),
                    ),
                  )
                else
                  ...questions.map(
                    (q) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _QuestionTile(
                        question: q,
                        isMine: q.userId == widget.user.id,
                        answerHidden: widget.safety.isHidden(ContentTarget.ofAnswer(q)),
                        onAnswer: () => _promptAnswer(q),
                        onQuestionMenu: (action) =>
                            _runSafety(action, ContentTarget.ofQuestion(q)),
                        onAnswerMenu: (action) =>
                            _runSafety(action, ContentTarget.ofAnswer(q)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final tail = trailing;
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: AppColors.text,
            ),
          ),
        ),
        if (tail != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.yellow,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              tail,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
          ),
      ],
    );
  }
}

class _LevelButton extends StatelessWidget {
  const _LevelButton({required this.level, required this.selected, required this.onTap});

  final CrowdLevel level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? level.color : AppColors.fill,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            level.label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: selected ? Colors.white : AppColors.quiet,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionTile extends StatelessWidget {
  const _QuestionTile({
    required this.question,
    required this.isMine,
    required this.answerHidden,
    required this.onAnswer,
    required this.onQuestionMenu,
    required this.onAnswerMenu,
  });

  final Question question;
  final bool isMine;
  final bool answerHidden;
  final VoidCallback onAnswer;
  final ValueChanged<String> onQuestionMenu;
  final ValueChanged<String> onAnswerMenu;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.fill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.content,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                relativeTime(question.createdAt),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.faint,
                ),
              ),
              const Spacer(),
              if (!question.hasAnswer)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onAnswer,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Text(
                      '답변하기',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.blue,
                      ),
                    ),
                  ),
                ),
              if (!isMine) _SafetyMenu(onSelected: onQuestionMenu),
            ],
          ),
          if (question.hasAnswer) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 2, 0, 2),
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      answerHidden ? kHiddenText : '답변 · ${question.answer}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.green,
                        height: 1.4,
                      ),
                    ),
                  ),
                  if (answerHidden)
                    const SizedBox(width: 10, height: 40)
                  else
                    _SafetyMenu(onSelected: onAnswerMenu),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------------------
//  새 장소 등록 시트
// ----------------------------------------------------------------------------
class _AddPlaceSheet extends StatefulWidget {
  const _AddPlaceSheet({
    required this.api,
    required this.userId,
    required this.initialName,
    required this.initialCity,
    required this.initialDistrict,
  });

  final AppApi api;
  final String userId;
  final String initialName;
  final String initialCity;
  final String? initialDistrict;

  @override
  State<_AddPlaceSheet> createState() => _AddPlaceSheetState();
}

class _AddPlaceSheetState extends State<_AddPlaceSheet> {
  late final TextEditingController _nameController;
  late String _city;
  late String _district;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _city = kRegions.containsKey(widget.initialCity) ? widget.initialCity : '부산';
    final districts = kRegions[_city] ?? const <String>[];
    final wanted = widget.initialDistrict;
    if (wanted != null && districts.contains(wanted)) {
      _district = wanted;
    } else {
      _district = districts.isNotEmpty ? districts.first : '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickCity() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _OptionSheet(
        title: '시·도 선택',
        options: kRegions.keys.toList(),
        selected: _city,
      ),
    );
    if (picked == null || !mounted) return;
    final districts = kRegions[picked] ?? const <String>[];
    setState(() {
      _city = picked;
      _district = districts.isNotEmpty ? districts.first : '';
    });
  }

  Future<void> _pickDistrict() async {
    final districts = kRegions[_city] ?? const <String>[];
    if (districts.isEmpty) return;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _OptionSheet(
        title: '$_city 시·군·구 선택',
        options: districts,
        selected: _district,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _district = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showHint('장소 이름을 입력해 주세요.');
      return;
    }
    setState(() => _saving = true);
    try {
      final created = await widget.api.createPlace(
        userId: widget.userId,
        name: name,
        city: _city,
        district: _district,
      );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showHint(errorMessage(e));
    }
  }

  void _showHint(String message) {
    if (!mounted) return;
    showAppToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.line,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '새 장소 등록',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '닫기',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: AppColors.quiet),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  '시·도와 시·군·구를 고르고 장소 이름을 적어 주세요.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.quiet,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _PickerField(label: '시·도', value: _city, onTap: _pickCity),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PickerField(
                        label: '시·군·구',
                        value: _district.isEmpty ? '선택' : _district,
                        enabled: _district.isNotEmpty,
                        onTap: _pickDistrict,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  '장소 이름',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.quiet,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _nameController,
                  autofocus: widget.initialName.isEmpty,
                  maxLength: 60,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (value) => _save(),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '예: 명지 이마트 트레이더스',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.faint,
                    ),
                    filled: true,
                    fillColor: AppColors.fill,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.ink, width: 1.4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ink,
                      foregroundColor: AppColors.yellow,
                      disabledBackgroundColor: const Color(0xFFB9BCC2),
                      disabledForegroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _saving ? null : _save,
                    child: Text(
                      _saving ? '등록 중...' : '등록하기',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
