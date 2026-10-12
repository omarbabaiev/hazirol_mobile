# Hazırol — Mobil API sənədi

Mobil tətbiqin (iOS / Android) istifadə etdiyi bütün backend endpoint-ləri. Admin endpoint-ləri (`/api/v1/admin/**`) bu sənədə daxil deyil.

> Canlı və tam sxem Swagger-dədir: **https://api.hazirol.az/swagger-ui.html**
> Bu sənəd ilə Swagger fərqli olarsa, Swagger doğrudur.
> JSON nümunələrindəki dəyərlər (qiymətlər, məhsul id-ləri, adlar) yalnız nümunədir — real dəyərlər API-dən gəlir.

---

## Mündəricat

1. [Ümumi qaydalar](#1-ümumi-qaydalar)
2. [Əsas axınlar (flow-lar)](#2-əsas-axınlar)
3. [Auth və qeydiyyat](#3-auth-və-qeydiyyat)
4. [Profil, istiqamətlər, cihazlar](#4-profil-istiqamətlər-cihazlar)
5. [Ana səhifə və bannerlər](#5-ana-səhifə-və-bannerlər)
6. [Kataloq (fənn → mövzu → test)](#6-kataloq)
7. [Test / sınaq həlli](#7-test--sınaq-həlli)
8. [Səhvlər və təkrar](#8-səhvlər-və-təkrar)
9. [İrəliləyiş və statistika](#9-irəliləyiş-və-statistika)
10. [Yadda saxlanılanlar və qeydlər](#10-yadda-saxlanılanlar-və-qeydlər)
11. [Plan, store, alış, promo kod](#11-plan-store-alış-promo-kod)
12. [Gamification (XP, streak, reytinq)](#12-gamification)
13. [Bildirişlər (push)](#13-bildirişlər)
14. [Dəstək, FAQ, hüquqi səhifələr](#14-dəstək-faq-hüquqi-səhifələr)
15. [Fayl yükləmə](#15-fayl-yükləmə)
16. [Paywall bloku (`EntitlementDecision`)](#16-paywall-bloku)
17. [Enum-lar](#17-enum-lar)

---

## 1. Ümumi qaydalar

### Base URL

```
https://api.hazirol.az
```

Bütün yollar `/api/v1` ilə başlayır.

### Header-lər

| Header | Nə vaxt | Təsvir |
|---|---|---|
| `Authorization: Bearer <accessToken>` | `/public/**` və `/auth/**` xaricində hamısında | Keycloak JWT |
| `Content-Type: application/json` | body olan sorğularda | Fayl yükləmədə `multipart/form-data` |
| `X-Track-Id: <uuid>` | opsional, istiqamətə bağlı bütün endpoint-lərdə | Ekranın hansı istiqamət üzrə olduğunu açıq göstərir. Göndərilməsə istifadəçinin **aktiv** istiqaməti götürülür. UUID olmayan dəyər → `400`. |
| `X-Device-Id: <string>` | `/users/devices` endpoint-lərində | Cihazın sabit id-si (max 128 simvol). Hazırda digər endpoint-lərdə məcburi deyil, amma hər sorğuda göndərmək tövsiyə olunur. |

### Formatlar

- **Tarix-vaxt** (`OffsetDateTime`): ISO-8601 string — `"2026-10-03T14:25:00+04:00"`
- **Tarix** (`LocalDate`): `"2026-10-03"`
- **Id-lər**: UUID string
- **Faiz / qiymət** (`BigDecimal`): JSON number — `72.5`
- **Nullable**: aşağıdakı modellərdə `?` ilə işarələnmiş sahələr `null` ola bilər.

### Səhifələmə (pagination)

`page` (0-dan başlayır) və `size` query parametrləri. Cavab **sadə massivdir** (`[...]`), total sayı qaytarılmır — gələn massiv `size`-dan kiçikdirsə, son səhifədir.

### Xəta formatı

```json
{ "status": 403, "message": "Topic is not in your plan" }
```

Bəzi təhlükəsizlik xətalarında əlavə `code` sahəsi gəlir:

```json
{ "status": 401, "message": "Signed in on another device", "code": "SESSION_REPLACED" }
```

| Status | Mənası / klient nə etməlidir |
|---|---|
| `400` | Səhv sorğu (məs. keçərsiz promo kod, səhv `X-Track-Id`) |
| `401` (body-siz) | Access token bitib / etibarsızdır → `POST /auth/refresh`, sonra sorğunu təkrarla. Refresh də 401 verərsə → login ekranı |
| `401` + `code: SESSION_REPLACED` | **Hesaba başqa cihazdan daxil olunub.** Refresh etmə — istifadəçini çıxar və login ekranına göndər (mesaj: "Hesabınıza başqa cihazdan daxil olundu") |
| `402` | Mağaza qəbzi təsdiqlənmədi |
| `403` | Plana daxil deyil / icazə yoxdur |
| `404` | Tapılmadı və ya hələ buraxılmayıb |
| `409` | Vəziyyət konflikti (məs. cəhd artıq bitib, sual çatmır) |
| `410` | Test vaxtı bitib — cavab qəbul olunmur, amma `finish` çağırmaq olar |
| `429` | Aylıq limit bitib |
| `503` | Mağaza (App Store / Play) əlçatan deyil — sonra yenidən cəhd et |

### Tək aktiv sessiya

Bir hesab eyni anda yalnız **bir cihazda** aktiv ola bilər. Yeni cihazda login olanda köhnə cihazın bütün sorğuları `401 SESSION_REPLACED` alır.

---

## 2. Əsas axınlar

### 2.1 Qeydiyyat

```
POST /api/v1/public/users/register         → hesab yaranır, e-poçta OTP gedir
POST /api/v1/public/users/check-otp        → VERIFIED olarsa hesab təsdiqlənir
POST /api/v1/auth/login                    → token-lər
```

> Diqqət: hesabı təsdiqləyən endpoint **`check-otp`**-dir. `verify-otp` yalnız kodu yoxlayır, hesabı təsdiqlənmiş etmir.

### 2.2 Tətbiq açılanda (login olmuş istifadəçi)

1. Access token bitibsə → `POST /auth/refresh`
2. `POST /gamification/check-in` — günlük streak və +XP (gündə ilk çağırış sayılır)
3. `POST /notifications/push-tokens` — FCM token-i qeyd et
4. `GET /users/me/tracks` — boşdursa **onboarding**: `GET /catalog/tracks` → istifadəçi seçir → `POST /users/me/tracks/{trackId}`
5. `GET /mobile/home` — ana səhifə bir sorğuda
6. `GET /entitlements/access` — plan və kilid ikonları üçün (keşlə, alışdan sonra yenilə)

### 2.3 Test həlli

```
GET  /catalog/subjects
GET  /catalog/subjects/{subjectId}/topics
GET  /catalog/topics/{topicId}/quizzes
POST /exam/attempts                       { quizId }   → suallar + expiresAt
PUT  /exam/attempts/{id}/questions/{qid}/answer   (hər cavabda)
PUT  /exam/attempts/{id}/questions/{qid}/flag     (opsional)
POST /exam/attempts/{id}/finish                   → nəticə
GET  /exam/attempts/{id}/result                   → sonradan yenidən açmaq üçün
```

Tətbiq bağlanıb açılarsa: `GET /exam/attempts/in-progress` → `GET /exam/attempts/{id}` ilə bərpa.

### 2.4 Alış (in-app purchase)

1. `GET /billing/store` — məhsullar və hər məhsulun `storeProductIds` (`APPLE` / `GOOGLE`)
2. (opsional) promo kod: `GET /billing/promo-codes/quote?code=...&productCode=...` → `storeOfferIds`
3. Mağazada (StoreKit / Play Billing) alışı tamamla
4. `POST /billing/purchases` — qəbzi backend-ə göndər
5. `GET /entitlements/access` və `GET /mobile/home` yenilə
6. Backend `200` qaytarandan sonra transaction-u mağazada **finish / acknowledge** et. `503` olarsa, transaction-u bitirmə və sonra yenidən göndər (təkrar göndərmə ikinci hüquq yaratmır).

---

## 3. Auth və qeydiyyat

Bu bölmədəki endpoint-lər (`change-password` və `set-password` xaricində) token tələb etmir.

### `POST /api/v1/public/users/register`

```json
{
  "name": "Aysel",
  "surname": "Məmmədova",
  "username": "aysel_m",
  "email": "aysel@example.com",
  "password": "Secret123!",
  "rePassword": "Secret123!",
  "profilePhotoFileId": null
}
```

Cavab `200`:

```json
{ "id": "uuid", "email": "aysel@example.com", "name": "Aysel", "verified": false, "profilePhotoFileId": null }
```

Xətalar: `400` (səhv e-poçt, şifrələr uyğun deyil), `409` (e-poçt və ya username tutulub).

### `POST /api/v1/public/users/check-otp`

Hesabı təsdiqləyir.

```json
{ "email": "aysel@example.com", "otp": "123456" }
```

Cavab: `"VERIFIED"` | `"INVALID"` | `"REJECTED"` (JSON string).
`INVALID` — kod səhvdir; `REJECTED` — cəhd limiti dolub, yeni kod istə.

### `POST /api/v1/public/users/verify-otp`

Body `check-otp` ilə eynidir. Yalnız kodu yoxlayır, hesabı təsdiqləmir.

### `POST /api/v1/public/users/resend-otp`

```json
{ "email": "aysel@example.com" }
```

### `POST /api/v1/auth/login`

`login` — e-poçt **və ya** username.

```json
{ "login": "aysel@example.com", "password": "Secret123!" }
```

Cavab `200` — `AuthenticationResponse`:

```json
{
  "accessToken": "eyJ...",
  "refreshToken": "eyJ...",
  "expiresIn": 300,
  "tokenType": "Bearer",
  "status": "ACTIVE",
  "isVerified": true
}
```

- `isVerified: false` → OTP ekranına yönləndir.
- `status: "DELETED_BY_USER"` → hesab silinib, amma bərpa oluna bilər.
- Login köhnə cihazdakı sessiyanı bağlayır (bax: [Tək aktiv sessiya](#tək-aktiv-sessiya)).

### `POST /api/v1/auth/google/mobile`

Google Sign-In SDK-dan alınan **ID token** ilə.

```json
{ "idToken": "eyJhbGciOi..." }
```

Cavab: `AuthenticationResponse`.

> Apple Sign-In hələ aktiv deyil.

### `POST /api/v1/auth/refresh`

```json
{ "refreshToken": "eyJ..." }
```

Cavab: `{ "accessToken", "refreshToken", "expiresIn", "tokenType" }` — hər iki token-i yenilə.

### `POST /api/v1/auth/logout`

Header: `Refresh-Token: <refreshToken>` (body yoxdur). Logout-dan əvvəl `DELETE /notifications/push-tokens` çağır.

### `POST /api/v1/auth/forgot-password`

```json
{ "email": "aysel@example.com" }
```

### `POST /api/v1/auth/change-password` 🔒

```json
{ "currentPassword": "...", "newPassword": "...", "confirmPassword": "..." }
```

### `POST /api/v1/auth/set-password` 🔒

Google ilə qeydiyyatdan keçmiş və şifrəsi olmayan istifadəçi üçün.

```json
{ "newPassword": "...", "confirmPassword": "..." }
```

---

## 4. Profil, istiqamətlər, cihazlar

🔒 — hamısı token tələb edir.

### `PUT /api/v1/users/update`

Null sahələr dəyişmir. Foto əvvəlcə `POST /file-storage/image/upload` ilə yüklənir, burada yalnız `fileId` göndərilir.

```json
{ "name": "Aysel", "surname": "Məmmədova", "username": "aysel_m", "profilePhotoFileId": "uuid" }
```

Limitlər: `name`/`surname` 2–50, `username` 3–30 simvol. `409` — username tutulub.

### İstiqamətlər (track-lər)

Platforma bir neçə imtahan istiqamətini əhatə edir (magistratura, bakalavr, sürücülük, dövlət qulluğu...). İstifadəçi bir neçəsinə yazıla bilər, **biri aktivdir**. Plan, statistika, reytinq, hədəf — hamısı istiqamət üzrədir.

| Metod | Yol | Təsvir |
|---|---|---|
| GET | `/api/v1/users/me/tracks` | Mənim istiqamətlərim |
| POST | `/api/v1/users/me/tracks/{trackId}` | Yazıl. İlk yazılma avtomatik aktiv olur. Təkrar çağırış heç nə dəyişmir. `404` — istiqamət yoxdur |
| PUT | `/api/v1/users/me/tracks/{trackId}/active` | Aktiv istiqaməti dəyiş. `403` — yazılmayıb |
| DELETE | `/api/v1/users/me/tracks/{trackId}` | Çıx. Alınmış hüquqlar və statistika silinmir |

`GET /users/me/tracks` cavabı:

```json
[
  { "trackId": "uuid", "code": "MAGISTRATURA", "name": "Magistratura", "active": true, "enrolledAt": "2026-09-30T10:00:00+04:00" }
]
```

### Cihazlar

| Metod | Yol | Təsvir |
|---|---|---|
| POST | `/api/v1/users/devices` | Cihazı qeyd et (login-dən sonra və tətbiq açılanda) |
| GET | `/api/v1/users/devices` | Aktiv cihazlar. Header: `X-Device-Id` (cari cihazı `current: true` ilə işarələmək üçün) |
| DELETE | `/api/v1/users/devices/{id}` | Cihazı çıxar. `429` — bu ay çox cihaz dəyişilib |

`POST` body:

```json
{ "deviceId": "stable-device-id", "platform": "IOS", "name": "iPhone 15" }
```

Cavab — `DevicesView`:

```json
{
  "limit": 2,
  "removalsLeft": 1,
  "devices": [
    { "id": "uuid", "deviceId": "stable-device-id", "platform": "IOS", "name": "iPhone 15",
      "registeredAt": "...", "lastSeenAt": "...", "current": true }
  ]
}
```

> Hazırda cihaz limiti əvəzinə **tək aktiv sessiya** qaydası işləyir; cihaz endpoint-ləri işləkdir, amma limit sorğuları bloklamır.

---

## 5. Ana səhifə və bannerlər

### `GET /api/v1/mobile/home` 🔒

Ana səhifənin hamısı bir sorğuda.

```json
{
  "track": { "trackId": "uuid", "code": "MAGISTRATURA", "name": "Magistratura" },
  "plan": { "tier": "FREE", "subjectId": null, "expiresAt": null },
  "continueCard": {
    "kind": "IN_PROGRESS",
    "attemptId": "uuid",
    "quizId": "uuid",
    "format": "TOPIC_QUIZ",
    "title": "Mövzu 3 — Variant 1",
    "subjectId": "uuid",
    "topicId": "uuid",
    "questionCount": 20,
    "answeredCount": 7,
    "expiresAt": "..."
  },
  "progress": { "totalTopics": 43, "completedTopics": 15, "answeredCount": 820, "accuracyPct": 68.4 },
  "streak": { "current": 5, "longest": 12, "activeToday": true, "nextMilestone": 7 },
  "xp": { "total": 1240, "rankLabel": "Silver II", "nextThreshold": 1500, "lastGain": 20, "lastGainAt": "..." },
  "exam": { "examDate": "2027-01-15", "daysUntilExam": 104, "targetScorePct": 80 },
  "mistakes": { "notFixed": 34, "dueReviews": 6 },
  "adsEnabled": true,
  "banners": [ /* BannerView[] */ ]
}
```

- `continueCard?` — `null` ola bilər. `kind`: `IN_PROGRESS` (yarımçıq cəhd, `attemptId` var) və ya `NEXT_TOPIC` (növbəti mövzu, `attemptId` null).
- `plan.subjectId?` — yalnız `SINGLE_SUBJECT` planda.
- `exam?` sahələri — hədəf daxil edilməyibsə null.
- `adsEnabled` — `true` olarsa reklam göstər (pulsuz plan).

### `GET /api/v1/mobile/banners?placement=HOME_TOP` 🔒

`placement`: `HOME_TOP` | `HOME_FEED` | `RESULT` | `PAYWALL`

```json
[
  { "id": "uuid", "placement": "HOME_TOP", "title": "...", "body": "...", "imageUrl": "https://...",
    "deepLink": "hazirol://store", "campaign": "autumn" }
]
```

---

## 6. Kataloq

İyerarxiya: **İstiqamət → Fənn → Mövzu → Test variantları**. Siyahılarda hər sətir `accessible` bayrağı daşıyır; kilidli olanlarda `paywall` bloku gəlir (bax: [§16](#16-paywall-bloku)). Klientin plan qaydalarını bilməsinə ehtiyac yoxdur.

| Metod | Yol | Cavab | Təsvir |
|---|---|---|---|
| GET | `/api/v1/catalog/tracks` | `TrackResponse[]` | Seçilə bilən istiqamətlər |
| GET | `/api/v1/catalog/subjects` | `SubjectResponse[]` | Cari istiqamətin fənləri |
| GET | `/api/v1/catalog/subjects/{subjectId}/topics` | `TopicResponse[]` | Fənnin mövzuları |
| GET | `/api/v1/catalog/topics/{topicId}/quizzes` | `QuizResponse[]` | Mövzunun test variantları. `403` / `404` |
| GET | `/api/v1/catalog/subjects/{subjectId}/mocks` | `QuizResponse[]` | Fənn sınaqları (taymerli) |
| GET | `/api/v1/catalog/general-mocks` | `QuizResponse[]` | Ümumi sınaqlar (imtahan simulyasiyası) |

```json
// TrackResponse / SubjectResponse
{ "id": "uuid", "code": "MAGISTRATURA", "name": "Magistratura", "ordinal": 1 }

// TopicResponse
{ "id": "uuid", "subjectId": "uuid", "name": "Törəmə", "ordinal": 3, "accessible": false, "paywall": { /* EntitlementDecision */ } }

// QuizResponse
{
  "id": "uuid",
  "format": "TOPIC_QUIZ",
  "title": "Variant 2",
  "variantOrdinal": 2,
  "ordinal": 2,
  "questionCount": 20,
  "durationMinutes": 30,
  "accessible": true,
  "paywall": null
}
```

`durationMinutes?` — null olarsa taymer yoxdur.

---

## 7. Test / sınaq həlli

Baza yol: `/api/v1/exam/attempts` 🔒

**Taymer serverdədir.** `expiresAt`-dan sonra cavab qəbul olunmur (`410`), amma `finish` çağırmaq və nəticəni görmək olar. Klientdə geri sayımı `expiresAt` əsasında göstər, vaxt bitəndə avtomatik `finish` çağır.

### `POST /api/v1/exam/attempts` — başla

```json
{ "quizId": "uuid" }
```

Cavab — `AttemptResponse`:

```json
{
  "attemptId": "uuid",
  "quizId": "uuid",
  "format": "TOPIC_QUIZ",
  "subjectId": "uuid",
  "topicId": "uuid",
  "startedAt": "...",
  "expiresAt": "...",
  "questions": [
    {
      "position": 1,
      "questionId": "uuid",
      "text": "Sual mətni",
      "imageUrl": null,
      "difficulty": "MEDIUM",
      "options": [
        { "label": "A", "text": "Variant A", "imageUrl": null },
        { "label": "B", "text": "Variant B", "imageUrl": null }
      ],
      "selectedLabel": null,
      "flagged": false
    }
  ]
}
```

- Variant sayı istiqamətdən asılı olaraq **2–5** arasıdır — sabit 4/5 fərz etmə.
- Sualda və ya variantda mətn əvəzinə/yanında şəkil (`imageUrl`) ola bilər.
- `expiresAt?` — taymersiz testlərdə null.

Xətalar: `403` plana daxil deyil, `409` sual bankında sual çatmır, `429` aylıq pulsuz limit bitib.

### Digər əməliyyatlar

| Metod | Yol | Body | Təsvir |
|---|---|---|---|
| GET | `/in-progress` | — | Yarımçıq cəhdlər (`AttemptResponse[]`) |
| GET | `/{attemptId}` | — | Yarımçıq cəhdi bərpa et (`AttemptResponse`, `selectedLabel`/`flagged` doludur) |
| PUT | `/{attemptId}/questions/{questionId}/answer` | `{ "label": "B" }` | Cavab. `label: null` və ya `""` → cavabı sil ("Atla"). `409` bitib, `410` vaxt bitib |
| PUT | `/{attemptId}/questions/{questionId}/flag` | `{ "flagged": true }` | Sonra qayıtmaq üçün işarə |
| POST | `/{attemptId}/finish` | — | Bitir → `AttemptResultResponse`. Təkrar çağırış xəta vermir |
| GET | `/{attemptId}/result` | — | Nəticə (`AttemptResultResponse`) |
| GET | `/history?quizId=&topicId=&format=&page=0&size=20` | — | Bitmiş cəhdlər, ən yenisi birinci (`AttemptSummaryResponse[]`) |

### `AttemptResultResponse`

```json
{
  "attemptId": "uuid",
  "quizId": "uuid",
  "format": "TOPIC_QUIZ",
  "correctCount": 14,
  "wrongCount": 4,
  "blankCount": 2,
  "scorePct": 70.0,
  "durationMs": 912000,
  "finishedAt": "...",
  "subjectScores": [
    { "subjectId": "uuid", "correct": 14, "total": 20, "scorePct": 70.0 }
  ],
  "items": [
    {
      "position": 1,
      "questionId": "uuid",
      "text": "...",
      "imageUrl": null,
      "options": [ { "label": "A", "text": "...", "imageUrl": null } ],
      "selectedLabel": "B",
      "correctLabel": "C",
      "outcome": "WRONG",
      "explanation": "İzah mətni",
      "explanationVisible": true,
      "paywall": null
    }
  ]
}
```

Pulsuz planda yalnız ilk 5 sualın izahı açıqdır: kilidli sualda `explanationVisible: false`, `explanation: null`, `paywall` doludur.

### `AttemptSummaryResponse` (tarixçə)

```json
{ "attemptId": "uuid", "quizId": "uuid", "format": "SUBJECT_MOCK", "subjectId": "uuid", "topicId": null,
  "correctCount": 30, "wrongCount": 8, "blankCount": 2, "scorePct": 75.0, "durationMs": 2400000, "finishedAt": "..." }
```

---

## 8. Səhvlər və təkrar

Baza yol: `/api/v1/exam` 🔒. Səhvlər bitmiş cəhdlərdən avtomatik yaranır; klient statusu əl ilə dəyişə bilməz.

| Metod | Yol | Təsvir |
|---|---|---|
| GET | `/mistakes?subjectId=&status=&page=0&size=20` | Səhv arxivi (`MistakeResponse[]`). Pulsuz planda yalnız son 50 sual |
| GET | `/mistakes/summary` | Sayğaclar və "Hamısını yenidən işlə" vəziyyəti |
| POST | `/mistakes/replay` | Düzəldilməmiş səhvlərdən taymersiz test → `AttemptResponse`. Body opsional: `{ "subjectId": "uuid" }`. `409` səhv yoxdur, `429` pulsuz limit (ayda 1) |
| POST | `/weak-topics/review` | Zəif mövzulardan test → `AttemptResponse`. Body opsional: `{ "subjectId": "uuid" }`. `403` / `409` |

Hər iki `POST` adi cəhd qaytarır — sonrası [§7](#7-test--sınaq-həlli)-dəki kimidir.

```json
// MistakeResponse
{
  "questionId": "uuid", "subjectId": "uuid", "topicId": "uuid",
  "text": "...", "imageUrl": null,
  "options": [ { "label": "A", "text": "...", "imageUrl": null } ],
  "status": "NOT_FIXED", "mistakeCount": 2,
  "lastMistakeAt": "...", "fixedAt": null, "nextReviewAt": "..."
}

// MistakeSummaryResponse
{
  "notFixed": 34, "fixed": 12, "dueNow": 6,
  "visibleLimit": 50,
  "subjects": [ { "subjectId": "uuid", "notFixed": 20, "fixed": 5 } ],
  "replayAvailable": false,
  "replayPaywall": { /* EntitlementDecision */ }
}
```

`visibleLimit?` — null olarsa limit yoxdur.

---

## 9. İrəliləyiş və statistika

Baza yol: `/api/v1/progress` 🔒. Bu endpoint-lər paywall bloku qaytarmır — kilidli alətlər birbaşa `403` ilə qayıdır.

| Metod | Yol | Plan | Təsvir |
|---|---|---|---|
| GET | `/overview` | hamı | Ümumi irəliləyiş + fənn kartları |
| GET | `/subjects/{subjectId}/topics` | hamı | Mövzu üzrə irəliləyiş (`TopicProgressView[]`). Mövzu testində ≥70% → bitmiş sayılır |
| GET | `/statistics?subjectId=&days=30` | hamı | Gün-gün statistika. Pulsuz planda son 7 günlə kəsilir (`cappedDays`) |
| GET | `/analytics` | Tam Plan | Zəiflik xəritəsi, sual başına orta vaxt, reytinq |
| GET | `/prediction` | Tam Plan | Proqnoz bal |
| GET | `/daily-plan` | Tam Plan | Gündəlik adaptiv plan |
| GET | `/exam-prep` | Tam Plan | İmtahandan əvvəlki son 14 günün cədvəli. `409` — imtahan tarixi yoxdur |
| GET | `/goal` | hamı | Hədəf |
| PUT | `/goal` | hamı | Hədəfi yaz |

```json
// GET /overview
{
  "totalTopics": 43, "completedTopics": 15, "answeredCount": 820, "accuracyPct": 68.4,
  "subjects": [
    { "subjectId": "uuid", "code": "MATH", "name": "Riyaziyyat", "totalTopics": 15, "completedTopics": 6, "answeredCount": 300, "accuracyPct": 71.2 }
  ]
}

// TopicProgressView
{
  "topicId": "uuid", "subjectId": "uuid", "name": "Törəmə", "ordinal": 3,
  "bestQuizScorePct": 85.0, "lastQuizScorePct": 70.0, "quizAttempts": 3,
  "answeredCount": 60, "accuracyPct": 74.0, "completed": true, "strength": "STRONG"
}

// GET /statistics
{
  "from": "2026-09-04", "to": "2026-10-03", "cappedDays": null,
  "answeredCount": 400, "correctCount": 290, "accuracyPct": 72.5, "timeSpentMs": 18000000,
  "attemptsByFormat": { "TOPIC_QUIZ": 12, "SUBJECT_MOCK": 2 },
  "days": [ { "day": "2026-10-03", "answeredCount": 40, "correctCount": 30, "timeSpentMs": 1800000 } ]
}

// GET /analytics
{
  "subjects": [
    { "subjectId": "uuid", "name": "Riyaziyyat", "accuracyPct": 71.2, "avgSecondsPerQuestion": 48.5, "topics": [ /* TopicProgressView[] */ ] }
  ],
  "ranking": { "averageScorePct": 72.0, "percentile": 83.5, "comparedUsers": 1240 }
}

// GET /prediction
{
  "predictedPct": 74.0, "predictedCorrect": 44.4, "totalQuestions": 60,
  "confidence": "MEDIUM", "targetScorePct": 80, "gapPct": 6.0,
  "subjects": [ { "subjectId": "uuid", "questionsInExam": 20, "answeredInWindow": 150, "accuracyPct": 70.0, "expectedCorrect": 14.0 } ],
  "recommendations": [ { "topicId": "uuid", "subjectId": "uuid", "name": "Törəmə", "currentPct": 55.0, "recommendedTests": 3 } ],
  "remainingTests": 9, "remainingQuestions": 180
}

// GET /daily-plan
{
  "day": "2026-10-03",
  "items": [
    { "type": "WEAK_TOPIC_QUIZ", "quizId": "uuid", "subjectId": "uuid", "topicId": "uuid", "title": "Törəmə — Variant 3", "count": null, "done": false },
    { "type": "REVIEW_DUE", "quizId": null, "subjectId": null, "topicId": null, "title": "Səhv təkrarı", "count": 6, "done": false }
  ]
}

// GET /exam-prep
{ "examDate": "2027-01-15", "daysLeft": 104, "active": false, "startsOn": "2027-01-01",
  "days": [ { "day": "2027-01-01", "items": [ /* PlanItemView[] */ ] } ] }

// GET /goal, PUT /goal cavabı
{ "targetScorePct": 80, "examDate": "2027-01-15", "daysUntilExam": 104 }
```

`PUT /goal` body (boş/null sahə həmin dəyəri silir; `targetScorePct` 1–100):

```json
{ "targetScorePct": 80, "examDate": "2027-01-15" }
```

---

## 10. Yadda saxlanılanlar və qeydlər

Baza yol: `/api/v1/content` 🔒. `type`: `QUESTION` | `TOPIC_QUIZ` | `MOCK`.

| Metod | Yol | Təsvir |
|---|---|---|
| POST | `/saved` | Yadda saxla: `{ "type": "QUESTION", "targetId": "uuid" }`. Artıq varsa heç nə etmir |
| DELETE | `/saved/{type}/{targetId}` | Çıxar |
| GET | `/saved?type=QUESTION&page=0&size=20` | Siyahı, ən son birinci |
| GET | `/saved/ids?type=QUESTION` | Yalnız id-lər (`uuid[]`) — siyahılarda ulduz ikonu üçün |
| GET | `/topics/{topicId}/note` | Mövzu qeydi: `{ "text": "..." }` (yoxdursa `""`) |
| PUT | `/topics/{topicId}/note` | `{ "text": "..." }`. Boş mətn qeydi silir |

```json
// SavedItemResponse
{
  "type": "QUESTION",
  "targetId": "uuid",
  "savedAt": "...",
  "subjectId": "uuid",
  "topicId": "uuid",
  "title": "Sual mətni və ya test adı",
  "format": null,
  "options": [ { "label": "A", "text": "..." } ],
  "correctLabel": "C",
  "explanation": "...",
  "paywall": null
}
```

Sualda düzgün cavab və izah yalnız plan icazə verirsə gəlir; əks halda `correctLabel`/`explanation` null, `paywall` dolu.

---

## 11. Plan, store, alış, promo kod

### `GET /api/v1/entitlements/access` 🔒

Cari istiqamət üzrə plan və pulsuz limitlər. Kilid ikonları və plan nişanı bununla çəkilir.

```json
{
  "trackId": "uuid",
  "tier": "SINGLE_SUBJECT",
  "planSubjectId": "uuid",
  "planExpiresAt": "2026-11-03T10:00:00+04:00",
  "ownsAllGeneralMocks": false,
  "subjectMockCredits": 3,
  "generalMockCredits": 0,
  "ownedTopicQuizSets": ["topic-uuid"],
  "usages": [
    { "limitType": "SUBJECT_MOCK_ATTEMPT", "periodKey": "2026-10", "used": 1, "allowance": 2, "remaining": 1 }
  ]
}
```

Baza yol aşağıdakılar üçün: `/api/v1/billing` 🔒

| Metod | Yol | Təsvir |
|---|---|---|
| GET | `/store` | Store: abunəliklər, sınaqlar, paketlər |
| POST | `/purchases` | Mağaza alışını təsdiqlə |
| GET | `/purchases` | Aldıqlarım (ömürlük + kreditlər) |
| GET | `/payments?page=0&size=20` | Ödəniş tarixçəsi |
| GET | `/subscription` | Abunəliyim. **Abunəlik yoxdursa `204` (body-siz)** |
| POST | `/subscription/cancel` | Abunəliyi ləğv et |
| PUT | `/subscription/subject` | Tək fənn planında fənni dəyiş (ayda 1). `429` |
| POST | `/promo-codes/redeem` | Promo kodu tətbiq et |
| GET | `/promo-codes/quote?code=X&productCode=FULL_YEARLY` | Kodun bu məhsula təsiri (heç nə yazmır) |
| GET | `/promo-codes/mine` | Promo kodlarım |
| GET | `/referral` | Dəvət kodu və sayğaclar |

### `GET /billing/store`

```json
{
  "trackId": "uuid",
  "currency": "AZN",
  "subscriptions": [
    {
      "code": "FULL_YEARLY", "tier": "FULL", "period": "YEARLY",
      "price": 99.99, "monthlyEquivalent": 8.33, "savingPct": 40,
      "bestValue": true, "current": false,
      "storeProductIds": { "APPLE": "az.hazirol.full.yearly", "GOOGLE": "full_yearly" }
    }
  ],
  "mocks": [
    {
      "code": "SUBJECT_MOCK_PACK_5", "price": 9.99, "units": 5, "unitPrice": 2.0, "savingPct": 20,
      "includedInPlan": false,
      "storeProductIds": { "APPLE": "...", "GOOGLE": "..." }
    }
  ],
  "packages": [ /* ItemOffer[] — eyni format */ ],
  "bundle": { "subjects": 3, "allSingleSubjects": 29.97, "fullPlan": 19.99, "monthlySaving": 9.98, "savingPct": 33 },
  "activeDiscount": { "code": "WELCOME20", "discountPct": 20, "endsAt": "..." }
}
```

- `includedInPlan: true` olan məhsul artıq plana daxildir — **satın alma düyməsini göstərmə**.
- `bundle?`, `activeDiscount?` null ola bilər. `bundle.threeSingleSubjects` köhnəlib, istifadə etmə.

### `POST /billing/purchases`

```json
{
  "store": "APPLE",
  "productId": "az.hazirol.full.yearly",
  "token": "2000000123456789",
  "subjectId": null,
  "topicId": null,
  "promoCode": null
}
```

| Sahə | Təsvir |
|---|---|
| `store` | `APPLE` və ya `GOOGLE` |
| `productId` | Mağazadakı məhsul id-si (`storeProductIds`-dən) |
| `token` | **Apple:** StoreKit 2 `transaction.id`. **Google:** `purchaseToken` |
| `subjectId` | `SINGLE_SUBJECT_*` planlarında **məcburidir** (cari istiqamətin fənni olmalıdır) |
| `topicId` | `TOPIC_QUIZ_SET` alışında məcburidir |
| `promoCode` | Endirim kodu ilə alınıbsa |

Alış cari istiqamətə (`X-Track-Id` və ya aktiv istiqamət) yazılır.

Cavab `200` — `PurchaseResultView`:

```json
{
  "paymentId": "uuid", "productCode": "FULL_YEARLY", "type": "SUBSCRIPTION_INITIAL",
  "alreadyProcessed": false, "accessUntil": "2027-10-03T10:00:00+04:00",
  "promoCode": null, "discountPct": null
}
```

`alreadyProcessed: true` — bu qəbz əvvəl emal olunub (ikinci hüquq yaranmır, xəta deyil).
Xətalar: `400` səhv məlumat, `402` qəbz təsdiqlənmədi, `503` mağaza əlçatan deyil — sonra yenidən göndər.

### `GET /billing/purchases` — aldıqlarım

```json
{
  "items": [ { "type": "LIFETIME_TOPIC_QUIZ_SET", "topicId": "uuid", "remainingCredits": null, "acquiredAt": "..." } ],
  "subjectMockCredits": 3,
  "generalMockCredits": 0,
  "ownsAllGeneralMocks": false
}
```

### `GET /billing/payments`

```json
[
  { "paymentId": "uuid", "productCode": "FULL_MONTHLY", "type": "SUBSCRIPTION_RENEWAL", "status": "COMPLETED",
    "store": "GOOGLE", "amount": 9.99, "currency": "AZN", "promoCode": null, "discountPct": null, "purchasedAt": "..." }
]
```

### `GET /billing/subscription`

```json
{
  "subscriptionId": "uuid",
  "trackId": "uuid",
  "productCode": "SINGLE_SUBJECT_MONTHLY",
  "tier": "SINGLE_SUBJECT",
  "period": "MONTHLY",
  "subjectId": "uuid",
  "store": "APPLE",
  "status": "ACTIVE",
  "autoRenew": true,
  "renewsAt": "...",
  "accessUntil": "...",
  "paidPeriods": 3,
  "pendingProductCode": null,
  "manageUrl": "https://apps.apple.com/account/subscriptions",
  "subjectChange": { "allowed": true, "reason": null, "offers": [], "cap": null, "usage": { /* LimitUsage */ }, "credit": null },
  "changeOptions": [
    { "target": "FULL_MONTHLY", "timing": "IMMEDIATE", "effectiveAt": "...", "credit": 3.50, "creditDays": 10 }
  ]
}
```

- `pendingProductCode?` — dövr sonunda keçid planlaşdırılıbsa.
- `subjectChange` — fənn dəyişmək mümkündürmü (`allowed`).
- `changeOptions[].timing`: `IMMEDIATE` | `AT_PERIOD_END` | `NOT_ALLOWED`. Plan dəyişməsi mağazanın öz upgrade/downgrade mexanizmi ilə edilir.

### `POST /billing/subscription/cancel`

```json
{
  "canceled": false,
  "requiresStoreAction": true,
  "manageUrl": "https://apps.apple.com/account/subscriptions",
  "accessUntil": "...",
  "retentionOffers": [
    { "type": "DISCOUNT", "product": "FULL_MONTHLY", "promoCode": "STAY30", "discountPct": 30, "expiresAt": "..." },
    { "type": "DOWNGRADE", "product": "SINGLE_SUBJECT_MONTHLY", "promoCode": null, "discountPct": null, "expiresAt": null }
  ]
}
```

- Ləğvdən əvvəl `retentionOffers` göstər (saxlama təklifləri).
- **Apple-da ləğvi backend edə bilmir**: `requiresStoreAction: true` olarsa `manageUrl`-i aç.
- Giriş `accessUntil`-ə qədər davam edir.

### `PUT /billing/subscription/subject`

```json
{ "subjectId": "uuid" }
```

Cavab: `SubscriptionView`. Köhnə fənnin statistikası silinmir.

### Promo kodlar

`POST /promo-codes/redeem` — `{ "code": "WELCOME20" }` → `RedemptionView`. Trial (`FREE_TRIAL`) dərhal Tam Plan açır; endirim isə növbəti uyğun alışda işləyir. `400` — keçərsiz (səbəb `message`-də).

```json
// RedemptionView
{ "code": "WELCOME20", "type": "WELCOME_DISCOUNT", "scope": "ANY_SUBSCRIPTION", "status": "ACTIVE",
  "discountPct": 20, "trialDays": null, "redeemedAt": "...", "effectEndsAt": "...", "daysLeft": 5 }
```

`GET /promo-codes/quote?code=WELCOME20&productCode=FULL_YEARLY`:

```json
{
  "code": "WELCOME20", "productCode": "FULL_YEARLY",
  "valid": true, "rejection": null,
  "price": 99.99, "discountPct": 20, "finalPrice": 79.99,
  "storeOfferIds": { "APPLE": "welcome20_offer", "GOOGLE": "welcome20" }
}
```

`storeOfferIds` — mağazada endirimli alışı açmaq üçün (Apple promotional offer / Google offer id). `valid: false` olarsa səbəb `rejection`-dadır.

`GET /promo-codes/mine` → `{ "active": RedemptionView[], "old": RedemptionView[] }`

`GET /referral` → `{ "code": "AYSEL7K2", "rewardDays": 7, "invited": 4, "rewarded": 2 }`

---

## 12. Gamification

Baza yol: `/api/v1/gamification` 🔒. XP-ni artıran endpoint yoxdur — XP yalnız bitmiş testlərdən və gündəlik girişdən gəlir.

| Metod | Yol | Təsvir |
|---|---|---|
| GET | `/profile` | XP, rank, streak |
| POST | `/check-in` | Tətbiq açılanda. Günün ilk çağırışı streak-i davam etdirir, +5 XP; 3/7/16/30 günlük mərhələlərdə əlavə XP |
| GET | `/xp-history?page=0&size=30` | XP tarixçəsi |
| GET | `/leaderboard/daily` | Bugünkü reytinq |
| GET | `/leaderboard/weekly` | Bu həftə (bazar ertəsindən) |
| GET | `/leaderboard/monthly` | Bu ay |
| GET | `/leaderboard/yearly` | Bu il |
| GET | `/leaderboard/all-time` | Bütün dövr |

```json
// ProfileView
{
  "userId": "uuid", "totalXp": 1240,
  "rankTier": "SILVER", "rankDivision": 2, "rankLabel": "Silver II", "nextThreshold": 1500,
  "currentStreak": 5, "longestStreak": 12, "activeToday": true, "lastActiveDay": "2026-10-03",
  "nextMilestone": 7, "lastXpGain": 20, "lastXpGainAt": "..."
}

// POST /check-in
{ "firstToday": true, "xpGained": 5, "profile": { /* ProfileView */ } }

// XpEntryView
{ "reason": "TOPIC_QUIZ_COMPLETED", "amount": 20, "occurredAt": "..." }

// LeaderboardView
{
  "period": "WEEKLY",
  "since": "2026-09-28T00:00:00+04:00",
  "entries": [
    { "position": 1, "userId": "uuid", "displayName": "Aysel M.", "photoFileId": "uuid", "xp": 860, "rankLabel": "Gold I" }
  ],
  "me": { "eligible": true, "position": 14, "xp": 240 }
}
```

`nextThreshold?` / `nextMilestone?` — son mərhələdə null. `me.position?` — XP qazanılmayıbsa null. Profil şəkli: `photoFileId` → `GET /file-storage/{fileId}/url`.

### Açıq oyunçu profili — hələ yoxdur, lazımdır

Reytinqdə bir oyunçuya basanda açılan profil üçün. İndiki `LeaderboardView.entries[]` yalnız `position`, `userId`, `displayName`, `photoFileId`, `xp`, `rankLabel` verir. Bu, seçilmiş dövrün yeri və XP-sidir. Aşağıdakılar **başqa oyunçu** üçün heç bir endpoint-dən gəlmir. Öz hesab üçün streak və statistika `/gamification/profile` + `/progress/*` ilə dolur; nailiyyət siyahısını klient özü hesablayır, mükafat siyahısı isə ümumiyyətlə yoxdur.

Təklif: `GET /api/v1/gamification/users/{userId}/profile` 🔒

`userId` reytinq sətrindəki UUID-dir. Cavab seçilmiş istiqamətə (`X-Track-Id`) görə olmalıdır.

```json
{
  "userId": "uuid",
  "displayName": "omarbabaiev",
  "photoFileId": "uuid",
  "rankTier": "DIAMOND",
  "rankDivision": 1,
  "rankLabel": "Diamond",
  "totalXp": 1000061,
  "currentStreak": 7,
  "longestStreak": 12,
  "places": [
    { "period": "DAILY", "position": 3, "xp": 40 },
    { "period": "WEEKLY", "position": 2, "xp": 210 },
    { "period": "MONTHLY", "position": 1, "xp": 900 },
    { "period": "YEARLY", "position": 1, "xp": 1000061 },
    { "period": "ALL_TIME", "position": 1, "xp": 1000061 }
  ],
  "stats": {
    "testsCompleted": 12,
    "averageScore": 78,
    "completedTopics": 4,
    "questionsThisWeek": 40
  },
  "achievements": {
    "unlocked": 2,
    "total": 6,
    "items": [
      {
        "id": "first_test",
        "title": "İlk test",
        "xpReward": 0,
        "unlocked": true,
        "progressCurrent": 1,
        "progressTarget": 1,
        "unlockedAt": "2026-10-01T12:00:00+04:00"
      }
    ]
  },
  "rewards": [
    {
      "id": "streak_7",
      "title": "7 gün",
      "xp": 10,
      "claimed": false,
      "claimedAt": null
    }
  ]
}
```

| Sahə | Niyə |
|---|---|
| `places[]` | Başlıqda `#1 Ümumi` kimi yer. İndi yalnız açıq olan reytinq tabının yeri var; digər dövrlər gəlmir. |
| `currentStreak`, `longestStreak` | Statistika tabı. Başqa oyunçuda yoxdur. |
| `stats` | Test sayı, orta nəticə, mövzu, həftəlik sual. Başqa oyunçuda yoxdur. |
| `achievements` | Katalog + kimdə açıldığı. İndi klientdə 6 statik rozet var və yalnız öz irəliləyişindən hesablanır. |
| `rewards` | Mükafatlar tabı. Heç bir endpoint yoxdur. |

`photoFileId` və `rankLabel` artıq reytinq sətrində var; profil cavabında təkrar gəlsə, vərəq bir sorğu ilə dolur.

---

## 13. Bildirişlər

Baza yol: `/api/v1/notifications` 🔒. Push FCM ilə göndərilir (iOS-da da FCM token).

| Metod | Yol | Təsvir |
|---|---|---|
| POST | `/push-tokens` | `{ "token": "fcm-token", "platform": "ANDROID", "locale": "az" }` — tətbiq açılanda və token yenilənəndə |
| DELETE | `/push-tokens?token=fcm-token` | Logout-da |
| GET | `/preferences` | `{ "streak": true, "study": true, "offers": false }` |
| PUT | `/preferences` | Eyni format; null sahə dəyişmir. Cavab: yenilənmiş seçimlər |
| GET | `?page=0&size=20` | Bildiriş tarixçəsi (inbox) |

```json
// InboxItemView
{ "id": "uuid", "title": "Streak-in təhlükədədir!", "body": "...", "data": { "screen": "HOME", "campaign": "STREAK_RISK" }, "sentAt": "..." }
```

### Push `data` — ekran yönləndirməsi

Push-un `data` hissəsindəki `screen` açarı bildirişə toxunanda hansı ekranın açılacağını göstərir:

| `screen` | Əlavə açarlar | Açılan ekran |
|---|---|---|
| `HOME` | — | Ana səhifə |
| `PROFILE` | — | Profil (XP / rank / streak) |
| `TOPIC` | `topicId` | Mövzu ekranı |
| `STATISTICS` | — | Statistika |
| `STORE` | `promoCode` (opsional) | Store; `promoCode` varsa avtomatik tətbiq et |
| `SUBSCRIPTION` | — | Abunəliyim |

Hər push-da həmçinin `campaign` açarı olur (analitika üçün).

---

## 14. Dəstək, FAQ, hüquqi səhifələr

| Metod | Yol | Token | Təsvir |
|---|---|---|---|
| GET | `/api/v1/public/support/faqs?category=PAYMENT` | yox | FAQ; `category` verilməsə hamısı |
| GET | `/api/v1/public/support/legal/{type}` | yox | `type`: `TERMS` \| `PRIVACY`. `404` — dərc edilməyib |
| POST | `/api/v1/support/public/contact-us` | yox | Açıq əlaqə forması (girişsiz). Token göndərilsə mesaj hesaba bağlanır |
| POST | `/api/v1/support/messages` | 🔒 | Tətbiq daxilindən dəstəyə yaz — yalnız ödənişli planlarda (`403` pulsuzda) |
| GET | `/api/v1/support/messages` | 🔒 | Mənim mesajlarım (cavablarla) |

```json
// FaqView
{ "id": "uuid", "category": "PAYMENT", "question": "...", "answer": "...", "ordinal": 1, "published": true }

// LegalPageView
{ "type": "PRIVACY", "revision": 3, "title": "Məxfilik siyasəti", "content": "...", "publishedAt": "..." }
```

`contact-us` body (`name`, `email` məcburidir; `message` max 5000, `subject` max 200):

```json
{ "name": "Aysel", "email": "aysel@example.com", "subject": "Ödəniş", "message": "..." }
```

`support/messages` body — ad və poçt hesabdan götürülür:

```json
{ "subject": "Ödəniş", "message": "..." }
```

Cavab hər ikisində: `{ "id": "uuid" }`

```json
// ContactMessageView
{
  "id": "uuid", "userId": "uuid", "name": "Aysel", "email": "aysel@example.com",
  "subject": "Ödəniş", "message": "...", "priority": true, "status": "ANSWERED",
  "receivedAt": "...", "dueAt": "...", "answer": "Cavab mətni", "answeredAt": "..."
}
```

---

## 15. Fayl yükləmə

Baza yol: `/api/v1/file-storage` 🔒. Yükləmə `multipart/form-data`, sahə adı `file`.

| Metod | Yol | Təsvir |
|---|---|---|
| POST | `/image/upload` | Şəkil: jpeg, png, webp, svg |
| GET | `/{fileId}/url` | Müvəqqəti birbaşa link (presigned) → `{ "fileId": "uuid", "url": "https://..." }` |
| GET | `/{fileId}/download` | Faylı backend üzərindən yüklə |
| DELETE | `/{fileId}` | Sil (`204`) |

Yükləmə cavabı `201`:

```json
{ "fileId": "uuid", "fileName": "avatar.jpg", "filePath": "...", "fileSize": 120034, "fileType": "image/jpeg" }
```

Profil şəkli axını: `POST /file-storage/image/upload` → `fileId` → `PUT /users/update { "profilePhotoFileId": fileId }`.

> Presigned URL müvəqqətidir — onu uzun müddət keşləmə, `fileId`-ni saxla.

---

## 16. Paywall bloku

Kilidli kontentdə (`TopicResponse.paywall`, `QuizResponse.paywall`, `ResultItemResponse.paywall`, `MistakeSummaryResponse.replayPaywall` və s.) gələn ortaq model:

```json
{
  "allowed": false,
  "reason": "TOPIC_LOCKED",
  "offers": [
    { "code": "FULL_MONTHLY", "price": 9.99, "currency": "AZN", "primary": true },
    { "code": "SINGLE_SUBJECT_MONTHLY", "price": 4.99, "currency": "AZN", "primary": false }
  ],
  "cap": null,
  "usage": { "limitType": "SUBJECT_MOCK_ATTEMPT", "periodKey": "2026-10", "used": 2, "allowance": 2, "remaining": 0 }
}
```

- `reason` — niyə kilidlidir (bax: `DenyReason`). Paywall ekranının mətnini buna görə seç.
- `offers` — kilidi açan məhsullar; `primary: true` olanı əsas düymə kimi göstər. Alış üçün store id-ləri `GET /billing/store`-dan götür.
- `usage?` — limitli əməliyyatlarda qalan həcm (məs. "Bu ay 0/2 qaldı").
- `cap?` — icazə məhdud həcmdədirsə (məs. izah limiti).

---

## 17. Enum-lar

| Enum | Dəyərlər |
|---|---|
| `PlanTier` | `FREE`, `SINGLE_SUBJECT`, `FULL` |
| `QuizFormat` | `TOPIC_QUIZ`, `SUBJECT_MOCK`, `GENERAL_MOCK`, `MISTAKE_REVIEW`, `WEAK_TOPIC_REVIEW` |
| `Difficulty` | `EASY`, `MEDIUM`, `HARD` |
| `AnswerOutcome` | `CORRECT`, `WRONG`, `BLANK` |
| `MistakeStatus` | `NOT_FIXED`, `FIXED` |
| `SavedItemType` | `QUESTION`, `TOPIC_QUIZ`, `MOCK` |
| `TopicStrength` | `NOT_STARTED`, `WEAK`, `MEDIUM`, `STRONG` |
| `PredictionConfidence` | `INSUFFICIENT_DATA`, `LOW`, `MEDIUM`, `HIGH` |
| `PlanItemType` | `REVIEW_DUE`, `WEAK_TOPIC_QUIZ`, `NEXT_TOPIC_QUIZ`, `SUBJECT_MOCK`, `GENERAL_MOCK`, `MISTAKE_REPLAY` |
| `DenyReason` | `TOPIC_LOCKED`, `QUIZ_VARIANT_LOCKED`, `SUBJECT_NOT_IN_PLAN`, `GENERAL_MOCK_NOT_IN_PLAN`, `MONTHLY_LIMIT_REACHED`, `DEMO_ALREADY_USED`, `EXPLANATION_LIMIT_REACHED`, `FULL_PLAN_ONLY`, `PAID_PLAN_ONLY`, `NO_CREDITS_LEFT`, `NOT_A_SINGLE_SUBJECT_PLAN` |
| `LimitType` | `SUBJECT_MOCK_ATTEMPT`, `GENERAL_MOCK_DEMO`, `MISTAKE_REPLAY`, `PLAN_SUBJECT_CHANGE` |
| `ProductCode` | `SINGLE_SUBJECT_MONTHLY`, `SINGLE_SUBJECT_YEARLY`, `FULL_MONTHLY`, `FULL_YEARLY`, `SUBJECT_MOCK_SINGLE`, `SUBJECT_MOCK_PACK_5`, `SUBJECT_MOCK_PACK_10`, `GENERAL_MOCK_SINGLE`, `GENERAL_MOCK_PACK_3`, `GENERAL_MOCK_ALL_15`, `TOPIC_QUIZ_SET` |
| `BillingPeriod` | `MONTHLY`, `YEARLY` |
| `Store` | `APPLE`, `GOOGLE`, `INTERNAL` (sonuncu admin tərəfindən verilən hüquqlar üçündür) |
| `SubscriptionStatus` | `ACTIVE`, `CANCELED`, `EXPIRED`, `REPLACED`, `REFUNDED` |
| `PaymentType` | `SUBSCRIPTION_INITIAL`, `SUBSCRIPTION_RENEWAL`, `ONE_TIME` |
| `PaymentStatus` | `COMPLETED`, `REFUNDED` |
| `GrantType` | `SUBSCRIPTION_FULL`, `SUBSCRIPTION_SINGLE_SUBJECT`, `LIFETIME_ALL_GENERAL_MOCKS`, `LIFETIME_TOPIC_QUIZ_SET`, `CONSUMABLE_SUBJECT_MOCK`, `CONSUMABLE_GENERAL_MOCK` |
| `PlanChangeTiming` | `IMMEDIATE`, `AT_PERIOD_END`, `NOT_ALLOWED` |
| `PromoType` | `WELCOME_DISCOUNT`, `FREE_TRIAL`, `SEASONAL_DISCOUNT`, `YEARLY_DISCOUNT`, `MOCK_PACK_DISCOUNT`, `PARTNER`, `REFERRAL`, `PERSONAL` |
| `PromoScope` | `ANY_SUBSCRIPTION`, `YEARLY_SUBSCRIPTION`, `MONTHLY_SUBSCRIPTION`, `ONE_TIME`, `ANY` |
| `PromoRejection` | `NOT_FOUND`, `INACTIVE`, `NOT_STARTED`, `EXPIRED`, `LIMIT_REACHED`, `ALREADY_USED`, `NEW_USERS_ONLY`, `FIRST_PURCHASE_ONLY`, `OWN_CODE`, `ALREADY_REFERRED`, `NOT_APPLICABLE` |
| `RedemptionStatus` | `ACTIVE`, `USED`, `EXPIRED` |
| `RankTier` | `BRONZE`, `SILVER`, `GOLD`, `PLATINUM`, `DIAMOND` |
| `XpReason` | `TOPIC_QUIZ_COMPLETED`, `TOPIC_QUIZ_PERFECT`, `SUBJECT_MOCK_COMPLETED`, `SUBJECT_MOCK_HIGH_SCORE`, `GENERAL_MOCK_COMPLETED`, `MISTAKE_CORRECTED`, `DAILY_STREAK`, `STREAK_MILESTONE`, `ADMIN_ADJUSTMENT` |
| `LeaderboardPeriod` | `DAILY`, `WEEKLY`, `MONTHLY`, `YEARLY`, `ALL_TIME` |
| `DevicePlatform` | `IOS`, `ANDROID` |
| `BannerPlacement` | `HOME_TOP`, `HOME_FEED`, `RESULT`, `PAYWALL` |
| `FaqCategory` | `GENERAL`, `SUBSCRIPTION`, `PAYMENT`, `EXAM`, `ACCOUNT` |
| `LegalPageType` | `TERMS`, `PRIVACY` |
| `ContactStatus` | `NEW`, `ANSWERED`, `CLOSED` |
| `VerificationResult` | `VERIFIED`, `INVALID`, `REJECTED` |
| `RowStatus` (login `status`) | `ACTIVE`, `DELETED_BY_SYSTEM`, `DELETED_BY_USER` |

> Yeni enum dəyərləri əlavə oluna bilər — klientdə naməlum dəyər gələndə çökmə, default davranış göstər.
