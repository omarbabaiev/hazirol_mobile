# Hazır Ol · İzi — Tam Backend Texniki Spesifikasiyası

**Versiya:** 1.0 (İzi v2 MVP + Buraxılış)  
**Tarix:** 2026-12-24  
**Auditoriya:** Backend komandası (Java/Spring/Keycloak, DB, DevOps, QA)  
**İstinad sənədləri:** `MOBILE_API.md`, `api-docs.json` (mövcud 152 Swagger path), `docs/backend-api-gaps.md`, `docs/magistratura-almaz-modeli.md`, `docs/magistratura-sinaq-planlari.md`  
**Mobil tətbiq versiyası:** `0.6.0+22` (`api.hazirol.az`, `/api/v1`)

---

## 0. Bu sənədin məqsədi

Bu sənəd **Hazır Ol · İzi** mobil tətbiqinin bütün ekranlarını və oyunlaşdırma/imtahan/ödəniş/sosial axınlarını tam olaraq real serverə köçürmək üçün **tək, əksiksiz backend kontraktıdır**.

Mövcud `api-docs.json`-da **152 endpoint** artıq var (auth, katalog, exam attempts, progress, gamification check-in/leaderboard, billing/coins, notifications, file-storage, support, admin). Lakin İzi v2 dizaynı ilə əlavə olunan bir sıra kritik modullar (**enerji, almaz cüzdanı, mağaza/gücləndiricilər/sandıqlar, 30×3 nailiyyət, 12 medal, 17 şəxsi rekord, 10 liqa, seriya freeze/repair, hibrid avatar JSON, DİM mövzu və ümumi sınaq/açıq cavab/dinləmə/esse, sosial lent/izləmə, Apple Sign-In, istifadəçinin öz hesabını silməsi, sual bildirimi, home widget snapshot**) hələ backend-də yoxdur və ya köhnə kontraktla (`coins` 12/30 vs yeni `diamonds` 50/60/70/170/350) ziddiyyətlidir.

Status etiketləri:
- **✅ MÖVCUD:** `api-docs.json`-da var, olduğu kimi istifadə edilir.
- **🔧 GENİŞLƏNDİR:** Mövcud endpoint/schema-ya yeni sahə və ya davranış əlavə edilməlidir.
- **🆕 YENİ:** Yeni endpoint / modul qurulmalıdır.

---

## 1. Ümumi Konvensiyalar və İnfrastruktur

### 1.1 Base URL və vaxt/timeout
- Production Base URL: `https://api.hazirol.az` (prefix: `/api/v1`)
- Client timeout: connect `20s`, receive `20s`, multipart upload `60s`
- Bütün JSON cavablarında `Date` HTTP başlığı düzgün UTC vaxtla qayıtmalıdır (mobil `ApiClient` `clockSkew = deviceNow - serverNow` hesablayır).

### 1.2 Standart HTTP Headers
| Header | Məcburiyyət | Təsvir |
|---|---|---|
| `Authorization: Bearer <accessToken>` | Qorunan endpointlərdə | Keycloak / JWT access token |
| `X-Track-Id: <uuid>` | Track-scoped bütün sorğularda | Aktiv istiqamət (məs., Magistratura) |
| `X-Device-Id: <string>` | Auth & sessiya sorğularında | Tək cihaz / sessiya nəzarəti |
| `Idempotency-Key: <uuid>` | Alış, xərcləmə, sandıq açma, sınaq başlatma, reklam SSV | Eyni sorğunun təkrar göndərilməsində ikinci əməliyyat yaradılmamalıdır |
| `Accept-Language: az` | Opsional | Xəta mesajları Azərbaycan dilində |

### 1.3 Vaxt zonası və təqvim qaydaları (`Asia/Baku` — **KRİTİK**)
- Bütün gündəlik və həftəlik hesablamalar **`Asia/Baku` (UTC+4, DST yoxdur)** saat qurşağı ilə aparılmalıdır.
- **Gün ordinalı (`dayOrdinal`):** Bakı təqvim tarixinin UTC gecə yarısı epoch gün sayı:
  ```
  floor(epoch_ms(YYYY-MM-DD 00:00:00 UTC) / 86_400_000)
  ```
  (Məs., `1970-01-01` = `0`, cümə axşamı.)
- **Həftə başlanğıcı:** Bazar ertəsi `00:00:00 Asia/Baku`:
  ```
  mondayOrdinal = dayOrdinal - ((dayOrdinal + 3) % 7)
  ```
- Timestamp-lər ISO-8601 UTC (`2026-12-24T06:00:00Z`) formatında saxlanmalı və qaytarılmalıdır.

### 1.4 Standart xəta formatı (`ApiError`)
```json
{
  "code": "INSUFFICIENT_DIAMONDS",
  "message": "Bu əməliyyat üçün kifayət qədər almaz yoxdur.",
  "status": 409,
  "timestamp": "2026-12-24T06:00:00Z",
  "details": {
    "required": 70,
    "balance": 45,
    "missing": 25
  }
}
```
Kritik xəta kodları:
- `401 UNAUTHORIZED` / `TOKEN_EXPIRED`
- `401 SESSION_REPLACED` (başqa cihazda giriş ediləndə; mobil xüsusi bildiriş göstərir)
- `403 ACCOUNT_INACTIVE` / `ACCOUNT_BLOCKED`
- `403 AVATAR_OUTFIT_LOCKED`
- `403 PAYWALL_REQUIRED` (`paywall` obyekti ilə)
- `404 NOT_FOUND`
- `409 ATTEMPT_ALREADY_IN_PROGRESS`
- `409 NO_ELIGIBLE_MISTAKES`
- `409 INSUFFICIENT_DIAMONDS`
- `409 INSUFFICIENT_ENERGY`
- `409 ALREADY_CLAIMED`
- `409 EXAM_TOPIC_LOCKED` / `EXAM_NO_NEW_QUESTIONS`
- `409 USERNAME_TAKEN`
- `429 RATE_LIMITED` / `AD_DAILY_LIMIT_REACHED`

---

## 2. Modul 1 — Auth, Hesab, Onboarding, Ayarlar və Hesab Silinməsi

### 2.1 Mövcud endpointlər (✅)
- `POST /api/v1/public/users/register`
- `POST /api/v1/public/users/verify-otp`
- `POST /api/v1/public/users/check-otp`
- `POST /api/v1/public/users/resend-otp`
- `POST /api/v1/auth/login`
- `POST /api/v1/auth/refresh`
- `POST /api/v1/auth/logout`
- `POST /api/v1/auth/forgot-password`
- `POST /api/v1/auth/change-password`
- `POST /api/v1/auth/set-password`
- `POST /api/v1/auth/google/mobile` (OAuth audience: Web `928093175391-i6tej1nmp7u3p3qk6mvkngj7dfvgeb2g.apps.googleusercontent.com`, iOS `928093175391-b3j7ikip3gshv00vcka1p6und438kvqi.apps.googleusercontent.com`)
- `GET/POST /api/v1/users/devices`, `DELETE /api/v1/users/devices/{id}`
- `GET /api/v1/users/me/tracks`, `POST/DELETE /api/v1/users/me/tracks/{trackId}`, `PUT /api/v1/users/me/tracks/{trackId}/active`

### 2.2 🆕 Apple Sign-In — **P0 (App Store tələbi)**
iOS-da Google girişi olduğu üçün App Store Review qaydalarına görə Apple Sign-In məcburidir.

```http
POST /api/v1/auth/apple/mobile
Content-Type: application/json
```
```json
{
  "identityToken": "eyJ...",
  "authorizationCode": "c123...",
  "fullName": { "givenName": "Omar", "familyName": "Babayev" },
  "deviceId": "..."
}
```
- Cavab: `AuthenticationResponse` (`google/mobile` ilə eyni format).
- Apple-ın private relay e-poçtu (`@privaterelay.appleid.com`) düzgün emal edilməlidir; `fullName` yalnız **ilk girişdə** gəlir — server ilk dəfə yadda saxlamalı, sonrakı girişlərdə boş gəlsə mövcud adı silməməlidir.
- Keycloak / IdP-də Apple provider konfiqurasiya edilməlidir.

### 2.3 🆕 İstifadəçinin öz hesabını silməsi — **P0 (App Store & Google Play məcburidir)**
Hazırda yalnız `admin/users/{userId}` DELETE var və mobildə yalnız lokal demo hesabı silinir. Real API hesabı üçün self-deletion lazımdır.

```http
DELETE /api/v1/users/me
Authorization: Bearer <accessToken>
Content-Type: application/json
```
```json
{
  "reason": "OPTIONAL_USER_REASON",
  "confirm": true
}
```
Davranış:
1. Bütün sessiya/refresh tokenlər və push tokenlər ləğv edilir.
2. Keycloak hesabı silinir (və ya GDPR/KVKK uyğun dərhal anonimləşdirilib 30 günlük purge növbəsinə salınır).
3. Profil şəkli (`profile_photo_file_id`) MinIO-dan silinir.
4. İstifadəçinin proqres, enerji, almaz, izləmə, lent, bildiriş, cihaz və onboarding məlumatları təmizlənir/anonimləşdirilir.
5. Ödəniş qəbzləri/maliyyə jurnalları qanuni audit tələbinə görə istifadəçi PII-si çıxarılmaqla saxlanır; aktiv mağaza abunəliyi varsa cavabda `hasActiveSubscription: true` + ləğv linki/xəbərdarlığı qaytarıla bilər.
6. Cavab: `200 OK` `{ "deleted": true, "deletedAt": "..." }` (və ya `204 No Content`).

