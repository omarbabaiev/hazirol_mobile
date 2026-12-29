# Hazırol Mobile — API boşluqları və mock qalanlar

**Tarix:** 2026-11-11  
**Auditoriya:** Backend  
**Məqsəd:** Appdə hələ client-side / mock qalan datanı API ilə əvəz etmək.  
**İstinad:** Mobil kontrakt üçün `MOBILE_API.md` + Swagger (`https://api.hazirol.az/swagger-ui.html`). Fərq olarsa Swagger doğrudur; bu sənəd **backend-ə edilməli əlavələri** toplayır (`MOBILE_API.md` dəyişdirilmir).

Skeleton loader-lər (payments, mistakes, notifications, mock exam loading) **mock deyil** — bu sənədə daxil deyil.

**Backend iş sırası (tövsiyə):**  
**3.L** access/progress/kontent uyğunluğu → **3.M** səhv sual detalı + məqsədli replay → **3.N** DİM ümumi sınaq/esse kontraktı → **3.O** plan endpointlərinin snapshot uyğunluğu → **3.B** leaderboard `displayName` = ad+soyad → **3.A** public profil → **3.Q** hibrid avatar saxlanması → **3.D** `progressPct` → **3.E** achievements/rewards → **3.F** Apple auth → **3.G** banner kontrakt → **3.H** flag davranışı → **3.I** home `overallPreparationPercent` / prep catalog.

---

## 1. Appdə hələ mock / client-side qalanlar

### 1.1 Leaderboard siyahısı — ad/soyad vs username (**P0**)

**Problem:** Leaderboard podium / list / sticky “mənim yerim” UI `Entry.displayName` göstərir. Əgər backend bura **username** (Keycloak `preferred_username`) yazırsa, board-da account handle görünür — mobile **ad + soyad** istəyir.

**Mobile workaround (yalnız öz sətir):**  
`LeaderboardController` öz user üçün JWT `given_name` + `family_name` (və ya `name`) ilə label override edir. Digər user-lər üçün hələ yalnız API `displayName` var — **backend düzəlişi lazımdır** (3.B).

| Sahə | Gözləntilən | Qadağan |
|------|-------------|---------|
| `displayName` | `"Aynur Məmmədova"` (`name` + `surname`) | username / `@handle` / email local-part |
| `name` | `"Aynur"` | — |
| `surname` | `"Məmmədova"` | — |
| `username` | `"aynur_m"` (ayrıca; list title-da **yox**) | — |

Mövcud leaderboard `Entry` (`LeaderboardView.entries`):

- var: `position`, `userId`, `displayName`, `photoFileId`, `xp`, `rankLabel`
- yox: `username`, `name`, `surname`, `rankTier`, `rankDivision`, `nextThreshold`

### 1.2 Leaderboard → başqa istifadəçi profili (prioritet)

Fayl: `lib/modules/leaderboard/leaderboard_public_mock.dart`

| Sahə | İndi necə | Lazım olan |
|------|-----------|------------|
| `username` (`@handle`) | `displayName`-dən slug | API-dən real `username` |
| `rankTier` / `rankDivision` | `rankLabel` parse və ya lokal `XpLevel` | API: `rankTier`, `rankDivision`, `rankLabel` |
| `nextThreshold` / progress | lokal XP ladder (`XpLevel`) | API: `nextThreshold` (öz `ProfileView` kimi) |
| `name` / `surname` | yalnız `displayName` | ayrıca `name`, `surname` (AppBar üçün) |
| `places[]` / streak / stats | yox / mock | 3.A |
| `achievements` / `rewards` | lokal / yox | 3.A + 3.E |

### 1.3 Nailiyyətlər və mükafatlar

`AchievementCatalog` — tam client-side katalog + unlock qaydaları (`UserProgressService`). Rewards tabı üçün endpoint ümumiyyətlə yoxdur. Backend API gələnə qədər mock qalır (3.E).

### 1.4 Onboarding prep kataloqu

`PrepCatalog` (`prep_profile_models.dart`) — exam types / subjects / topics / levels / minutes lokal static. Catalog / track API ilə uyğunsuzluq riski var (3.J).

### 1.5 Rank XP ladder

`XpLevel.bands` — client-side. Öz profil üçün `GET /gamification/profile` → `nextThreshold` gəlir; **başqa user** üçün hələ lokal hesablama (3.A ilə həll).

### 1.6 Fənn / mövzu / quiz — play düyməsi progress ring

UI: `SubjectsProgressPlayButton` — sağ yuxarı play + border circular progress.

| Tile | Progress | Tam (yaşıl + check) |
|------|----------|---------------------|
| Fənn (`SubjectListCard`) | `subject.percent` | `percent ≥ 100` və ya bütün mövzular bitib |
| Mövzu (`TopicListTile`) | `topic.percent` | `topic.completed` və ya `percent ≥ 100` |
| Quiz (`QuizExpandTile`) | `quiz.percent` | `status == completed` (≥70% threshold) və ya `percent ≥ 100` |

Fənn percent indi necə doldurulur (prioritet):

1. API `SubjectProgressView.progressPct` (gələndə)
2. Mövzu/quiz progress yüklənibsə → mövzuların orta `%`
3. Yoxdursa `GET /progress/overview` subject `completedTopics / totalTopics`
4. Overview + topic progress hələ gəlməyibsə → **client mock** (`SubjectsVisuals.mockListProgressPct`)

