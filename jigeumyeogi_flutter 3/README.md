# 📱 지금여기 — 실시간 혼잡도 · 웨이팅 공유 앱

Flutter + Supabase로 만든 설치형 안드로이드 앱 소스코드와 데이터베이스(SQL)입니다.
회원가입 없이 기기 UUID로 바로 시작하고, **현장 제보 +500P / 질문 -100P** 포인트 규칙이 들어 있어요.

> 이 설명서는 개발을 처음 해 보는 분도 위에서부터 그대로 따라 하면 APK(폰에 설치하는 파일)까지 만들 수 있게 적었습니다.
> 순서: **① Supabase 데이터베이스 만들기 → ② URL·Key 넣기 → ③ APK 만들기 → ④ 폰에 설치**

---

## 📂 들어 있는 파일

| 파일 | 하는 일 |
|---|---|
| `supabase_schema.sql` | 데이터베이스(표 4개 + 포인트 함수 3개 + 샘플 장소 8곳 + 보안 규칙). Supabase SQL Editor에 붙여 넣고 실행 |
| `lib/main.dart` | 앱 화면과 기능 전체 코드. 맨 위 두 줄에 Supabase URL·Key를 넣어요 |
| `pubspec.yaml` | 앱에 필요한 부품(패키지) 목록 |
| `analysis_options.yaml` | 코드 검사 설정(건드리지 않아도 됨) |
| `test/widget_test.dart` | 기본 동작 확인용 테스트 (`flutter test` 로 실행, 지워도 빌드에는 영향 없음) |
| `README.md` | 지금 보고 있는 설명서 |

---

## 🧰 0. 준비물 (PC에 한 번만 설치)

1. **Flutter SDK (무료)**
   - https://flutter.dev/docs/get-started/install 접속 → Windows 또는 macOS 설치 안내를 따라 설치
   - 설치 후 명령 창(Windows는 `cmd`, Mac은 `터미널`)을 새로 열고 `flutter --version` 이 나오는지 확인
2. **Android Studio (무료, 안드로이드 SDK 포함)**
   - https://developer.android.com/studio 에서 내려받아 설치
   - 설치 마법사에서 Android SDK를 함께 설치해 주세요
   - Android Studio 실행 → 오른쪽 위 **More Actions(⋮)** → **SDK Manager** → **SDK Tools** 탭 →
     `Android SDK Command-line Tools (latest)` 체크 → **Apply**
3. **설치 확인**
   - 명령 창에서 `flutter doctor` 실행
   - `Android toolchain` 옆에 ✓가 보이면 준비 완료
   - 빨간 ✗가 보이면 `flutter doctor --android-licenses` 실행 후 `y`를 계속 눌러 동의
4. 코드를 고칠 때는 **VS Code(무료)** 를 추천해요. 메모장으로도 됩니다.

---

## 1️⃣ Supabase 데이터베이스 만들기 (약 10분)

1. https://supabase.com 접속 → **Start your project** → GitHub 또는 이메일로 무료 가입
2. **New project** 클릭
   - **Project name**: `jigeumyeogi`
   - **Database Password**: 아무 비밀번호나 정하고 따로 메모 (앱에는 쓰지 않아요)
   - **Region**: `Northeast Asia (Tokyo)` 또는 `Seoul` 중 가까운 곳
   - **Create new project** → 1~2분 기다리면 완성
3. 왼쪽 메뉴 **SQL Editor** → **New query** 클릭
4. 이 폴더의 `supabase_schema.sql` 파일을 열어 **전체 선택(Ctrl+A) → 복사(Ctrl+C)** → SQL Editor에 붙여 넣기
5. 오른쪽 아래 **Run** 버튼(또는 Ctrl+Enter) 클릭
6. `Success. No rows returned` 가 나오면 성공!
7. 확인: 왼쪽 **Table Editor** → `places` 표를 열어 **샘플 장소 8곳**이 보이면 정상
   - 스타필드시티 명지 / 김해공항 국내선 출발장 / 명지 국제신도시 내과·소아과 / 하단 아트몰링 식당가 / 서면 롯데백화점·전포 카페거리 / 광안리 해변 오션뷰 카페거리 / 성수동 연무장길 팝업스토어 / 창원 상남동 분수광장 식당가
   - 표 목록에 `users_anon`, `places`, `reports`, `questions` 4개가 있어야 해요