### 2.4 🆕 Onboarding və ilkin diaqnostika məlumatlarının saxlanması — **P1**
Qeydiyyat/ilk giriş zamanı mobil tətbiq aşağıdakı seçimləri göndərir (`UserProfile` modeli):
- `activeTrackId` (`uuid`)
- `dailyGoalQuestions`: `10 | 20 | 30` (ümumi valid aralıq `1..200`, default `10`)
- `experienceLevel`: `BEGINNER | INTERMEDIATE | ADVANCED`
- `diagnosticScorePercent`: `0..100` (optional)
- `initialXp`: `int` (optional — **təhlükəsizlik:** server klientin göndərdiyi arbitrar XP-ni kor-koranə qəbul etməməli; maksimum cap və ya diaqnostika cavablarından server-side hesablama tətbiq etməlidir, məs. max `50 XP`)
- `recommendedTopicId` / `recommendedSubjectId` (optional — diaqnostikada ilk səhv edilən sualın mövzusu; xəritənin ilk `BAŞLA` düyməsini ora yönəltmək üçün!)
- `remindersEnabled`: `bool`
- `reminderTime`: `"HH:mm"` (məs. `"20:00"`, `Asia/Baku`)

```http
PUT /api/v1/users/me/onboarding
POST /api/v1/users/me/onboarding/diagnostic
```
Request (diaqnostika cavabları):
```json
{
  "trackId": "uuid",
  "dailyGoalQuestions": 20,
  "experienceLevel": "BEGINNER",
  "remindersEnabled": true,
  "reminderTime": "20:00",
  "answers": [
    { "questionId": "uuid-1", "selectedLabel": "A" },
    { "questionId": "uuid-2", "selectedLabel": "B" },
    { "questionId": "uuid-3", "selectedLabel": "E" }
  ]
}
```
Cavab:
```json
{
  "diagnosticScorePercent": 67,
  "awardedXp": 50,
  "recommendedSubjectId": "uuid-logic",
  "recommendedTopicId": "uuid-sequences",
  "dailyGoalQuestions": 20
}
```
- **Qəbul meyarı:** Eyni hesab çıxıb yenidən Google/Apple/email ilə girdikdə `dailyGoalQuestions`, `experienceLevel`, `remindersEnabled`, `reminderTime`, `recommendedTopicId` bərpa olunmalıdır.

### 2.5 🆕 Tədris və görünüş ayarları (`StudyPreferences`) — **P2**
`lib/data/models/study_preferences.dart`-ə əsasən:
```http
GET /api/v1/users/me/preferences
PUT /api/v1/users/me/preferences
```
```json
{
  "dailyGoalQuestions": 20,
  "remindersEnabled": true,
  "reminderTime": "20:00",
  "timezone": "Asia/Baku",
  "checkpoints": true,
  "combos": true,
  "results": true,
  "rankings": true,
  "courseProgress": true,
  "streak": true,
  "hiddenSubjectIdsByTrack": {
    "track-mag-uuid": ["sub-inf-uuid"]
  }
}
```
- **Qayda:** `hiddenSubjectIdsByTrack` yalnız xəritə/gündəlik məşq görünüşünə təsir edir; ümumi sınaq balına, almaza, nailiyyətlərə və ümumi statistikaya **təsir etmir**.

### 2.6 🔧 Profil yeniləmə (`PUT /api/v1/users/update`)
Mövcud `UpdateUserRequest`-ə əlavə:
- `name` (required, 1..60 simvol)
- `surname` (optional, 0..60 simvol)
- `username` (optional, unique, case-insensitive, `[a-z0-9_.]{3,30}`; tutulubsa `409 USERNAME_TAKEN`)
- `profilePhotoFileId` (`UUID | null`)
- `avatar` (`AvatarConfigDto | null`, bax Modul 2)
- Cavab `200 OK`: yenilənmiş tam profil obyekti (`id`, `name`, `surname`, `username`, `displayName`, `profilePhotoFileId`, `avatar`, `registeredAt`, `followerCount`, `followingCount`).

---

## 3. Modul 2 — Hibrid Avatar & Public Profil

### 3.1 DB sxemi (`users` cədvəli)
- `profile_photo_file_id UUID NULL` (mövcud — MinIO-da `512×512` PNG)
- `avatar_config JSONB NULL` (**yeni** — `AvatarConfigDto`)

### 3.2 `AvatarConfigDto` və dəqiq validasiya limitləri
```json
{
  "version": 1,
  "look": 0,
  "fabric": 0,
  "skin": 11,
  "shirt": 0,
  "top": 0,
  "eyes": 0,
  "mouth": 0,
  "hairColor": 0,
  "hair": 1,
  "glasses": 0,
  "accessory": 0,
  "detail": 0,
  "beard": 0,
  "mustache": 0,
  "backdrop": 0,
  "outfit": 0
}
```
| Sahə | Min..Max | Default | Qeyd |
|---|---:|---:|---|
| `version` | `>= 1` | `1` | Sxem versiyası |
| `look` | `0..1` | `0` | `0 = Oğlan`, `1 = Qız` |
| `fabric` | `0..4` | `0` | Milli parça rəngi |
| `skin` | `0..14` | `11` | Dəri tonu |
| `shirt` | `0..9` | `0` | Üst geyim rəngi |
| `top` | `0..23` | `0` | Üst geyim növü |
| `eyes` | `0..17` | `0` | Baxış |
| `mouth` | `0..17` | `0` | Ağız |
| `hairColor` | `0..9` | `0` | Saç rəngi |
| `hair` | `0..27` | `1` | Saç düzümü |
| `glasses` | `0..19` | `0` | Eynək |
| `accessory` | `0..18` | `0` | İstəyə bağlıdır. 0 aksesuarsız, 1–12 baş aksesuarı, 13–18 sırğa. Köhnə avatarlarda sahə yoxdursa 0 qəbul edilir. |
| `detail` | `0..5` | `0` | Üz detalı. Köhnə 3 və 4 dəyərləri mobil tətbiqdə müvafiq olaraq `mustache=1` və `beard=1` kimi oxunur və `detail=0` olur. |
| `beard` | `0..13` | `0` | Saqqal. 0 saqqalsız, 1 klassik, 2–13 yeni modellər. |
| `mustache` | `0..13` | `0` | Bığ. 0 bığsız, 1 klassik, 2–13 yeni modellər. Hər iki sahə istəyə bağlıdır və eyni anda seçilə bilər. |
| `backdrop` | `0..9` | `0` | Fon rəngi |
| `outfit` | `0..39` | `0` | `0..5` əsas/xüsusi, `6..19` milli və tematik kostyumlar, `20..25` peşələr, `26..31` macəra, `32..39` təbiət |

**Server-side XP kilidi:**
- `outfit == 4` (Kosmonavt) → minimum **`250 XP`** tələb edir (Gümüş liqa).
- `outfit == 5` (Çempion) → minimum **`1000 XP`** tələb edir (Almaz liqa).
- Yetərsizsə: `403` + `code: "AVATAR_OUTFIT_LOCKED"`.
- (İstifadəçinin cari `X-Track-Id` və ya bütün istiqamətlərdəki maksimal XP-si yoxlanılır.)

**Fayl icazəsi və təmizləmə:**
- `POST /api/v1/file-storage/image/upload` (`multipart/form-data`, `image/png`) yalnız şəkli yükləyən istifadəçiyə məxsus olmalıdır.
- `PUT /api/v1/users/update` commit olduqdan sonra köhnə `profile_photo_file_id` MinIO-dan silinməlidir.
- `GET /api/v1/file-storage/{fileId}/download` və `/{fileId}/url` bütün autentifikasiya olunmuş istifadəçilərə aktiv `profile_photo_file_id`-ləri oxumağa icazə verməlidir.
- Aşağıdakı cavabların hamısında `avatar: AvatarConfigDto | null` və `photoFileId: UUID | null` qayıtmalıdır:
  - `GET /api/v1/gamification/profile`
  - `GET /api/v1/gamification/leaderboard/{period}` (`Entry` və `Me`)
  - `GET /api/v1/gamification/users/{userId}/public`
  - Sosial lent / dost axtarışı cavabları.