Mövzu/quiz ring mövcud progress sahələrindən gəlir (`TopicProgressView.bestQuizScorePct` / `completed`, quiz attempt %). Əlavə field lazım deyil; fənn list üçün hələ `progressPct` boşluğu var (3.D).

### 1.7 Home — CTA vs ümumi hazırlıq ziddiyyəti

**Problem:** CTA `continueCard` (məs. 90/90 sual) göstərir; ümumi bar client-də `completedTopics/totalTopics`-dən % hesab edir → eyni ekranda “90/90” vs “0%” ola bilir.

`GET /mobile/home` artıq `continueCard` + `progress` verir, amma rəsmi `overallPreparationPercent` yoxdur (3.I).

### 1.8 Apple Sign-In

Login-də Apple düyməsi var (`onPressed: null`). `MOBILE_API.md`: “Apple Sign-In hələ aktiv deyil”. Google: `POST /auth/google/mobile` var; Apple endpoint yoxdur (3.F).

### 1.9 Banner deepLink

`GET /mobile/banners` / home `banners[]` → `deepLink`. Mobile in-app path map edir; `http(s)` yalnız clipboard-a kopyalanır. `linkType` / URL whitelist sənədləşməyib (3.G).

### 1.10 Exam flag — səhv udulur (mobile + API davranış)

`PUT /exam/attempts/{id}/questions/{qid}/flag` — mobile fail-i `.catchError` ilə udur (UI flagged, server yox). Backend-dən stabil idempotent 2xx + aydın 4xx/5xx lazımdır (3.H).

### 1.11 CMS / content keyfiyyəti

Placeholder başlıqlar (sınaq, bildiriş, track) production list-ə düşür. Draft/test content publish olunmamalı; title/body validation (3.K).

---

## 2. Mövcud API (artıq wired, mock deyil)

| Endpoint | Qeyd |
|----------|------|
| `GET /api/v1/gamification/profile` | Öz `ProfileView` (XP, rank, streak, `nextThreshold`, `lastXpGain`…) |
| `GET /api/v1/gamification/leaderboard/{daily,weekly,monthly,yearly,all-time}` | Leaderboard siyahısı |
| `GET /api/v1/mobile/home` | Ana səhifə bundle (`continueCard`, `progress`, `xp`, `banners`…) |
| `GET /api/v1/progress/overview` | Ümumi + fənn kartları (`progressPct` hələ yox — 3.D) |
| `POST /api/v1/auth/google/mobile` | Google ID token |
| Catalog / exam / billing / support / file-storage | Normal remote flow |

---

## 3. Əlavə edilməli API

### 3.A Public user profile — **P0**

```http
GET /api/v1/gamification/users/{userId}/public
Authorization: Bearer <accessToken>
```

Alternativ yol adı (`MOBILE_API` təklifi ilə uyğun):  
`GET /api/v1/gamification/users/{userId}/profile`

- Guest çağırmasın (401).
- Yalnız public sahələr; email, phone, private settings qayıtmasın.
- Cavab seçilmiş istiqamətə görə olsun (`X-Track-Id`).

**Minimum response:**

```json
{
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "username": "aynur_m",
  "name": "Aynur",
  "surname": "Məmmədova",
  "displayName": "Aynur Məmmədova",
  "photoFileId": "550e8400-e29b-41d4-a716-446655440001",
  "avatar": {
    "version": 1,
    "look": 1,
    "fabric": 0,
    "skin": 11,
    "shirt": 0,
    "top": 0,
    "eyes": 0,
    "mouth": 0,
    "hairColor": 0,
    "hair": 9,
    "glasses": 0,
  "accessory": 0,
    "detail": 2,
    "backdrop": 0,
    "outfit": 0
  },
  "totalXp": 1280,
  "rankTier": "GOLD",
  "rankDivision": 2,
  "rankLabel": "Gold II",
  "nextThreshold": 1667,
  "currentStreak": 5,
  "longestStreak": 12,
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
    "unlocked": 2,
    "total": 6,
    "items": []
  },
  "rewards": []
}
```

**Minimum sahələr:**  
`userId`, `username`, `name`, `surname`, `displayName`, `photoFileId`, `avatar`, `totalXp`, `rankTier`, `rankDivision`, `rankLabel`, `nextThreshold`.

`places` / `stats` / `achievements` / `rewards` — public sheet tabları üçün; yoxdursa mobile həmin blokları gizlədir və ya boş göstərir.

Köhnə qısa forma (`leaderboard.weeklyPosition`…) də qəbul olunur; `places[]` üstünlük.

**Swagger schema adı (tövsiyə):** `PublicUserProfileView`

---

### 3.B Leaderboard `Entry` enrich — **P0** (siyahı ad/soyad)

**Niyə P0:** Board-da bütün user-lər üçün title `displayName`-dən gəlir. Username göstərmək UX bug-dur; yalnız öz sətir JWT ilə patch olunur.

Mövcud `GET .../gamification/leaderboard/{period}` → `Entry` schema-ya əlavə / kontrakt:

```json
{
  "position": 4,
  "userId": "550e8400-e29b-41d4-a716-446655440000",
  "displayName": "Aynur Məmmədova",
  "name": "Aynur",
  "surname": "Məmmədova",
  "username": "aynur_m",
  "photoFileId": "550e8400-e29b-41d4-a716-446655440001",
  "avatar": {
    "version": 1,
    "look": 1,
    "skin": 11,
    "hair": 9,
    "detail": 2,
    "backdrop": 0,
    "outfit": 0
  },
  "xp": 1280,
  "rankLabel": "Gold II",
  "rankTier": "GOLD",
  "rankDivision": 2
}
```

| Sahə | Vaciblik | Qeyd |
|------|----------|------|
| `displayName` | **required** (artıq var) | **Həmişə** `name` + `" "` + `surname` (trim). Username / email **yazılmasın** |
| `name` | required (yeni) | Ad |
| `surname` | required (yeni) | Soyad; yoxdursa `""`, `displayName` = `name` |
| `username` | required (yeni) | Public handle; list title-da **istifadə olunmur** — yalnız profil subtitle `@username` |
| `rankTier` / `rankDivision` | optional | Metal frame üçün; yoxdursa mobile `rankLabel` parse edir |

**Backward compat:** Köhnə client yalnız `displayName` oxuyur → düzgün `displayName` kifayət edir. Yeni client `name`/`surname`/`username` ayrılıqda göstərir.

Belə olsa list + profil header əlavə call olmadan dolur; `nextThreshold` / streak / stats üçün yenə **3.A** lazımdır.

**Swagger:** `Entry` schema + `api-docs` yenilənsin.

---

### 3.C Leaderboard `Me` enrich — **P1**

`Me` schema-ya:

```json
{
  "eligible": true,
  "position": 12,
  "xp": 640,
  "displayName": "Omar Babayev",
  "name": "Omar",
  "surname": "Babayev",
  "username": "omarb",
  "photoFileId": "uuid-or-null",
  "avatar": { "version": 1, "look": 0, "skin": 11, "hair": 1, "outfit": 0 },
  "rankLabel": "Silver I"
}
```

Sticky “mənim yerim” barı JWT workaround olmadan dolğun olsun; `displayName` yenə ad+soyad (username yox).

---

### 3.D Subject list progress % — **P1**

`GET /api/v1/progress/overview` → hər `subjects[]` elementində (`SubjectProgressView`):

```json
{
  "subjectId": "uuid",
  "code": "LOGIC",
  "name": "Məntiq",
  "totalTopics": 12,
  "completedTopics": 3,
  "answeredCount": 40,
  "accuracyPct": 68.5,
  "progressPct": 25
}
```

| Sahə | Tip | Qeyd |
|------|-----|------|
| `progressPct` | `int` 0–100 | Fənn kartı play-ring üçün. Tövsiyə: tamamlanmış mövzu nisbəti və ya backend-in rəsmi “hazırlıq %” düsturu |
| `completed` | `bool` (optional) | `true` olanda mobile yaşıl + check göstərir (`progressPct == 100` ilə eyni) |

**Niyə lazımdır:** Mobile list ekranı hər fənn üçün topic progress çəkmədən ring göstərmək istəyir. `completedTopics/totalTopics` ilə client hesab edə bilir, amma rəsmi düstur backend-də vahid olsun. `progressPct` gələndə **hash mock silinir**.

Mövzu (`TopicProgressView.completed`) və quiz attempt status artıq var — əlavə API lazım deyil.

---

### 3.E Achievements + rewards — **P1**

**Problem:** Katalog + unlock yalnız client-də; rewards endpoint yoxdur (`MOBILE_API` §12).

**Tövsiyə:**

```http
GET /api/v1/gamification/achievements
Authorization: Bearer <accessToken>
```

```json
{
  "unlocked": 2,
  "total": 6,
  "items": [
    {
      "id": "first_test",
      "title": "İlk test",
      "description": "...",
      "iconKey": "first_test",
      "xpReward": 0,
      "unlocked": true,
      "progressCurrent": 1,
      "progressTarget": 1,
      "unlockedAt": "2026-10-01T12:00:00+04:00"
    }
  ]
}
```

Rewards (ayrı və ya eyni bundle):

```http
GET /api/v1/gamification/rewards
```

```json
[
  {
    "id": "streak_7",
    "title": "7 gün",
    "xp": 10,
    "claimed": false,
    "claimedAt": null
  }
]
```

Unlock / claim **server-side**; reinstall/device eyni status. Public profil (3.A) eyni `achievements` / `rewards` shape istifadə edə bilər.

---

### 3.F Apple Sign-In — **P1**

```http
POST /api/v1/auth/apple/mobile
```

```json
{
  "identityToken": "eyJ...",
  "authorizationCode": "optional",
  "fullName": { "givenName": "Omar", "familyName": "Babayev" }
}
```

Cavab: mövcud `AuthenticationResponse` (Google mobile ilə eyni). Keycloak/IdP-də Apple IdP. Hazır olmayana qədər mobile düyməni gizlədəcək.

---

### 3.G Banner deepLink kontraktı — **P2**

`BannerView` (`GET /mobile/banners`, home `banners[]`):