### 이 SQL이 만들어 주는 것
- **표 4개**: `users_anon`(익명 사용자·포인트), `places`(장소), `reports`(현장 제보), `questions`(질문·답변)
- **포인트 함수 3개** (앱이 직접 호출)
  - `submit_report` : 제보 저장 + 장소 최근 상태 갱신 + **+500P 적립**
  - `submit_question` : 100P 이상일 때만 **-100P 차감** 후 질문 저장 (100P 미만이면 거절)
  - `submit_answer` : 질문에 답변 등록 (포인트 변동 없음)
- **보안 규칙(RLS)**: 익명 앱 프로토타입용. 읽기는 모두 열고, 포인트가 걸린 제보·질문 쓰기는 함수로만 가능하게 해 두었어요
- **샘플 데이터**: 부산 명지·하단·김해공항 등 8곳, 제보 8개, 질문 2개
- **실시간 구독**: 다른 사람이 제보·질문하면 앱 화면이 자동으로 새로고침돼요

---

## 2️⃣ URL · Anon Key 복사해서 `lib/main.dart`에 넣기 (약 3분)

1. Supabase 왼쪽 맨 아래 **⚙ Project Settings** → **API** (또는 **API Keys**) 메뉴 클릭
2. 두 가지 값을 복사해 둡니다
   - **Project URL** : `https://abcdefgh.supabase.co` 처럼 생긴 주소
   - **anon / public key** : `eyJhbGciOi...` 로 시작하는 아주 긴 문자열
     (화면에 `Publishable key` 로 보이면 그 값을 써도 됩니다)
3. `lib/main.dart` 파일을 열면 맨 위쯤에 이 두 줄이 있어요

```dart
const String SUPABASE_URL = 'https://YOUR-PROJECT-REF.supabase.co';
const String SUPABASE_ANON_KEY = 'YOUR-SUPABASE-ANON-KEY';
```

4. `YOUR-...` 부분을 지우고 복사한 값으로 바꿔 저장합니다. **따옴표(`'`)는 지우면 안 돼요!**

```dart
const String SUPABASE_URL = 'https://abcdefgh.supabase.co';
const String SUPABASE_ANON_KEY = 'eyJhbGciOi...여기에-복사한-긴-키...';
```

5. ⚠️ **꼭 지켜 주세요**
   - `anon` / `publishable` 키만 넣으세요. **`service_role` / `secret` 키는 절대 넣으면 안 됩니다.**
   - `anon` 키는 원래 앱 안에 들어가도록 만든 공개용 키이고, 포인트 규칙은 데이터베이스 함수가 지켜 줘서 괜찮아요.
   - 두 줄을 잘못 넣으면 앱을 켰을 때 “⚙ Supabase 설정이 필요해요” 화면이 대신 나옵니다.

---

## 3️⃣ APK 설치파일 만들기 (약 10~20분)

### 3-1. 압축을 풀고 폴더로 이동
압축을 풀어 `jigeumyeogi_flutter` 폴더를 원하는 위치(예: 다운로드 폴더)에 둡니다.
명령 창을 열고 그 폴더로 이동합니다.

- **Windows** (`cmd`): `cd %USERPROFILE%\Downloads\jigeumyeogi_flutter`
- **Mac** (터미널): `cd ~/Downloads/jigeumyeogi_flutter`

### 3-2. 안드로이드 빌드 뼈대 만들기 (처음 한 번만)

```
flutter create . --org kr.jigeumyeogi --project-name jigeumyeogi --platforms android
```

- 이 명령은 `android` 폴더 등 빌드에 필요한 파일만 채워 넣고, 이미 있는 `lib/main.dart`와 `pubspec.yaml`은 그대로 둡니다.
- 혹시 `lib/main.dart` 내용이 바뀌었다면 압축파일 안의 원본 파일을 다시 복사해 덮어 주세요.