### 3.3 🆕 Public istifadəçi profili — **P0**
```http
GET /api/v1/gamification/users/{userId}/public
Authorization: Bearer <accessToken>
X-Track-Id: <trackId>
```
```json
{
  "userId": "uuid",
  "username": "aynur_m",
  "name": "Aynur",
  "surname": "Məmmədova",
  "displayName": "Aynur Məmmədova",
  "photoFileId": "uuid-or-null",
  "avatar": { "version": 1, "look": 1, "fabric": 0, "skin": 11, "shirt": 0, "top": 0, "eyes": 0, "mouth": 0, "hairColor": 0, "hair": 9, "glasses": 0, "accessory": 0, "detail": 2, "beard": 0, "mustache": 0, "backdrop": 0, "outfit": 0 },
  "registeredAt": "2026-10-01T00:00:00Z",
  "totalXp": 1280,
  "rankTier": "RUBY",
  "rankDivision": 0,
  "rankLabel": "Yaqut",
  "nextThreshold": 1500,
  "currentStreak": 5,
  "longestStreak": 12,
  "followerCount": 14,
  "followingCount": 8,
  "isFollowing": true,
  "places": [
    { "period": "WEEKLY", "position": 4, "xp": 210 },
    { "period": "MONTHLY", "position": 12, "xp": 900 },
    { "period": "ALL_TIME", "position": 28, "xp": 1280 }
  ],
  "stats": {
    "testsCompleted": 12,
    "averageScore": 78,
    "completedTopics": 4,
    "questionsThisWeek": 40
  },
  "achievements": {
    "unlocked": 6,
    "total": 30,
    "unlockedTiers": 12,
    "totalTiers": 90,
    "items": []
  },
  "medals": ["start", "aim", "orbit"]
}
```
- **Təhlükəsizlik:** `email`, `phone`, private settings, cihaz siyahısı, ödəniş məlumatı **heç vaxt** qayıtmamalıdır. Guest çağırmasın (`401`).

---

## 4. Modul 3 — Kataloq, Mövzu Xəritəsi, Progress, Səhvlər və Sual Bankı

### 4.1 Mövcud endpointlər (✅)
- `GET /api/v1/catalog/tracks`
- `GET /api/v1/catalog/subjects`
- `GET /api/v1/catalog/subjects/{subjectId}/topics`
- `GET /api/v1/catalog/subjects/{subjectId}/mocks`
- `GET /api/v1/catalog/topics/{topicId}/quizzes`
- `GET /api/v1/catalog/general-mocks`
- `GET /api/v1/progress/overview`, `/statistics`, `/analytics`, `/daily-plan`, `/exam-prep`, `/prediction`, `GET/PUT /progress/goal`, `GET /progress/subjects/{subjectId}/topics`
- `GET /api/v1/mobile/home`, `GET /api/v1/mobile/banners`
- `GET/POST /api/v1/content/saved`, `GET /content/saved/ids`, `DELETE /content/saved/{type}/{targetId}`, `GET/PUT /content/topics/{topicId}/note`

### 4.2 Ulduz, keçid və mövzu tamamlanma qaydaları (**Single Source of Truth**)
Mobildə (`lib/data/models/quiz_result.dart`, `lib/data/models/topic.dart`) tətbiq olunan dəqiq qaydalar:
- **Ulduz hesablanması (`starsForScore`):**
  - `scorePercent >= 90` → `3` ulduz
  - `scorePercent >= 70` → `2` ulduz
  - `scorePercent >= 50` → `1` ulduz (keçdi!)
  - `scorePercent < 50` → `0` ulduz (keçmədi)
- **Mövzunun tamamlanması (`isCompleted`):**
  - Mövzudakı **bütün** adi dərslər (`topic.quizzes`) ən azı **1 ulduz (`>= 50%`)** almalıdır.
  - **Ödənişli sınaq variantları `topic.quizzes` siyahısına DAXİL EDİLMƏMƏLİDİR** — ödəniş heç vaxt əsas öyrənmə xəritəsini bağlamamalıdır.
- **Mövzu sandığı (`topicChest`):**
  - Yalnız tək indeksli (`1, 3, 5, ...` — 0-based) və özündən sonra daha bir mövzu olan (`index + 1 < topics.length`) mövzular tamamlandıqda açılır.
- **Səhvlərin pulsuz təkrar növbəsi (adi dərslərdə):**
  - İlk cəhddə səhv/boş edilən sual dərsin sonunda pulsuz təkrarlanır, lakin **ilk cəhdin balı, ulduzu və enerji sərfi qorunur** (təkrar ilk balı süni yüksəltmir).
  - Aralıqlı təkrar (`spaced repetition`) intervalları: **`[1, 2, 4, 7, 14]` gün**.

### 4.3 🔧 `GET /api/v1/progress/overview` və `GET /api/v1/mobile/home` — **P0/P1**
- `subjects[]` (`SubjectProgressView`) obyektinə **`progressPct: int (0..100)`** və optional **`completed: bool`** əlavə edilməlidir.
- `mobile/home` → `progress` obyektinə **`overallPreparationPercent: int (0..100)`** əlavə edilməlidir.
- **Uyğunluq qaydası (3.L):**
  - `continueCard` yalnız tamamlanmamış və həqiqətən davam edilə bilən dərsləri qaytarmalıdır (50/50 bitmiş fənni "davam et" kimi qaytarmasın).
  - `entitlements/access`, `topics`, `overview`, `daily-plan`, `exam-prep`, `prediction` eyni `X-Track-Id` və eyni progress snapshot-dan hesablanmalıdır.
  - `prediction` məlumat azdırsa saxta `0%` yox, `confidence: "INSUFFICIENT_DATA"` qaytarmalıdır.
- **CMS validasiyası (3.K):** Test/draft başlıqları (`xzzxz`, `lklklk` və s.) production-da publish oluna bilməməlidir; `title` və `body` məcburidir.

### 4.4 🔧 Səhv sualın detalı və məqsədli replay (3.M) — **P0**
```http
GET /api/v1/exam/mistakes/{questionId}
Authorization: Bearer <accessToken>
X-Track-Id: <trackId>
```
```json
{
  "questionId": "uuid",
  "subjectId": "uuid",
  "topicId": "uuid",
  "text": "Sualın mətni",
  "imageUrl": null,
  "audioUrl": null,
  "options": [{ "label": "A", "text": "..." }],
  "selectedLabel": "B",
  "correctLabel": "C",
  "outcome": "WRONG",
  "explanation": "İzah mətni",
  "explanationVisible": true,
  "paywall": null,
  "sourceAttemptId": "uuid",
  "sourcePosition": 17,
  "mistakeCount": 2,
  "status": "NOT_FIXED",
  "lastMistakeAt": "2026-11-11T10:00:00Z",
  "nextReviewAt": "2026-11-14T10:00:00Z"
}
```
- `POST /api/v1/exam/mistakes/replay` sorğusuna optional **`questionIds: uuid[]`** əlavə edilməlidir. Dolu olduqda yalnız `NOT_FIXED` və ya `nextReviewAt <= now` suallar qəbul edilir; əks halda `400`.
- **Qeyd:** Ödənişli sınağın cavablarını və izahlarını oxumağa `FREE` planın "ilk 5 izah" məhdudiyyəti **tətbiq edilməməlidir**.

### 4.5 🆕 Sual bildirimi (`Report Question`) — **P1**
Hazırda mobildə yalnız lokal saxlanılır və ya Share Sheet açır (`lib/features/quiz/widgets/question_feedback_actions.dart`).
```http
POST /api/v1/content/questions/{questionId}/report
Authorization: Bearer <accessToken>
X-Track-Id: <trackId>
```
```json
{
  "quizId": "uuid-or-null",
  "attemptId": "uuid-or-null",
  "reason": "WRONG_ANSWER",
  "note": "C variantı daha doğrudur"
}
```
`reason` enum: `WRONG_ANSWER | TYPO | UNCLEAR_TEXT | IMAGE_BROKEN | AUDIO_BROKEN | OUTDATED | OTHER`.
- Eyni istifadəçi eyni sual üçün bildirişini yeniləyə bilməlidir (`200 OK` `{ "reportId": "uuid", "status": "OPEN" }`).
- **Admin endpointləri:** `GET /api/v1/admin/questions/reports`, `PUT /api/v1/admin/questions/reports/{reportId}` (`OPEN | REVIEWED | FIXED | REJECTED`).

### 4.6 Sual bankı və anti-memorization tələbi
- Hər sualın **sabit `questionId`**-si olmalıdır (redaktə ediləndə və təkrarlarda dəyişməsin).
- Düzgün cavab variantlarının (A–E) paylanması balanslı olmalıdır (bütün suallarda B/C yığılmamalıdır).
- Sual dəstəkləri:
  - `MULTIPLE_CHOICE` (A–E, optional `imageUrl`, `audioUrl`)
  - `OPEN_ENDED` (qısa mətn/rəqəm cavabı — DİM açıq tapşırıqları üçün)
  - `ESSAY` (`prompt`, `minWords`, `maxWords`, `rubric[]`)