| Sahə | Tip | Qeyd |
|------|-----|------|
| `deepLink` | string | In-app: `hazirol://store`, `hazirol://mock-exam`, … və ya public `https://…` |
| `linkType` | `IN_APP` \| `EXTERNAL` (yeni, optional) | Client EXTERNAL-ı browser-də açır |
| `title` / `body` | string | Boş / placeholder publish **olunmasın** |

In-app path whitelist (nümunə): `store`, `mock-exam`, `subjects`, `subscription`, `promo`, `mistakes`, `stats`, `saved`, `achievements`, `referral`, `leaderboard`, `profile`.

---

### 3.H Exam flag davranışı — **P2**

```http
PUT /api/v1/exam/attempts/{attemptId}/questions/{questionId}/flag
{ "flagged": true }
```

| Gözlənti | Qeyd |
|----------|------|
| 2xx | Body: `{ "questionId", "flagged": true\|false }` |
| Idempotent | Eyni state yenidən → 200 |
| 4xx / 5xx | Aydın `message` (+ optional `code`) — mobile rollback/retry |
| Finish | Flagged set server source of truth ilə uyğun |

---

### 3.I Home ümumi hazırlıq % — **P2**

`GET /api/v1/mobile/home` → `progress` (və ya root):

```json
{
  "progress": {
    "totalTopics": 43,
    "completedTopics": 15,
    "answeredCount": 820,
    "accuracyPct": 68.4,
    "overallPreparationPercent": 35
  }
}
```

| Sahə | Tip | Qeyd |
|------|-----|------|
| `overallPreparationPercent` | `int` 0–100 | Server rəsmi düstur; client CTA (`continueCard`) ilə qarışdırmasın |

`continueCard` sahələri (`answeredCount` / `questionCount`) olduğu kimi qalsın — CTA üçün.

---

### 3.J Prep / onboarding catalog — **P2**

Exam type / level / commitment / minutes seçimləri remote (catalog və ya ayrı prep endpoint); `PrepCatalog` static siyahını əvəz etsin. Track seçimi artıq `GET /catalog/tracks` ilə wired.

---

### 3.K CMS content validation — **P2**

Publish qaydaları:

- Draft / test quiz, notification, track, banner production-a çıxmasın
- `title` / `body` boş və ya gibberish reject
- Notification title məcburi

---

### 3.L Access, progress və kontent uyğunluğu — **P0**

**Yeni public endpoint lazım deyil.** Bu, mövcud kontraktların eyni active track və eyni entitlement qərarı ilə cavab verməsi üçün backend/cms düzəlişidir.

| Yoxlanılacaq mənbə | Mütləq davranış |
|---|---|
| `GET /api/v1/entitlements/access` | `tier`, `planSubjectId`, kreditlər və limitlər cari `X-Track-Id` üçündür. |
| `GET /api/v1/catalog/subjects/{subjectId}/topics` və quiz siyahısı | `accessible` + `paywall` Free / Single Subject / Full plan qaydası ilə `entitlements/access`-a zidd olmur. |
| `GET /api/v1/mobile/home` | `continueCard` yalnız istifadəçinin həqiqətən davam edə biləcəyi, tamamlanmamış quiz üçündür. |
| `GET /api/v1/progress/overview` | `completedTopics`, `answeredCount`, `accuracyPct` və 3.D-dəki `progressPct` eyni track üzrə hesablanır. |
| `GET /api/v1/progress/daily-plan`, `/exam-prep`, `/prediction` | Tapşırıqlar, zəif mövzular və hədəf eyni progress snapshot-dan qurulur. |

**Qəbul meyarı:** bir istifadəçi bir fənni 50/50 bitiribsə `continueCard` onu "davam et" kimi qaytarmır; eyni anda `overview` 0% və home 50/50 göstərmir. `paywall.reason`, `offers`, `coinCost` hər yerdə eyni entitlement qərarının nəticəsi olur.

**CMS:** `xzzxz`, `lklklk`, `m,,m` kimi test adları production-dan çıxarılmalıdır. Yeni endpoint tələb olunmur: mövcud `POST /api/v1/admin/catalog/quiz-definitions` ilə title yenilənir, sonra `PUT /api/v1/admin/catalog/quiz-definitions/{quizId}/published?published=true` ilə dərc edilir. Publish zamanı 3.K-dəki title validation məcburi olsun.

---

### 3.M Səhv sualın öyrənmə detalı və məqsədli təkrar — **P0**

Mövcud `GET /api/v1/exam/mistakes` yalnız sual, variantlar, status və `nextReviewAt` qaytarır. İstifadəçi burada **hansı cavabı seçdiyini**, **düzgün cavabı** və **izahı** görə bilmir. `GET /exam/attempts/{attemptId}/result` bunları qaytarır, lakin mistake arxivindən həmin attempt-ə keçid yoxdur.

#### Yeni endpoint — səhv detalı

```http
GET /api/v1/exam/mistakes/{questionId}
Authorization: Bearer <accessToken>
X-Track-Id: <trackId>
```

Yalnız çağıran istifadəçinin həmin track-dəki səhvi açılmalıdır; başqa user-in və ya başqa track-in sualı `404` verməlidir.