### 3-3. (중요!) 릴리즈 APK에 인터넷 권한 한 줄 넣기

`android/app/src/main/AndroidManifest.xml` 파일을 열어서 `<manifest ...>` 줄 **바로 아래**에 이 한 줄을 추가하고 저장하세요.

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

예시:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <application
        android:label="jigeumyeogi"
        ...>
```

> 이 한 줄이 없으면 미리보기(디버그)에서는 되는데 **릴리즈 APK에서만** "Supabase에서 정보를 불러오지 못했어요" 오류가 납니다.

### 3-4. 패키지 내려받고 APK 만들기

```
flutter pub get
flutter build apk --release
```

- 처음 빌드는 5~15분 걸려요. `Built build\app\outputs\flutter-apk\app-release.apk` 가 나오면 성공!
- 완성된 설치파일 위치: **`build/app/outputs/flutter-apk/app-release.apk`**

### 3-5. 폰에 설치

1. `app-release.apk` 파일을 폰으로 옮깁니다 (카카오톡 ‘나에게 보내기’, USB 케이블, 구글 드라이브 등 아무 방법이나)
2. 폰에서 받은 파일을 눌러 설치 → “출처를 알 수 없는 앱 설치”가 나오면 **허용**
3. 홈 화면에 생긴 **지금여기** 앱을 열면 끝!

---

## 4️⃣ 앱 사용법

- **첫 실행**: 회원가입 없이 기기 고유 UUID가 만들어지고 `용감한 지도핀` 같은 자동 닉네임과 **0P**로 시작해요.
- **상단 노란 배너(#FEE500)**: 왼쪽 검은 사각 라운드 `?` 마크 · 내 보유 포인트 배지(`P 0`) · **새 장소 등록** 버튼
- **궁금한 곳 찾기**: 입력하는 동안 지역 필터와 상관없이 **전국 검색**. 결과가 없으면 “검색어 그대로 새 장소로 등록하고 물어보기” 버튼이 나와요.
- **지역별 보기**: 대한민국 **17개 시·도**(전국 포함) → **전체 시·군·구** 2단계 선택 + 빠른 선택 칩
- **장소 카드**: 혼잡도 4단계 배지(여유·보통·혼잡·웨이팅) + **4칸 신호등 게이지** + 최근 현장 한 줄 + 질문 수
- **장소를 누르면(상세 시트)**
  - 4단계 중 하나를 고르고 한 줄 제보 → **+500P 적립**
  - 실시간 질문 작성 → **-100P 차감** (보유 포인트가 100P 미만이면 안내가 뜨고 질문할 수 없어요)
  - 다른 사람 질문의 **답변하기** → 답변 등록 (포인트 변동 없음)
- **아래로 당기기**: 새로고침. 다른 사람의 제보·질문은 실시간으로도 자동 반영돼요.

### 포인트 예시
`0P 시작 → 제보 1번(+500P) → 질문 5번(각 -100P) 가능 → 0P가 되면 다시 제보해야 질문 가능`

---

## 🛠 잘 안 될 때 (FAQ)

**1) 앱에 “Supabase에서 정보를 불러오지 못했어요”가 나와요**
- 1단계에서 `supabase_schema.sql`을 SQL Editor에서 끝까지 실행했는지 확인
- `lib/main.dart`의 `SUPABASE_URL`, `SUPABASE_ANON_KEY`가 따옴표 안에 정확히 들어갔는지 확인
- Supabase 대시보드에 프로젝트가 **Paused**로 되어 있으면 [Restore project] 클릭
- 고친 뒤에는 `flutter build apk --release`를 다시 실행해야 APK에 반영됩니다

**2) `flutter` 명령을 찾을 수 없다고 나와요**
- Flutter를 설치할 때 나온 `flutter\bin` 폴더를 Windows 환경 변수 PATH에 추가하고, 명령 창을 새로 여세요 (Mac은 `~/.zshrc`에 PATH 추가)

**3) `flutter doctor`에서 Android toolchain 오류가 나와요**
- Android Studio → SDK Manager → SDK Tools에서 `Android SDK Command-line Tools (latest)` 설치
- `flutter doctor --android-licenses` 실행 후 `y` 계속 입력

**4) 빌드는 됐는데 릴리즈 APK에서만 인터넷이 안 돼요**
- 3-3의 `INTERNET` 권한 한 줄을 `android/app/src/main/AndroidManifest.xml`에 넣었는지 확인

**5) 포인트가 안 올라가요 / 함수를 찾을 수 없다고 나와요**
- SQL Editor에서 아래를 실행해서 함수 3개가 나오면 정상입니다
  ```sql
  select proname from pg_proc
  where proname in ('submit_report', 'submit_question', 'submit_answer');
  ```
- 함수가 없다면 `supabase_schema.sql`을 다시 실행해 주세요 (여러 번 실행해도 안전해요)

**6) 앱을 지우면 포인트가 사라져요**
- 익명 세션이라 기기 UUID·닉네임을 폰에만 저장해요(`shared_preferences`). 앱을 지우면 새 UUID·0P로 다시 시작합니다.

**7) 여러 사람이 실제로 쓰게 하려면**
- 지금 SQL은 **익명 앱 프로토타입용**이라, 읽기와 새 장소 등록이 모든 사용자에게 열려 있어요.
- 정식 출시 전에는 Supabase Auth(익명/소셜 로그인), 작성자만 수정 가능하도록 RLS 강화, 신고·차단, 도배 방지(제보 쿨타임) 등을 추가하는 걸 권해요.

---

## 🗄 (참고) 데이터베이스 구조

| 표 | 주요 컬럼 | 설명 |
|---|---|---|
| `users_anon` | `id`(기기 UUID, PK), `nickname`, `points`(기본 0), `created_at`, `last_seen_at` | 익명 사용자 |
| `places` | `id`, `name`, `city`(시·도), `district`(시·군·구), `area_label`, `category`, `current_level`(1~4), `latest_quote`, `latest_report_at`, `created_by` | 장소와 최근 상태 |
| `reports` | `id`, `place_id`, `user_id`, `level`(1~4), `comment`, `created_at` | 현장 상태 제보 이력 (+500P) |
| `questions` | `id`, `place_id`, `user_id`, `content`, `answer`, `answered_by`, `answered_at`, `created_at` | 실시간 질문·답변 (-100P) |

- 혼잡도 숫자: `1` 여유 / `2` 보통 / `3` 혼잡 / `4` 웨이팅
- 앱이 부르는 함수: `submit_report(user, place, level, comment)` / `submit_question(user, place, content)` / `submit_answer(question, user, answer)`
  - 모두 함수를 호출한 결과로 `points`(바뀐 보유 포인트)를 돌려줘요

## 📝 (참고) `lib/main.dart` 구조

| 부분 | 내용 |
|---|---|
| 맨 위 상수 | `SUPABASE_URL`, `SUPABASE_ANON_KEY` — 여기만 바꾸면 됩니다 |
| `AppColors` | 배너 노란색 `#FEE500`, 진한 검정 `#191919` 등 색상 |
| `CrowdLevel` | 혼잡도 4단계(여유·보통·혼잡·웨이팅) |
| `kRegions` | 전국 17개 시·도 + 전체 시·군·구 목록 |
| `AppApi` | Supabase 조회·등록·RPC 호출 |
| `HomePage` | 상단 배너 · 궁금한 곳 찾기 · 지역별 보기 · 장소 카드 목록 |
| `_PlaceDetailSheet` | 상세 시트: 4단계 제보(+500P), 질문/답변(-100P) |
| `_AddPlaceSheet` | 새 장소 등록 시트 |

## 🔁 나중에 코드를 고쳤을 때

```
flutter pub get
flutter build apk --release
```

다시 빌드해서 나온 `build/app/outputs/flutter-apk/app-release.apk`를 폰에 설치하면 됩니다.