- Təkrar cəhdlərdə variantların sırası qarışdırıla bilər, lakin `answer` submit və `result` review **sabit option ID/label** ilə işləməlidir.
- **Məzmun həcmi hədəfi (Magistratura):**
  - 19 suallıq pulsuz nümunə (10 Məntiq, 5 İnformatika, 4 Xarici dil)
  - Hər mövzuya `3 × 15 = 45` suallıq mövzu sınaq dəsti (ilk 3 pilot mövzu = 135 sual)
  - Ümumi sınaq variantı = `95` test sualı (ilk buraxılış = 1 variant, üçlük paket = `3 × 95 = 285` sual) + `1` esse mövzusu
  - Həftəlik 20 suallıq fərdi məşq üçün əlavə sual bankı (**20 yeni görülməmiş sual yoxdursa fərdi məşq satılmamalıdır!**)

### 4.7 🔧 Exam flag davranışı (3.H) — **P2**
`PUT /api/v1/exam/attempts/{attemptId}/questions/{questionId}/flag`
- İdempotent `200 OK` body: `{ "questionId": "uuid", "flagged": true }`
- Uğursuzluqda aydın `4xx/5xx` `ApiError` (mobile UI rollback edə bilsin).

---

## 5. Modul 4 — DİM / Magistratura Mövzu və Ümumi Sınaqları

> **Kritik Biznes Qaydası:** Ödənişli sınaqlarda və almazla açılan fərdi məşqlərdə **enerji tutulmur, ipucu yoxdur, dərhal cavab göstərilmir, liqa XP-si və yeni ulduz verilmir** (lakin cavablandırılmış suallar ilk cəhddə gündəlik sayğaca və fəaliyyət gününə 1 dəfə yazılır).

### 5.1 DİM 2026 Magistratura formatı (`docs/magistratura-sinaq-planlari.md`)
| Bölmə | Tip | Tapşırıq sayı | O cümlədən açıq | Müddət | Maks bal |
|---|---|---:|---:|---:|---:|
| Məntiq | Test + Açıq | `50` | `5` | 180 dəq (ümumi) | `50` |
| İnformatika | Test + Açıq | `25` | `5` | 180 dəq (ümumi) | `25` |
| Xarici dil (İngilis) | Test + Açıq + Dinləmə | `20` | `2` | 180 dəq (ümumi) | `20` |
| **Test hissəsi cəmi** | — | **`95`** | **`12`** | **`180 dəq`** | **`95`** |
| Esse | Yazı işi | `1` | — | ayrıca `30 dəq` | **`5`** |
| **Tam sınaq cəmi** | — | **`96`** | — | **`210 dəq`** | **`100`** |

Pulsuz tanışlıq nümunəsi: `10` Məntiq + `5` İnformatika + `4` Xarici dil = **`19` sual, `36` dəqiqə** (bal 19 üzərindən; qəbul balı proqnozu çıxarılmır).

### 5.2 Mərhələli fənn/mövzu sınaq kataloqu (`ExamLedger` + `docs/magistratura-almaz-modeli.md`)
Mövcud lokal MVP (`lib/data/mock/exam_ledger.dart`):
- Hər fənnin bütün mövzuları bitdikdə `25` sual / `35` dəqiqəlik variantlar açılır (`v1/0..3`).
- Qiymət: ilk variant `70 almaz`, sonrakılar `50 almaz`.

Hədəf Magistratura almaz modeli (`docs/magistratura-almaz-modeli.md`):
| Məhsul | Məzmun | Almaz qiyməti | Qayda |
|---|---|---:|---|
| Fərdi məşq (`CUSTOM_PRACTICE`) | Zəif mövzulardan `20` yeni sual (4 × 5) | `50` (A/B test: `60`) | 20 yeni sual yoxdursa satılmasın |
| Mövzu sınağı (`TOPIC_MOCK_VARIANT`) | 1 mövzu, `15` sual, `20 dəq` | `70` | Alınan variant həmişə açıqdır; təkrarda pulsuz |
| Mövzu dəsti (`TOPIC_MOCK_PACK_3`) | Eyni mövzunun `3` fərqli variantı | cəmi `170` | Əvvəlki alışlar çıxılır (`70 + 70 + 30` və ya `70 + 100`) |
| Ümumi sınaq test (`GENERAL_MOCK_TEST`) | `95` sual, `180 dəq`, 1 vaxtlı cəhd | `350` | Esse daxil deyil; izah və səhv təkrarı pulsuzdur |

*Ayrıca mağaza IAP qiymət fərziyyəsi (`docs/magistratura-sinaq-planlari.md`):* Mövzu 3-lü dəst `2.99 ₼`, 1 Ümumi sınaq `4.99 ₼`, 3 Ümumi sınaq paketi `11.99 ₼` (qalan 2-si `7.00 ₼`), Aylıq abunə `19.99 ₼`. **Final qiymət və SKU-lar server konfiqurasiyasından (`GET /api/v1/billing/store`) gəlməlidir.**

### 5.3 🔧 Sınaq kontraktı genişləndirmələri (3.N) — **P0**
`POST /api/v1/exam/attempts` body genişləndirməsi:
```json
{
  "quizId": "uuid",
  "mode": "LESSON | TOPIC_MOCK | SUBJECT_MOCK | GENERAL_MOCK | CUSTOM_PRACTICE | DIAGNOSTIC",
  "paymentMethod": "FREE | ENTITLEMENT | DIAMONDS",
  "idempotencyKey": "uuid"
}
```
- **Atomiklik:** Almazın silinməsi və `exam_attempt` (və daimi variant hüququnun) yaradılması **tək DB tranzaksiyasında** baş verməlidir. Hüquq verilməyibsə almaz tutulmamalıdır.
- **Vaxt və bərpa:** `startedAt`, `expiresAt` (və varsa `sectionEndsAt`) server vaxtı ilə sabitlənməlidir. İstifadəçi çıxıb qayıdanda eyni aktiv cəhd və sabitləşmiş sual sırası bərpa edilir. Vaxt bitibsə server **avtomatik təhvil** verir (`finishedAt = expiresAt`, `autoSubmitted = true`).

`QuizResponse` və `AttemptResponse`-a əlavə:
```json
{
  "sections": [
    { "id": "logic", "title": "Məntiq", "type": "MULTIPLE_CHOICE", "subjectId": "uuid", "questionCount": 50, "durationMinutes": 180, "ordinal": 1 },
    { "id": "cs", "title": "İnformatika", "type": "MULTIPLE_CHOICE", "subjectId": "uuid", "questionCount": 25, "durationMinutes": 180, "ordinal": 2 },
    { "id": "lang", "title": "Xarici dil", "type": "MULTIPLE_CHOICE", "subjectId": "uuid", "questionCount": 20, "durationMinutes": 180, "ordinal": 3 },
    { "id": "essay", "title": "Esse", "type": "ESSAY", "questionCount": 1, "durationMinutes": 30, "ordinal": 4 }
  ]
}
```
`AttemptQuestionResponse`-a əlavə:
```json
{
  "sectionId": "lang",
  "type": "MULTIPLE_CHOICE | OPEN_ENDED | ESSAY",
  "audioUrl": "https://...",
  "prompt": "Esse mövzusu...",
  "minWords": 120,
  "maxWords": 250,
  "rubric": ["Məzmun", "Struktur", "Dil"],
  "answerText": "İstifadəçinin qaralaması və ya açıq cavabı"
}
```
`PUT /api/v1/exam/attempts/{attemptId}/questions/{questionId}/answer` body union:
- Çoxseçimli: `{ "label": "C" }` (boş/null → cavabı sil)
- Açıq cavab / Esse: `{ "answerText": "..." }` (boş → qaralamanı sil)
- Server `minWords`/`maxWords` və `now <= expiresAt` yoxlayır.

`GET /api/v1/exam/attempts/{attemptId}/result` (`AttemptResultResponse`)-a əlavə:
```json
{
  "autoSubmitted": false,
  "chargedDiamonds": 350,
  "isRetake": false,
  "essayPending": true,
  "sectionScores": [
    { "sectionId": "logic", "title": "Məntiq", "type": "MULTIPLE_CHOICE", "correctCount": 38, "wrongCount": 10, "blankCount": 2, "scorePct": 76.0, "durationMs": 4200000 }
  ],
  "topicScores": [
    { "subjectId": "uuid", "topicId": "uuid", "correctCount": 2, "wrongCount": 3, "scorePct": 40.0 }
  ],
  "recommendations": [
    { "subjectId": "uuid", "topicId": "uuid", "priority": "HIGH", "reason": "Say sistemləri üzrə 5 sualdan 3-də səhv", "suggestedQuestionCount": 12 }
  ]
}
```
Esse `ResultItemResponse` sahələri:
```json
{
  "type": "ESSAY",
  "answerText": "...",
  "essayStatus": "NOT_REQUIRED | PENDING_REVIEW | REVIEWED | REJECTED",
  "essayScore": null,
  "essayMaxScore": 5,
  "essayFeedback": null,
  "reviewedAt": null
}
```
- **Qəbul meyarı:** `PENDING_REVIEW` olduqda yekun 100 ballıq nəticə `null` qalmalı, esse balı `0` kimi göstərilməməlidir (`Test 67/95 · Esse yoxlanılır`).
- **Təkrar cəhd:** Alınmış sınaq təkrar işləndikdə əvvəlki nəticə tarixçədə saxlanmalı, yeni nəticə `isRetake: true` kimi işarələnməlidir.