```json
{
  "questionId": "uuid",
  "subjectId": "uuid",
  "topicId": "uuid",
  "text": "Sualın mətni",
  "imageUrl": null,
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

`selectedLabel` son səhv attempt-in seçimi olmalıdır. İzah planla məhdudlaşdırılırsa `explanation` boş, `explanationVisible: false` və mövcud `EntitlementDecisionResponse` formatında `paywall` qaytarılmalıdır. Beləliklə mobile kilidli izahı da düzgün göstərə bilir.

#### Mövcud replay endpoint-in genişləndirilməsi

`POST /api/v1/exam/mistakes/replay` üçün indiki `StartReviewRequest`-ə optional `questionIds` əlavə edin:

```json
{
  "subjectId": "uuid-or-null",
  "questionIds": ["uuid-1", "uuid-2"]
}
```

Qaydalar:

- `questionIds` boşdursa indiki davranış saxlanır: seçilən fənn/bütün fənlər üzrə düzəldilməmiş səhvlərdən təkrar.
- Dolu olduqda yalnız istifadəçinin `NOT_FIXED` və ya vaxtı çatmış (`nextReviewAt <= now`) səhvləri daxil edilir; başqa suallar `400` verməlidir.
- `AttemptResponse` seçilən sualları qaytarır; `409` üçün `NO_ELIGIBLE_MISTAKES`, `429` üçün limit məlumatı olan standart `ApiError` qaytarılır.

**Swagger dəyişiklikləri:** `MistakeDetailResponse` schema, yeni detail path və `StartReviewRequest.questionIds: uuid[]`.

---

### 3.N DİM tipli ümumi sınaq: bölmələr, esse və nəticə analitikası — **P0**

Hazırkı public kontrakt yalnız çoxseçimli (`AnswerRequest.label`) sualı təsvir edir. Admin `subjectQuotas` saxlaya bilir, lakin mobile-a bölmə strukturu, esse prompt-u və esse nəticəsi getmir. Real ümumi sınaq üçün aşağıdakı mövcud endpoint/schemalara əlavələr lazımdır.

#### Sınağın bölmə planı

`QuizResponse` və `AttemptResponse`-a `sections` əlavə edin. `AttemptResponse.sections` attempt zamanı serverin sabitlədiyi plandır və client üçün source of truth-dur.

```json
{
  "sections": [
    {
      "id": "logic",
      "title": "Məntiq",
      "type": "MULTIPLE_CHOICE",
      "subjectId": "uuid",
      "questionCount": 50,
      "durationMinutes": 75,
      "ordinal": 1
    },
    {
      "id": "essay",
      "title": "Esse",
      "type": "ESSAY",
      "questionCount": 1,
      "durationMinutes": 30,
      "ordinal": 4
    }
  ]
}
```

`GENERAL_MOCK` üçün `questionCount` bölmələrin cəmi ilə bərabər olmalıdır; `durationMinutes` ümumi vaxtdır. Ayrı section timer tətbiq edilirsə `sectionEndsAt` ayrıca serverdən gəlməlidir; əks halda mobile yalnız `expiresAt`-ı sayır.

#### Sual və cavab kontraktı

`AttemptQuestionResponse`-a aşağıdakı sahələr əlavə edin:

```json
{
  "sectionId": "essay",
  "type": "ESSAY",
  "prompt": "Mövzu üzrə arqumentli esse yazın.",
  "minWords": 120,
  "maxWords": 250,
  "rubric": ["Məzmun", "Struktur", "Dil"],
  "answerText": "İstifadəçinin qaralaması və ya son cavabı"
}
```

`MULTIPLE_CHOICE` sualda indiki `options` + `selectedLabel` qalır. `ESSAY` sualda `options` boş ola bilər. Mövcud `PUT /api/v1/exam/attempts/{attemptId}/questions/{questionId}/answer` body-si birlik (union) kimi genişləndirilsin:

```json
{ "label": "C" }
```

və ya

```json
{ "answerText": "Esse cavabı" }
```

Yalnız bir sahə qəbul edilsin; boş `answerText` esse qaralamasını silsin. Server `minWords` / `maxWords` və attempt-in bitmə vaxtını yoxlamalıdır. Yeni cavab endpoint-i lazım deyil.

#### Nəticə, esse yoxlanışı və analitika

`GET /api/v1/exam/attempts/{attemptId}/result` → `AttemptResultResponse`-a:

```json
{
  "sectionScores": [
    {
      "sectionId": "logic",
      "title": "Məntiq",
      "type": "MULTIPLE_CHOICE",
      "correctCount": 38,
      "wrongCount": 10,
      "blankCount": 2,
      "scorePct": 76,
      "durationMs": 4200000
    }
  ],
  "topicScores": [
    {
      "subjectId": "uuid",
      "topicId": "uuid",
      "correctCount": 3,
      "wrongCount": 4,
      "scorePct": 42.9
    }
  ],
  "recommendations": [
    {
      "subjectId": "uuid",
      "topicId": "uuid",
      "priority": "HIGH",
      "reason": "Faiz məsələlərində 4 səhv",
      "suggestedQuestionCount": 12
    }
  ]
}
```

Esse `ResultItemResponse` üçün ayrıca sahələr:

```json
{
  "type": "ESSAY",
  "answerText": "...",
  "essayStatus": "PENDING_REVIEW",
  "essayScore": null,
  "essayMaxScore": 20,
  "essayFeedback": null,
  "reviewedAt": null
}
```

`essayStatus`: `NOT_REQUIRED`, `PENDING_REVIEW`, `REVIEWED`, `REJECTED`. Avtomatik/manual yoxlama tamamlandıqdan sonra eyni result endpoint son `essayScore` və `essayFeedback` qaytarmalıdır. Mobile `PENDING_REVIEW` üçün balı 0 kimi göstərməyəcək.

**Swagger dəyişiklikləri:** `ExamSectionResponse`, `SectionScoreResponse`, `TopicScoreResponse`, `RecommendationResponse`, `EssayStatus`; `QuizResponse`, `AttemptResponse`, `AttemptQuestionResponse`, `AnswerRequest`, `AttemptResultResponse`, `ResultItemResponse` genişləndirilməsi.

---

### 3.O İmtahan geri sayımı, şəxsi plan və zəif mövzu proqramı — mövcud endpointlər, **P0 kontrakt yoxlaması**

Bu funksiya üçün **yeni endpoint tələb olunmur** — Swagger-də aşağıdakılar artıq var və mobile onlara bağlanıb:

| Funksiya | Mövcud endpoint | Server öhdəliyi |
|---|---|---|
| Tarix + hədəf bal | `GET/PUT /api/v1/progress/goal` | `examDate`, `targetScorePct`, `daysUntilExam` eyni time zone qaydası ilə; `null` sahə dəyəri silir. |
| Geri sayım / son 14 gün | `GET /api/v1/progress/exam-prep` | Tarix yoxdursa `409`; varsa `daysLeft`, `startsOn`, tarixlənmiş `days[]` və real tapşırıqlar. |
| Bu günün şəxsi planı | `GET /api/v1/progress/daily-plan` | `REVIEW_DUE`, `WEAK_TOPIC_QUIZ`, `NEXT_TOPIC_QUIZ`, sınaq və replay item-ləri düzgün `quizId`/`subjectId`/`topicId` ilə. |
| Zəif mövzu təkrarı | `POST /api/v1/exam/weak-topics/review` | Cari zəiflik analizinə uyğun təzə suallardan attempt yaradır; plan səlahiyyətini `403` ilə aydın bildirir. |
| Hazırlıq proqnozu | `GET /api/v1/progress/prediction` | Data azdırsa `confidence: INSUFFICIENT_DATA`; saxta 0% proqnoz qaytarılmır. |

`daily-plan`, `exam-prep`, `prediction`, `overview` və 3.N nəticə analitikası eyni gün/track üçün bir-birini təkzib etməməlidir. Hədəf və tarix dəyişəndən sonra növbəti oxumada keşlənmiş köhnə plan yox, yeni server planı gəlməlidir.

---

### 3.P Coin və tək-fənn alışının izahı — mövcud endpointlər, **P1 kontrakt yoxlaması**

Yeni endpoint lazım deyil. Mobile aşağıdakı Swagger kontraktı ilə aydın alış ekranı yaradır:

- `GET /api/v1/billing/store`: `SINGLE_SUBJECT_MONTHLY` / `SINGLE_SUBJECT_YEARLY` və Full təklifləri, qiymət və dövr.
- `GET /api/v1/entitlements/access`: cari `tier`, `planSubjectId`, bitmə tarixi, cəhd kreditləri və limitlər.
- Kilidli action-dakı `paywall`: `reason`, `offers`, `usage`, `coinCost`.
- Coin cüzdanı və cəhd açma kontraktı (mövcud coin endpointləri): məbləğ, əməliyyat tarixi və `payWithCoins=true` ilə attempt başlanması.

Backend üçün qəbul meyarı: tək-fənn planı seçilən `planSubjectId`-ni həmişə qaytarmalıdır; `SUBJECT_NOT_IN_PLAN`, `GENERAL_MOCK_NOT_IN_PLAN`, `NO_CREDITS_LEFT` kimi səbəblər `paywall.offers` və varsa `coinCost` ilə birlikdə gəlməlidir. Mobile bunun əsasında istifadəçiyə "hansı fənn açılacaq", "nə daxil deyil" və "coinlə indi nəyi açmaq olar" məlumatını göstərir.

---

### 3.Q İstifadəçi avatarı (Hibrid: parametrik JSON + PNG `fileId`) — **P1**

İzi vektor avatar redaktoru (`AvatarStyle`) 16 tam ədəd parametrindən ibarətdir. Tətbiq saxlama zamanı həm parametrik konfiqurasiyanı, həm də mobile tərəfindən `512×512` ölçüdə render olunmuş PNG faylını backend-ə göndərir.

#### DB sxemi (`users` cədvəli)

| Sütun | Tip | Qeyd |
|---|---|---|
| `profile_photo_file_id` | `UUID NULL` | Mövcud sütun — MinIO-da saxlanan `512×512` PNG-nin `fileId` referansı |
| `avatar_config` | `JSONB NULL` | Yeni sütun — `AvatarConfigDto` JSON obyekti (bütün cihazlarda yenidən redaktə və vektor render üçün) |

#### `AvatarConfigDto` strukturu və validasiya limitləri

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

| Sahə | Aralıq | Default | Qeyd |
|---|---|---|---|
| `version` | `>= 1` | `1` | Gələcək sxem genişlənmələri üçün versiya |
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
| `outfit` | `0..39` | `0` | 6–8 Kəlağayı, Çuxa, Araqçın · 9 Ləzgi · 10 Talış · 11 Arxalıq · 12 Qaqa · 13 Bakı retro · 14 Aşıq · 15 Xan · 16 Şahmatçı · 17 Pilot · 18 Futbolçu · 19 Nar · 20–25 Peşələr · 26–31 Macəra · 32–39 Təbiət |

- **Server-side XP kilidi:** `outfit == 4` (Kosmonavt) üçün `>= 250 XP`, `outfit == 5` (Çempion) üçün `>= 1000 XP` tələb olunur (istifadəçinin cari `X-Track-Id` və ya bütün istiqamətlərdəki maksimal XP-si üzrə yoxlanıla bilər). Yetərsizsə `403` + `code: "AVATAR_OUTFIT_LOCKED"`.

#### Mövcud endpointlərin genişləndirilməsi

1. **Upload + Save axını (mövcud yollar):**
   - `POST /api/v1/file-storage/image/upload` (`multipart/form-data`, `file`: `image/png`) → `{ fileId, ... }`.
   - `PUT /api/v1/users/update` → `UpdateUserRequest`-ə optional `avatar: AvatarConfigDto` əlavə edilir (`null` gələrsə dəyişmir).
   - Server `profilePhotoFileId`-nin həmin istifadəçiyə məxsus şəkil faylı olduğunu təsdiqləyir; DB yenilənməsi commit olduqdan sonra köhnə `profile_photo_file_id` MinIO-dan təmizlənir (silinir).
   - `PUT /api/v1/users/update` cavabı `200 OK` (boş və ya `{ id, name, surname, username, profilePhotoFileId, avatar }`).
2. **Oxuma və sinxronizasiya:**
   - `GET /api/v1/gamification/profile` (`ProfileView`) → `avatar: AvatarConfigDto | null` və `photoFileId: uuid | null` qaytarır (beləliklə yeni cihazda giriş/başlanğıcda əlavə sorğu olmadan bərpa olunur).
   - `GET /api/v1/gamification/leaderboard/{period}` → `Entry` və `Me` obyektlərində `avatar: AvatarConfigDto | null` + `photoFileId: uuid | null` qaytarır.
   - `GET /api/v1/gamification/users/{userId}/public` (3.A) → `avatar: AvatarConfigDto | null` + `photoFileId: uuid | null` qaytarır.
3. **Fayl oxuma icazəsi:**
   - `GET /api/v1/file-storage/{fileId}/download` və `/{fileId}/url` endpointləri istifadəçinin aktiv `profile_photo_file_id`-si kimi təyin olunmuş fayllar üçün bütün autentifikasiya olunmuş istifadəçilərə oxuma icazəsi verməlidir (reytinq/veb/legacy PNG fallback üçün).

---

## 4. Mobile inteqrasiya (API hazır olandan sonra)

### 4.1 Leaderboard Entry (3.B) — əvvəl

1. `LeaderboardApiEntry` / UI model: `name`, `surname`, `username` parse
2. List / podium / mine bar title: `displayName` (və ya `name` + `surname`); **heç vaxt** `username`
3. Öz sətir JWT override silinir (artıq lazım deyil)
4. Profil AppBar title: `name` + `surname`; subtitle: `@username`

### 4.2 Public profile (3.A)

1. `ApiConstants` + repository: `GET .../users/{userId}/public` (və ya `/profile`)
2. `LeaderboardPublicMock` silinir / yalnız fallback
3. Leaderboard tap → remote data
4. Rank / places / stats / achievements / rewards API-dən (lokal `XpLevel` yalnız fallback)

### 4.3 Subject progress (3.D)

1. Overview `progressPct` → fənn ring; mock silinir
2. `completed` / `progressPct == 100` → yaşıl check

### 4.4 Digər

1. Achievements / rewards remote (3.E)
2. Apple Sign-In wire və ya düymə gizlə (3.F)
3. Banner `linkType` + `url_launcher` (3.G)
4. Flag fail → UI rollback (3.H)
5. Home ümumi % server sahəsindən (3.I)

### 4.5 Magistratura hazırlıq flow-u (3.L–3.P)

1. Access / home / overview fərqini 3.L qəbul ssenariləri ilə regression test et; stale `continueCard`-ı client fallback kimi göstərmə.
2. Mistakes detail ekranını `GET /exam/mistakes/{questionId}`-ə bağla; selected/correct/izahı detail kontraktından göstər. `questionIds` ilə yalnız seçilən səhvləri təkrar et (3.M).
3. General mock start nəticəsindən `sections[]` qur; esse üçün mətn editoru, söz sayı və qaralama saxlanması göstər. Nəticədə section/topic analitikasını və `PENDING_REVIEW` statusunu ayrıca göstər (3.N).
4. Hədəf dəyişdikdən sonra goal, exam-prep, daily plan və prediction-i serverdən yenilə; local statik plan yaratma (3.O).
5. Store və paywall-da `planSubjectId`, `offers`, `usage`, `coinCost` əsasında məhsulun nə açdığını açıq yaz; səbəb serverdən gəlmirsə qiymət/uğur vədi etmə (3.P).

---

## 5. Ayrı epic (qısa qalanlar)

| Mövzu | Qeyd |
|-------|------|
| Rank ladder single source | Threshold-lar yalnız backend; client `XpLevel` deprecate (3.A + öz `ProfileView` kifayət) |
| Prep catalog UI | 3.J hazır olanda onboarding screen-lər |

---

## 6. Qəbul meyarları

### 6.A Public profile (3.A)

- [ ] Auth user başqa `userId` üçün public profil alır  
- [ ] Öz `userId` də eyni endpoint ilə işləyir (və ya 302 öz profile)  
- [ ] `username` boş ola bilməz (və ya null → mobile `displayName` fallback)  
- [ ] `photoFileId` null ola bilər  
- [ ] `rankTier` ∈ `BRONZE | SILVER | GOLD | PLATINUM | DIAMOND`  
- [ ] `rankDivision` 0–3 (Diamond üçün 0 OK)  
- [ ] `nextThreshold` null = max rank (Diamond)  
- [ ] Email / phone / JWT claim-lər response-da yoxdur  
- [ ] Swagger (`api-docs`) yenilənir  

### 6.B Leaderboard Entry ad/soyad (3.B) — **P0**

- [ ] Hər `Entry.displayName` = `name` + `" "` + `surname` (soyad boşdursa yalnız `name`)  
- [ ] `displayName` **heç vaxt** username / email local-part deyil  
- [ ] `name`, `surname`, `username` sahələri `Entry`-də var və Swagger-də documented  
- [ ] Weekly / monthly / all-time (və digər period) eyni `Entry` shape  
- [ ] Köhnə mobile (yalnız `displayName` oxuyan) ad+soyad görür  
- [ ] `Me` (3.C): eyni `displayName` / `name` / `surname` qaydaları  

### 6.C Subject progressPct (3.D)

- [ ] Overview hər subject-də `progressPct` 0–100  
- [ ] Mobile mock % göstərmədən ring doldura bilir  

### 6.D Achievements / Apple / banner / flag / home %

- [ ] 3.E: öz user achievements (+ rewards) remote  
- [ ] 3.F: Apple mobile auth `AuthenticationResponse`  
- [ ] 3.G: `deepLink` + optional `linkType` documented  
- [ ] 3.H: flag idempotent + error body  
- [ ] 3.I: `overallPreparationPercent` home `progress`-də  

### 6.E Magistratura hazırlıq, səhvlər və alış (3.L–3.P)

- [ ] 3.L: `mobile/home`, `progress/overview`, catalog access və entitlement eyni track/progress/access vəziyyətini qaytarır
- [ ] 3.L: tamamlanmış quiz `continueCard` kimi gəlmir; placeholder title publish edilmir
- [ ] 3.M: mistake detail seçilmiş cavabı, düzgün cavabı, izah paywall-ını, source attempt-i və next review tarixini qaytarır
- [ ] 3.M: `questionIds`-li replay yalnız sahibinin uyğun səhvlərindən attempt yaradır
- [ ] 3.N: general mock response-da section metadata var; esse sualı text cavabını təhlükəsiz saxlayır
- [ ] 3.N: result section/topic score-larını və esse üçün `PENDING_REVIEW` / `REVIEWED` vəziyyətini qaytarır
- [ ] 3.O: goal dəyişdikdə sonrakı plan/proqnoz köhnə cache deyil, yeni server snapshot-ıdır
- [ ] 3.P: tək-fənn entitlements-də `planSubjectId` və paywall səbəbi/təklifləri dəqiqdir; coinlə açılan cəhddə `coinCost` görünür
- [ ] Yeni və genişlənən bütün schema/path-lar Swagger (`api-docs`) sənədində var

### 6.F Hibrid avatar saxlanması (3.Q)

- [ ] `PUT /api/v1/users/update` `avatar` (`AvatarConfigDto`) + `profilePhotoFileId` sahələrini bir sorğuda yadda saxlayır (`null` sahələr dəyişmir)
- [ ] Bütün 16 sahə üçün aralıq yoxlaması və `outfit` XP kilidləri (`4 -> 250 XP`, `5 -> 1000 XP`) serverdə yoxlanır (`403 AVATAR_OUTFIT_LOCKED`)
- [ ] `profilePhotoFileId` dəyişəndə faylın sahibliyi yoxlanır və commit-dən sonra köhnə PNG MinIO-dan silinir
- [ ] `GET /api/v1/gamification/profile` (`ProfileView`) və `GET /api/v1/gamification/leaderboard/{period}` (`Entry`, `Me`) `avatar` + `photoFileId` qaytarır
- [ ] `GET /api/v1/file-storage/{fileId}/download` / `/url` aktiv avatar şəkilləri üçün digər avtorizə olunmuş istifadəçilərə `403` vermir
- [ ] Swagger (`api-docs`) `AvatarConfigDto`, `UpdateUserRequest`, `ProfileView`, `Entry`, `Me` və `PublicUserProfileView` üçün yenilənir

---

**Kontakt:** Mobile — Omar · Backend — əvvəl **3.L**, **3.M**, **3.N**; sonra **3.B** (`displayName` = ad+soyad), **3.A** public profil, **3.Q** hibrid avatar və **3.D** `progressPct`.