---

## 6. Modul 5 — Enerji Sistemi (`EnergyController`) — **🆕 YENİ (P0)**

`lib/features/energy/energy_controller.dart`-dəki bütün dəqiq sabitlər:
| Parametr | Dəyər |
|---|---:|
| `maxEnergy` | **`25`** |
| `defaultInitialEnergy` | **`6`** |
| `rechargeInterval` | **`60 dəqiqə`** (1 enerji / saat) |
| `bonusStep` (combo / pulsuz claim / video) | **`+5`** |
| Tam doldurma qiyməti (`energyRefillCost`) | **`60 almaz`** |

Biznes qaydaları:
- **Gündəlik pulsuz claim:** Bakı günü üzrə `1` dəfə (`freeClaimDay != todayOrdinal` və `current < max`) → `+5` (max `25`).
- **Sərfin qaydası:** Adi dərsdə yalnız **ilk cavab səhv olanda** `-1` enerji gedir. Səhv təkrarında, boş cavab keçəndə və ödənişli sınaqda **enerji tutulmur**.
- **Combo bərpası:** Ardıcıl 5 düzgün cavab → enerji bonus qaydası (`+5`, max `25`).
- **İzi Plus / limitsiz abunəlik:** `unlimited: true` qaytarır, enerji tutulmur.
- **Atomiklik / Paralellik:** Eyni anda iki `consume` və ya `refill` sorğusu `SELECT ... FOR UPDATE` / optimistik locking ilə seriyalaşdırılmalıdır.

Endpointlər:
```http
GET  /api/v1/energy                    # Cari balans, max, nextRechargeAt, timeUntilFullSec, freeClaimAvailable, unlimited
POST /api/v1/energy/consume            # Body: { "amount": 1, "attemptId": "uuid", "questionId": "uuid", "idempotencyKey": "uuid" }
POST /api/v1/energy/claim-daily-free   # Bakı günü üzrə 1 dəfə +5 enerji
POST /api/v1/energy/refill             # 60 almaz çıx → enerjini 25-ə çatdır (atomik, Idempotency-Key)
POST /api/v1/energy/claim-ad-reward    # Server-Side Verification (SSV) ilə +5 enerji
```
`GET /api/v1/energy` cavabı:
```json
{
  "current": 6,
  "max": 25,
  "unlimited": false,
  "lastRechargeAt": "2026-12-24T05:31:00Z",
  "nextRechargeAt": "2026-12-24T06:31:00Z",
  "secondsUntilFull": 66660,
  "freeClaimAvailable": true,
  "freeClaimedToday": false,
  "refillCostDiamonds": 60,
  "adBonusStep": 5,
  "adsRemainingToday": 3
}
```

---

## 7. Modul 6 — Almaz Cüzdanı, Mağaza, Sandıqlar, Gücləndiricilər və Real Ödənişlər

> [!IMPORTANT]
> **Köhnə `coins` vs yeni `diamonds` uzlaşdırması:** Mövcud `api-docs.json`-da `/api/v1/billing/coins` (`payWithCoins`: fənn sınağı 12, ümumi sınaq 30 coin) var. Yeni İzi iqtisadiyyatında vahid valyuta **Almazdır (Diamonds)**. Backend ya `/api/v1/billing/coins` endpointini yeni tariflərə köçürməli (və köhnə coin balanslarını konvertasiya etməli), ya da yeni `/api/v1/wallet/*` endpointləri açıb köhnə `12`/`30` tariflərini yeni almaz tarifləri ilə qarışdırmamalıdır.

### 7.1 Dəqiq Almaz Paketləri (IAP SKUs — `DemoCredit`)
| SKU | Paket adı | Almaz | Hədəf qiymət |
|---|---|---:|---:|
| `diamonds_50` | Bir ovuc almaz | `50` | `0.99 ₼` |
| `diamonds_120` | Kiçik kisə | `120` | `1.99 ₼` |
| `diamonds_350` | Böyük kisə | `350` | `4.99 ₼` |
| `diamonds_800` | Almaz sandığı | `800` | `9.99 ₼` |
| `diamonds_2000` | Kral xəzinəsi | `2000` | `19.99 ₼` |

(Bundan əlavə abunəliklər: `izi_plus_monthly`, `izi_plus_yearly` və ya `SINGLE_SUBJECT_*` / `FULL_*` — hamısı `GET /api/v1/billing/store`-dan dinamik gəlməlidir.)

### 7.2 Mağaza əşyaları və qiymətlər (`ShopItem` & `LocalRewardRepository`)
| Əşya / Əməliyyat | Enum / Key | Almaz | Effekt |
|---|---|---:|---|
| Seriya dondurma | `STREAK_FREEZE` | **`30`** | `freezeCount += 1`; `0`-dan alınırsa `freezeArmedDay = today` |
| XP gücləndirici | `XP_BOOST` | **`25`** | **`+15 dəqiqə`** 2× XP (aktivdirsə müddətin üzərinə əlavə olunur) |
| İpucu | `HINT` | **`10`** | `hintCount += 1` |
| Seriya təmiri | `STREAK_REPAIR` | **`20`** | Dünənki boşluğu (`day - 1`) bağlayır (yalnız 1 günlük qırılmada) |
| Tam enerji | `ENERGY_REFILL` | **`60`** | Enerjini `25`-ə çatdırır (yalnız `current < 25` olduqda) |

### 7.3 Pulsuz almaz mənbələri və sandıqlar
| Mənbə | Məbləğ | Limit / Qayda |
|---|---:|---|
| Gündəlik sandıq (`DAILY_CHEST`) | **`+10`** | Bakı günü üzrə `1` dəfə |
| Gündəlik hədəf sandığı (`GOAL_CHEST`) | **`+10` + `15 dəq 2× XP`** | Bakı günü üzrə `1` dəfə; `dailySolved >= goalForDay` |
| Mövzu sandığı (`TOPIC_CHEST`) | **`+25`** | Hər `subjectId/topicId` üçün ömürlük `1` dəfə (tək indeksli və sonuncu olmayan mövzu tamamlandıqda) |
| Reklam izləmə (`REWARDED_AD`) | **`+5`** | Bakı günü üzrə max **`3` dəfə** (`15 almaz/gün`) |
| Dost dəvəti (`REFERRAL_INVITE`) | **`+50`** | Təsdiqlənmiş yeni istifadəçi qeydiyyatı + ilk dərs (anti-abuse!) |

### 7.4 🆕 Wallet, Rewards, Shop və Boost endpointləri — **P0/P1**
```http
GET  /api/v1/rewards/state                   # Tam snapshot: balance, streak, freezeCount, hintCount, xpBoostUntil, daily/goal/topic claims, adsRemainingToday, practiceDays, frozenDays, repairs
POST /api/v1/rewards/chests/daily/claim      # Idempotency-Key
POST /api/v1/rewards/chests/goal/claim       # Idempotency-Key; server dailySolved >= goalForDay yoxlayır
POST /api/v1/rewards/chests/topic/claim      # Body: { "subjectId": "uuid", "topicId": "uuid" }
POST /api/v1/rewards/streak/repair           # Body: { "dayOrdinal": 20446 }, Idempotency-Key, -20 almaz
POST /api/v1/rewards/ads/claim               # Rewarded Ad SSV token/nonce → +5 almaz (max 3/gün)

GET  /api/v1/shop/items                      # Aktiv və "coming soon" məhsullar, qiymətlər
POST /api/v1/shop/purchase                   # Body: { "item": "STREAK_FREEZE|XP_BOOST|HINT", "idempotencyKey": "uuid" }
POST /api/v1/shop/hints/consume              # Body: { "attemptId": "uuid", "questionId": "uuid", "idempotencyKey": "uuid" }
```
*Qeyd:* `GET /api/v1/billing/coins/transactions` bütün kredit/debit əməliyyatlarını dəqiq `reason` tipi ilə qaytarmalıdır: `IAP_PURCHASE`, `AD_REWARD`, `REFERRAL`, `DAILY_CHEST`, `GOAL_CHEST`, `TOPIC_CHEST`, `SHOP_FREEZE`, `SHOP_XP_BOOST`, `SHOP_HINT`, `STREAK_REPAIR`, `ENERGY_REFILL`, `EXAM_PURCHASE`, `CUSTOM_PRACTICE`, `ADMIN_ADJUST`, `REFUND`.

### 7.5 🔧 Real Ödəniş (IAP) və Webhook təhlükəsizliyi — **P0 (monetizasiya üçün)**
Mövcud `POST /api/v1/billing/purchases`, `POST /api/v1/public/billing/webhooks/apple`, `POST /api/v1/public/billing/webhooks/google` yoxlanılmalıdır:
1. Client **heç vaxt** almaz məbləğini və ya qiyməti təyin edə bilməz — server yalnız `productId` + mağaza qəbzini (`App Store JWS transaction` / `Google Play purchaseToken`) təsdiqləyir.
2. Eyni `transactionId` / `purchaseToken` DB-də **`UNIQUE`** olmalıdır (təkrar sorğuda `200 OK` eyni nəticə qaytarsın, ikinci dəfə almaz yazmasın).
3. Refund / chargeback webhook-u gəldikdə (`REFUND` / `REVOKE`) müvafiq jurnal qeydi və abunə ləğvi edilməlidir.
4. Abunə bitdikdə əvvəldən ayrıca alınmış dəstlər, istifadə olunmamış ayrıca cəhdlər və tarixçə **qorunmalıdır**.

### 7.6 🔧 Paywall və tək-fənn plan aydınlığı (3.P) — **P1**
- `GET /api/v1/entitlements/access`: `tier`, `planSubjectId`, bitmə tarixi, kreditlər, limitlər.
- Kilidli action-larda `paywall` obyekti həmişə `reason` (`SUBJECT_NOT_IN_PLAN`, `GENERAL_MOCK_NOT_IN_PLAN`, `NO_CREDITS_LEFT`, ...), `offers[]`, `usage`, `diamondCost` (və ya `coinCost`) qaytarmalıdır.

---

## 8. Modul 7 — Seriya (Streak), Donma (Freeze), Təmir və Home Widget

### 8.1 Seriya hesablama alqoritmi (`LocalRewardRepository.forDay`)
Bütün tarixlər `Asia/Baku` `dayOrdinal` kimi:
1. `covered = practiceDays ∪ repairs ∪ frozenDays`.
2. Əgər `freezeCount > 0` və `freezeArmedDay != null` olarsa, `yesterday = today - 1`-dən geriyə doğru boş günlər yoxlanılır:
   - **Kritik qayda:** Donma ehtiyatı **yalnız bütün boşluğu tam körpüləyə bilirsə** (`gapDays <= freezeCount` və `covered` günə çatırsa) xərclənir. Çatmırsa freeze boşa xərclənmir!
3. `days = sorted(practiceDays ∪ repairs ∪ frozenDays)`. Ardıcıl günlərdən cari `streak` və `longestStreak` hesablanır.
4. Əgər son aktiv gün `today - 1` və ya `today`-dirsə → `streak` aktivdir, əks halda `0`.
5. **Təmir şansı (`repairedStreak`):** Əgər istifadəçi `today` məşq edibsə və əvvəlki aktiv gün `today - 2`-dirsə (tək 1 günlük boşluq), `repairedStreak = run_before_gap + 2`. İstifadəçi **`20 almaz`** ödəyib `today - 1`-i `repairs`-ə əlavə edə bilər.
6. **Gündəlik hədəf dondurması:** Günün hədəfi dəyişdirilsə də, artıq həmin gün iddia edilmiş (claimed) hədəf `claimedGoal` kimi sabit qalır.

### 8.2 🆕 Home Widget snapshot (Android/iOS) — **P2**
`lib/core/home_widgets.dart`-ə uyğun yığcam endpoint:
```http
GET /api/v1/mobile/widget-snapshot
```
```json
{
  "dayOrdinal": 20446,
  "streak": 7,
  "weekMask": 127,
  "frozenMask": 4,
  "freezeCount": 1,
  "solvedToday": 12,
  "goalToday": 20,
  "nextGoal": 20,
  "timezone": "Asia/Baku"
}
```
(`weekMask`/`frozenMask`: bit `0` = bugün, bit `1` = dünən, ... bit `6` = 6 gün əvvəl; `practiceDays | repairs` bitləri.)

---

## 9. Modul 8 — Liqa, Reytinq və Həftəlik Dəyişikliklər

### 9.1 Dəqiq 10 Liqa Cədvəli (`lib/features/leaderboard/league_header.dart`)
| # | Tier Enum | Azərbaycan adı | Minimum XP |
|---:|---|---|---:|
| 1 | `BRONZE` | Bürünc | `0` |
| 2 | `SILVER` | Gümüş | `250` |
| 3 | `GOLD` | Qızıl | `500` |
| 4 | `EMERALD` | Zümrüd | `750` |
| 5 | `DIAMOND` | Almaz | `1000` |
| 6 | `RUBY` | Yaqut | `1250` |
| 7 | `SAPPHIRE` | Safir | `1500` |
| 8 | `AMETHYST` | Ametist | `1750` |
| 9 | `OBSIDIAN` | Obsidian | `2000` |
| 10 | `IZI` | İzi | `2500` |

### 9.2 🔧 Leaderboard `Entry` və `Me` genişləndirməsi (3.B & 3.C) — **P0**
Endpointlər (mövcud ✅): `GET /api/v1/gamification/leaderboard/{daily,weekly,monthly,yearly,all-time}`

**Bug/P0:** `displayName` hazırda username qaytara bilir. Mütləq qayda:
- `displayName` = `trim(name + " " + surname)` (soyad boşdursa yalnız `name`). **Heç vaxt** username / `@handle` / e-poçt yazılmamalıdır!
- `name`, `surname`, `username` ayrı sahələr kimi əlavə edilməlidir.
- `avatar` (`AvatarConfigDto | null`), `photoFileId`, `streakDays`, `rankTier`, `rankDivision`, `rankLabel` qaytarılmalıdır.
- `Me` obyektində: `eligible`, `position`, `xp`, `displayName`, `name`, `surname`, `username`, `photoFileId`, `avatar`, `rankTier`, `rankLabel`, **`completedDistinctQuizzes`**, **`requiredQuizzesForEligibility`** (`2`).
- **Uyğunluq (Eligibility):** Reytinq yarışına qoşulmaq üçün istifadəçi **`2` fərqli test** (məhsul qərarına görə cəhd və ya keçid) tamamlamalıdır.
- **Həftəlik tədbir/dəyişiklik:** Server həftə sonu/daxili `previousPosition`, `bestPositionThisWeek`, `promotedFromTier` sahələrini qaytara bilər ki, mobil `WeeklyChanges` (rank climb, podium `<=3`, league promotion) animasiyalarını etibarlı göstərsin.
- **XP mühafizəsi:** Eyni suala/gündə təkrar cavab veriləndə liqa XP-si sonsuz artırıla bilməməlidir (sual + gün üzrə limit). Ödənişli sınaqlar liqa XP-sinə əlavə edilməməlidir.

---

## 10. Modul 9 — Nailiyyətlər (30 × 3), Medallar (12) və Şəxsi Rekordlar (17)

### 10.1 🆕 Nailiyyətlər API (3.E) — **P1**
```http
GET /api/v1/gamification/achievements
Authorization: Bearer <accessToken>
X-Track-Id: <trackId>
```
Cavab:
```json
{
  "unlockedCount": 8,
  "totalCount": 30,
  "unlockedTiers": 14,
  "totalTiers": 90,
  "items": [
    {
      "id": "quizExplorer",
      "title": "İlk test",
      "unit": "test",
      "currentValue": 5,
      "currentLevel": 2,
      "tiers": [
        { "level": 1, "target": 1, "title": "İlk test", "unlocked": true, "unlockedAt": "2026-12-01T10:00:00Z" },
        { "level": 2, "target": 5, "title": "Sınaqçı", "unlocked": true, "unlockedAt": "2026-12-15T12:00:00Z" },
        { "level": 3, "target": 10, "title": "Test ustası", "unlocked": false, "unlockedAt": null }
      ]
    }
  ]
}
```
Server-side hesablanmalı olan **bütün 30 `AchievementId` və 3 pilləli hədəflər**:

| `id` | Başlıq | Vahid | Səviyyə 1 / 2 / 3 | Qayda |
|---|---|---|---:|---|
| `quizExplorer` | İlk test | test | `1 / 5 / 10` | Fərqli testlərdə `>= 50%` |
| `perfectionist` | Qüsursuz zəka | qüsursuz test | `1 / 3 / 6` | Fərqli testlərdə `100%` |
| `starCollector` | Ulduz ovçusu | ulduz | `6 / 15 / 25` | Ümumi qazanılan ulduz |
| `topicConqueror` | Mövzu fatehi | mövzu | `1 / 4 / 9` | Tam tamamlanan mövzular |
| `streakKeeper` | Alov qoruyucusu | gün | `3 / 7 / 30` | Ardıcıl məşq günləri (seriya) |
| `leagueClimber` | Zəfər yolu | XP | `250 / 1000 / 2500` | Ümumi XP (Gümüş / Almaz / İzi) |
| `dailyDisciplined` | Hədəf çempionu | gün | `1 / 5 / 14` | Gündəlik hədəfə çatılan fərqli günlər |
| `mistakeFixer` | Səhv düzəldən | düzəliş | `1 / 5 / 15` | Təkrarda düzəldilən səhv / ulduz artımı |
| `chestHunter` | Xəzinə ovçusu | sandıq | `1 / 4 / 10` | Açılan gündəlik/hədəf/mövzu sandıqları |
| `answered` | Sual marafonu | sual | `20 / 50 / 100` | **Bir gündə** cavablanan sual (boş sayılmır) |
| `correct` | Dəqiq atış | düzgün cavab | `15 / 40 / 80` | **Bir gündə** düzgün cavab |
| `goalRun` | Hədəf seriyası | gün | `2 / 5 / 10` | **Ardıcıl** gündəlik hədəf günləri |
| `topics` | Xəritəçi | mövzu | `2 / 3 / 5` | **Bir gündə** fərqli mövzularda sual |
| `variety` | Yeni yollar | test | `3 / 6 / 10` | **Bir gündə** fərqli test keçmək (`>=50%`) |
| `triple` | Ulduz yağışı | test | `2 / 5 / 9` | **Bir gündə** 3 ulduz (`>=90%`) sayı |
| `flawless` | Səhvsiz seriya | test | `2 / 4 / 7` | **Bir gündə ardıcıl** 100% testlər |
| `mastery` | Almaz kolleksiyası | test | `4 / 12 / 30` | Fərqli testlərdə 3 ulduz |
| `comeback` | İkinci nəfəs | test | `2 / 6 / 15` | Bir neçə dəfə həll edilib ən az 1 dəfə keçilən fərqli test |
| `days` | Məşq təqvimi | gün | `3 / 14 / 60` | Ümumi fərqli məşq günləri (fasilə olsa da) |
| `wisdom` | Bilik xəzinəsi | düzgün cavab | `50 / 250 / 1000` | Ümumi düzgün cavab sayı |
| `doubleChest` | Qoşa xəzinə | gün | `2 / 7 / 21` | Eyni gündə həm gündəlik, həm hədəf sandığını açmaq |
| `weekCorrect` | Zəka zirvəsi | cavab | `35 / 100 / 250` | **Bir həftədə** düzgün cavab |
| `weekStars` | Süd yolu | ulduz | `12 / 30 / 75` | **Bir həftədə** qazanılan ulduz |
| `weekPerfect` | Qızıl qələm | test | `3 / 8 / 20` | **Bir həftədə** 100% test |
| `weekDays` | Yeddi gün | gün | `3 / 5 / 7` | **Bir həftədə** fərqli məşq günləri |
| `weekTopics` | Bilik körpüsü | mövzu | `3 / 6 / 10` | **Bir həftədə** fərqli mövzular |
| `weekImproved` | Yüksələn xətt | test | `2 / 5 / 10` | **Bir həftədə** ulduzu artan fərqli testlər |
| `recoveries` | Geri dönüş | uğurlu təkrar | `2 / 6 / 15` | Həftəyə 0 ulduzla başlayıb həmin həftə `>=1` ulduza qalxmaq |
| `steadyWeeks` | Sabit addımlar | həftə | `2 / 5 / 12` | Ən azı 3 gün məşq edilmiş fərqli həftələr |
| `strongDays` | Onluqlar klubu | gün | `3 / 10 / 30` | Ən azı 10 düzgün cavab verilmiş fərqli günlər |

### 10.2 🆕 Medallar (`GET /api/v1/gamification/medals`) — **P1**
12 daimi medal (`lib/features/achievements/medals.dart`):
| `id` | Başlıq | Şərtlər (`AchievementId >= target`) |
|---|---|---|
| `start` | İzi ilə ilk addım | `quizExplorer >= 1` |
| `aim` | Sərrast | `perfectionist >= 1` |
| `orbit` | Ulduz ovçusu | `starCollector >= 15` |
| `rhythm` | Öz ritmində | `streakKeeper >= 3` **və** `dailyDisciplined >= 2` |
| `reader` | Kitab qurdu | `topicConqueror >= 3` **və** `mastery >= 5` |
| `retry` | Əzmkarlıq | `mistakeFixer >= 10` **və** `perfectionist >= 3` |
| `sprint` | Sürətli start | `correct >= 50` |
| `week` | Yeddi zirvə | `goalRun >= 7` |
| `scholar` | Bilik ustası | `wisdom >= 500` **və** `topicConqueror >= 10` |
| `galaxy` | Ulduz dəstəsi | `starCollector >= 100` **və** `perfectionist >= 10` |
| `marathon` | Marafonçu | `streakKeeper >= 30` **və** `dailyDisciplined >= 20` |
| `legend` | İzi əfsanəsi | `topicConqueror >= 20` **və** `mastery >= 50` **və** `wisdom >= 1000` |

*Qayda:* Medal bir dəfə qazanıldıqdan sonra həmişə `earned` siyahısında saxlanır.

### 10.3 🆕 Şəxsi rekordlar (`GET /api/v1/progress/records`) — **P2**
`lib/data/models/daily_records.dart`-ə əsasən:
- **Gündəlik maksimumlar (`{ value, dayOrdinal }`):** `xp`, `perfect`, `passed`, `stars`, `answered`, `correct`, `single` (tək testdə ən çox düzgün), `topics`, `variety`, `triple`, `flawless` (ardıcıl səhvsiz run).
- **Həftəlik maksimumlar (`{ value, mondayOrdinal }`):** `correct`, `stars`, `perfect`, `days`, `topics`, `improved`.
- **Əlavə cəmlər:** `activeDays`, `totalCorrect`, `recoveries`, `steadyWeeks`, `strongDays`, `longestStreak` (+ nail olunduğu gün).
- **Tied record qaydası:** Bərabərlikdə **ilk qoyulduğu tarix** qorunur.

---

## 11. Modul 10 — Sosial Lent, Hekayələr, İzləmə və Referral/QR — **🆕 YENİ (P2)**

Hazırda `FeedScreen`, `ProfileFriends`, `FeedStories` tam lokal nümunə data ilə işləyir.

```http
# İzləmə və dost axtarışı
GET    /api/v1/social/users/search?q=aynur&page=0&size=20
GET    /api/v1/social/suggestions                           # Tanıya biləcəyin şəxslər
GET    /api/v1/social/users/{userId}/followers
GET    /api/v1/social/users/{userId}/following
POST   /api/v1/social/users/{userId}/follow
DELETE /api/v1/social/users/{userId}/follow

# Lent & Hekayələr & Kudos
GET    /api/v1/social/feed?cursor=...&size=20               # Avtomatik milestone postları (seriya, həftəlik XP, 100% test) + gündəlik sual
GET    /api/v1/social/stories                               # Son 24 saat aktiv hekayələr + seen status
POST   /api/v1/social/stories/{storyId}/seen
POST   /api/v1/social/posts/{postId}/kudos                  # Bəyənmə/təbrik toggle
POST   /api/v1/social/posts/{postId}/answer                 # Lentdəki gündəlik sual cavabı (1 dəfə bonus XP)
GET    /api/v1/social/activity                              # İzləyici, kudos, nailiyyət bildirişləri
POST   /api/v1/social/activity/read                         # Oxundu işarələmə
```
Feed post növləri: `DAILY_QUESTION`, `STREAK_MILESTONE`, `WEEKLY_XP`, `PERFECT_QUIZ`, `LEAGUE_PROMOTION`, `MEDAL_EARNED`.

**Referral / Dəvət (`GET /api/v1/billing/referral` mövcud ✅ — genişləndir):**
- Unikal dəvət kodu və universal link (`https://hazirol.az/i/{code}` — QR bununla generasiya olunur).
- `POST /api/v1/billing/referral/apply` (`{ "code": "..." }`) — yeni qeydiyyat zamanı.
- **Anti-abuse:** Bonus (`+50 almaz`) yalnız dəvət olunan istifadəçi e-poçt/OAuth təsdiqləyib **ilk testini bitirdikdən** sonra və eyni cihaz/özünə dəvət olmadıqda 1 dəfə yazılır.

---

## 12. Modul 11 — Bildirişlər, Push (FCM/APNs), Bannerlər və Dəstək

Mövcud endpointlər (✅):
- `GET/PUT /api/v1/notifications/preferences`
- `POST/DELETE /api/v1/notifications/push-tokens`
- `GET /api/v1/notifications`
- `GET /api/v1/mobile/banners`
- `GET/POST /api/v1/support/messages`
- `GET /api/v1/public/support/faqs`
- `GET /api/v1/public/support/legal/{type}` (`privacy`, `terms`, ...)

Mobil push kontraktı (`lib/core/network/push_notifications.dart`):
- Android channel ID-lər: **`hazirol_push_v2`** (ümumi push), **`daily_study_v2`** (gündəlik məşq)
- iOS category ID-lər: **`izi_push`**, **`izi_reminder`** (action-lar: `start_practice`, `remind_later`)
- FCM `data` payload sahələri: `title`, `body`, `screen` (deep link açar sözü), `notificationId`
- Android raw sound: `izi_notif`, iOS sound: `izi_notif.caf`
- Server avtomatik kampaniyaları:
  - Gündəlik məşq xatırlatması (istifadəçinin `reminderTime`-ına uyğun `Asia/Baku` — əgər həmin gün artıq məşq edibsə göndərmə)
  - Seriya təhlükədə xəbərdarlığı (axşam, gün ərzində məşq etməyibsə)
  - Həftəlik liqa sonu / nəticəsi (bazar axşamı / bazar ertəsi səhər)
  - Esse yoxlanışı tamamlandı (`ESSAY_REVIEWED`)
- **Banner `deepLink` kontraktı (3.G):** `linkType: "IN_APP" | "EXTERNAL"`, in-app whitelist: `store`, `mock-exam`, `subjects`, `subscription`, `promo`, `mistakes`, `stats`, `saved`, `achievements`, `referral`, `leaderboard`, `profile`.

---

## 13. Məlumat Bazası — Əsas Yeni / Yenilənən Cədvəllər

| Cədvəl | Məqsəd / Kritik Constraint |
|---|---|
| `users` | + `avatar_config JSONB`, `username CITEXT UNIQUE`, `experience_level`, `daily_goal_questions`, `reminders_enabled`, `reminder_time`, `recommended_topic_id`, `deleted_at` |
| `user_preferences` | `user_id PK`, `study_options JSONB`, `hidden_subjects_by_track JSONB` |
| `user_energy` | `user_id PK`, `current INT (0..25)`, `max_energy INT DEFAULT 25`, `last_recharge_at TIMESTAMPTZ`, `free_claim_day INT`, `version INT` (optimistic lock) |
| `diamond_wallets` | `user_id PK`, `balance BIGINT CHECK (balance >= 0)` |
| `diamond_transactions` | `id UUID PK`, `user_id`, `delta BIGINT`, `balance_after BIGINT`, `reason`, `ref_type`, `ref_id`, `idempotency_key UNIQUE`, `created_at` |
| `store_receipts` | `provider`, `transaction_id UNIQUE`, `user_id`, `product_id`, `status`, `raw_payload`, `verified_at` |
| `reward_state` | `user_id PK`, `freeze_count`, `freeze_armed_day`, `hint_count`, `xp_boost_until`, `streak`, `longest_streak`, `daily_claim_day`, `goal_claim_day`, `claimed_goal`, `ads_day`, `ads_count` |
| `reward_calendar_days` | `PK (user_id, day_ordinal, kind)` (`PRACTICE \| FROZEN \| REPAIR`) |
| `topic_chest_claims` | `PK (user_id, subject_id, topic_id)`, `claimed_at` |
| `exam_attempts` / `exam_questions` / `exam_answers` | + `mode`, `sections JSONB`, `charged_diamonds`, `is_retake`, `auto_submitted`, `essay_status`, `essay_score`, `essay_feedback`, `answer_text`, `audio_url` |
| `user_exam_entitlements` | `PK (user_id, product_type, target_id)` (alınmış mövzu sınaq variantları daimi hüquq!) |
| `user_achievements` | `PK (user_id, achievement_id)`, `current_value`, `current_level`, `tier1_at`, `tier2_at`, `tier3_at` |
| `user_medals` | `PK (user_id, medal_id)`, `earned_at` |
| `user_records` | `PK (user_id, scope, metric)`, `best_value`, `best_day` |
| `question_reports` | `id UUID PK`, `user_id`, `question_id`, `quiz_id`, `attempt_id`, `reason`, `note`, `status`, `created_at` |
| `user_follows` | `PK (follower_id, followee_id)`, `created_at` |
| `feed_posts` / `feed_kudos` / `story_views` | Sosial lent, kudos, görülmüş hekayələr |

---

## 14. Qeyri-Funksional, Təhlükəsizlik və Keyfiyyət Tələbləri

1. **Client-side yox, Server-side Source of Truth:** XP, almaz, enerji, ulduz, seriya, nailiyyət, qiymət, sınaq vaxtı, IAP qəbzi, rewarded ad SSV və `outfit` kilidləri **heç vaxt** klient tərəfindən verilmiş dəyərlərə etibar etməməlidir.
2. **İdempotentlik və Atomiklik:** Bütün maliyyə/balans/sandıq/reklam/sınaq başlatma mutasiyaları `Idempotency-Key` + DB tranzaksiyası (`FOR UPDATE` və ya optimistik locking) ilə qorunmalıdır. Balans heç vaxt mənfiyə düşməməlidir (`CHECK (balance >= 0)`).
3. **Rate Limiting:** OTP resend, login, forgot password, ad claim, question report, friend search və referral apply endpointlərində rate limit olmalıdır.
4. **Məlumat təcridi və GDPR:** `GET /users/{id}/public` heç bir PII (`email`, `phone`, `deviceId`) qaytarmır; `DELETE /users/me` tam silinmə/anonimləşdirmə icra edir.
5. **Observability:** Correlation ID (`X-Request-Id`), strukturlaşdırılmış JSON loglar, ödəniş/webhook/attempt-finish/push-send üzrə alert və metrikalar.
6. **Swagger (`api-docs.json`) sinxronizasiyası:** Hər yeni/dəyişən endpoint OpenAPI 3.0-də tam schema ilə sənədləşdirilməlidir.

---

## 15. Tövsiyə Olunan İcra Sırası (Roadmap)

### Faz 0 — MVP Real API Qoşulması & Store Compliance (**P0 — kritik**)
1. `DELETE /api/v1/users/me` (App Store & Play Store tələbi)
2. `POST /api/v1/auth/apple/mobile` (iOS App Store tələbi)
3. Leaderboard `Entry` / `Me` — `displayName` = ad+soyad, `name`, `surname`, `username`, `avatar` (3.B, 3.C)
4. `GET /api/v1/gamification/users/{userId}/public` (3.A)
5. `PUT /api/v1/users/update` → `avatar_config JSONB` + MinIO profil şəkil icazəsi (3.Q)
6. Access / progress / `continueCard` / `progressPct` / `overallPreparationPercent` uyğunluğu (3.D, 3.I, 3.L)
7. `GET /api/v1/exam/mistakes/{questionId}` + `questionIds` replay (3.M)
8. `PUT/GET /api/v1/users/me/onboarding` & `diagnostic` (tövsiyə edilən mövzu bərpası)
9. CMS təmizliyi (test başlıqlarını production-dan çıxarmaq, publish validation — 3.K)

### Faz 1 — İzi Oyunlaşdırma, Enerji, Almaz & Real Monetizasiya (**P0/P1**)
10. Enerji modulu (`/api/v1/energy/*`, `max=25`, `refill=60 almaz`, atomik consume)
11. Almaz cüzdanı & Mağaza & Sandıqlar & Seriya freeze/repair (`/api/v1/rewards/*`, `/api/v1/shop/*`) — köhnə `coins` 12/30 ilə tam ayırma!
12. Real Apple / Google IAP receipt validation + webhook refund/revoke + Rewarded Ad SSV (`+5`, max `3/gün`)
13. `GET /api/v1/gamification/achievements` (30×3) və `medals` (12)
14. `POST /api/v1/content/questions/{questionId}/report` + admin queue

### Faz 2 — Magistratura DİM Sınaqları & Sosial (**P1/P2**)
15. `GENERAL_MOCK` / `TOPIC_MOCK` / `CUSTOM_PRACTICE` tam kontraktı: `sections[]`, `OPEN_ENDED`, `audioUrl` dinləmə, `ESSAY` (`minWords/maxWords`, `EssayStatus`, max `5` bal), `topicScores`, `recommendations` (3.N)
16. `GET /api/v1/progress/records` (17 şəxsi rekord) & `GET /api/v1/mobile/widget-snapshot`
17. `GET/PUT /api/v1/users/me/preferences` (`StudyPreferences` + `hiddenSubjectsByTrack`)
18. Sosial lent, hekayələr, izləmə, kudos, referral anti-abuse (`/api/v1/social/*`)
19. Banner `linkType` & exam `flag` rollback error contract (3.G, 3.H)

---

## 16. Qəbul Meyarları (QA Checklist)

- [ ] Yeni hesab email/Google/Apple ilə daxil olub çıxanda bütün seçimlər (`dailyGoal`, `remindersEnabled`, `reminderTime`, `recommendedTopicId`, `avatar`, `xp`, `streak`, `energy`, `diamonds`) bərpa olunur.
- [ ] `DELETE /users/me` sonrasında köhnə JWT işləmir, eyni istifadəçi yenidən qeydiyyatdan keçəndə köhnə proqres/izləmə/şəkil qalmır.
- [ ] Paralel 2 `energy/consume` sorğusunda `6` enerjidən tam `4` qalır (race condition yoxdur).
- [ ] Eyni `Idempotency-Key` ilə təkrar `shop/purchase`, `energy/refill`, `chests/*/claim`, `exam/attempts` ikinci dəfə almaz yazmır/silmir.
- [ ] `outfit=4` (250 XP-siz) və `outfit=5` (1000 XP-siz) `403 AVATAR_OUTFIT_LOCKED` qaytarır.
- [ ] Freeze ehtiyatı yalnız **bütün** boşluğu bağlaya biləndə xərclənir; `repair` yalnız `1` günlük qırılmada `-20` almazla işləyir.
- [ ] Leaderboard-da heç bir sətirdə username və ya e-poçt göstərilmir; yalnız `name + " " + surname`.
- [ ] Ödənişli sınaqda enerji tutulmur, izahlar ödənişsiz açılır, vaxt bitəndə auto-submit olur, esse `PENDING_REVIEW` olanda bal `0` göstərilmir.
- [ ] `api-docs.json` yenilənib və bütün yeni endpointlər Swagger-də test edilə bilir.
