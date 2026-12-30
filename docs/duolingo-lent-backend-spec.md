# HazırOl · Duolingo Tipli Lent Sistemi (Backend Texniki Sənədi)

**Tarix:** 29 dekabr 2026  
**Status:** Backend tətbiqi üçün hazır (**Mövcud mobil UI-a toxunulmur**)  
**API Prefiksi:** `/api/v1/social`  
**Vaxt qurşağı:** Bakı vaxtı (`Asia/Baku`, `UTC+4`)

---

## 1. Məqsəd və Mövcud UI ilə Geri Uyğunluq (Zero Breaking Change)

Bu sənəd HazırOl-un **Lent** backend-inin **sırf Duolingo modeli** üzrə qurulmasını, sual paylaşma mexanikasının əlavə edilməsini və yüksək yük altında serverin stabil qalması üçün texniki qoruma tədbirlərini müəyyən edir.

### Geri uyğunluq qaydası (Mobil UI dəyişmədən işləməlidir)
- Mövcud mobil tətbiqin (`ApiSocialRepository` / `ApiFeedView`) oxuduğu əsas yollar və sahələr **olduğu kimi saxlanır**:
  - `GET /api/v1/social/feed` (`items`, `nextCursor`)
  - `POST /api/v1/social/posts/{postId}/kudos` (`kudosByMe`, `kudosCount`)
  - `POST /api/v1/social/posts/{postId}/answer` (`SocialDailyQuestion` modeli)
  - `GET /api/v1/social/stories`, `POST /api/v1/social/stories/{storyId}/seen`
  - `GET /api/v1/social/activity`, `POST /api/v1/social/activity/read`
- Bütün yeni Duolingo sahələri (`reactions`, `myReaction`, `commentCount`, `expiresAt`) **əlavə (additive)** sahələr kimi qaytarılır — köhnə mobil versiya onları təhlükəsiz şəkildə ötürür.
- **Sual paylaşımı (`SHARED_QUESTION`)** mövcud `dailyQuestion` obyekt strukturu ilə eyni formatda qaytarılır ki, mobil UI əlavə dəyişiklik olmadan paylaşılan sualı birbaşa interaktiv göstərsin.

---

## 2. Duolingo Tipli Lent Məntiqi (HazırOl-a Uyğunlaşdırılmış)

### 2.1. Paylaşım növləri (Azad post və media yükləməsi YOXDUR)
Duolingo-da olduğu kimi istifadəçilər azad mətn, şəkil və ya video yükləyə bilmir. Lentdə yalnız **2 mənbədən** paylaşım yaranır:

1. **Sistem tərəfindən avtomatik yaradılan nailiyyətlər (hər dərsdə yox, yalnız hədlərdə):**

| `type` | Nə zaman yaranır? | Deduplikasiya qaydası |
| :--- | :--- | :--- |
| `STREAK_MILESTONE` | Seriya `3, 7, 14, 30, 50, 100, 180, 365` günə çatdıqda | Eyni istifadəçi + eyni seriya həddi 1 dəfə |
| `LEAGUE_PROMOTION` | Həftəsonu liqa yüksəlməsi və ya qrupda Top-3 podium | Həftədə 1 dəfə (`weekId` üzrə) |
| `PERFECT_QUIZ` | Sınaq və ya mövzu testində 100% düzgün cavab (min. 5 sual) | Gün ərzində istifadəçi başına maks `1` post |
| `WEEKLY_XP` | Gündə `10+` test tamamladıqda və ya həftəlik `500 / 1000 / 2500 XP` həddini keçdikdə | Həftə + hədd üzrə 1 dəfə |
| `MEDAL_EARNED` | Yeni medal və ya nailiyyət açıldıqda | `user_id + medal_id` üzrə 1 dəfə |
| `DAILY_QUESTION` | Sistemin "Günün sualı" (istiqamət üzrə gündə 1 dəfə) | `track_id + date(Asia/Baku)` üzrə 1 dəfə |

2. **İstifadəçinin sual paylaşması (`SHARED_QUESTION` — Duolingo-nun "Share a Sentence" analoqu):**
   - İstifadəçi məşqdə/testdə qarşısına çıxan və **özünün artıq cavabladığı** bir sualı dostlarının lentinə paylaşa bilər.
   - İstifadəçi yalnız mövcud `questionId` göndərir — mətn və ya şəkil göndərmir (sual mətni, variantlar və şəkillər serverdəki `Sual Bankı`-ndan oxunur).
   - Dostlar həmin postu lentdə **interaktiv sual** kimi görür, cavablayır, düzgün/səhv nəticəsini və izahını görür.
   - **Anti-spam limiti:** 1 istifadəçi gündə maksimum `3` sual paylaşa bilər; eyni `questionId` son 7 gündə təkrar paylaşıla bilməz.
   - **XP qaydası:** `DAILY_QUESTION` düzgün cavaba görə `bonusXp` (default `10 XP`) verir; `SHARED_QUESTION` cavablandıqda XP fermerliyinin qarşısını almaq üçün `bonusXp = 0` (və ya gündə maksimum 1 dəfə `+5 XP`) olmalıdır.

### 2.2. 5 Reaksiya (Təbrik / Kudos)
Duolingo-dakı 5 reaksiya dəstəklənir:
- `CELEBRATE` (🎉), `HIGH_FIVE` (👏), `SUPPORT` (💪), `HUNDRED` (💯), `LOVE` (❤️)
  - Geri uyğunluq: köhnə mobil/server müqavilələrində `CHEER` aliası `HUNDRED` kimi qəbul edilməlidir; əsas göndərilən kod `HUNDRED`-dir.
  - Cavablarda `reactions` və ya `reactionCounts` açarı istifadə oluna bilər (mobil tətbiq hər ikisini oxuyur).
- Hər `(post_id, user_id)` cütü üçün **maksimum 1 aktiv reaksiya** olur (başqa reaksiya seçildikdə əvvəlkini əvəz edir).
- **Mövcud UI uyğunluğu:** `kudosCount` bütün 5 reaksiyanın ümumi cəmini, `kudosByMe` istifadəçinin hər hansı aktiv reaksiyası olub-olmadığını qaytarır. Mövcud `POST /posts/{postId}/kudos` çağırıldıqda default olaraq `LOVE` reaksiyasını açır/bağlayır.
- Reaksiya vermək XP qazandırmır; bir istifadəçinin eyni posta reaksiyası müəllifə **maksimum 1 bildiriş** yaradır (dəyişdirib-silmə bildiriş spamı yaratmır).

### 2.3. Şərhlər (Yalnız Qarşılıqlı Dostlar)
- Şərh yalnız **qarşılıqlı izləyən dostlar** (`isFollowing = true` və `followsMe = true`) və postun müəllifi tərəfindən yazıla bilər.
- Məhdudiyyətlər:
  - Maksimum `140` simvol, boş/yalnız boşluq qəbul edilmir.
  - Link/URL (`http://`, `https://`, `www.`) və HTML teqləri rədd edilir (`400 Bad Request`).
  - İstifadəçi 1 posta maksimum `3` şərh yaza bilər.
  - Postun 7 günlük müddəti bitəndə şərhləri də avtomatik silinir.
- Post müəllifi öz paylaşımındakı istənilən şərhi, şərh müəllifi isə öz şərhini silə bilər.

### 2.4. Məxfilik, Bloklama və Səssizə Alma
- **Qarşılıqlı bloklama (`social_blocks`):** A istifadəçisi B-ni blokladıqda hər iki tərəfdə izləmə silinir; bir-birinin postlarını, hekayələrini, şərhlərini, reaksiyalarını və profilini görmürlər, push bildirişi getmir.
- **Səssizə alma (`social_mutes`):** Yalnız A-nın lentindən və hekayələrindən B-nin paylaşımları çıxarılır (izləmə qalır).
- **Auditoriya ayarı:** İstifadəçi profil parametrlərində `feedAudience = FOLLOWERS | ONLY_ME` seçə bilər (`ONLY_ME` olduqda yeni nailiyyət postları yaradılmır).

---

## 3. Backend-ə Yük Düşməməsi üçün Qoruma Tədbirləri (Scalability)

Yüksək istifadəçi sayında (10K → 500K+ istifadəçi) lent sisteminin verilənlər bazasını və API-ni yükləməməsi üçün aşağıdakı **7 qayda məcburidir**:

| # | Tədbir | Texniki tətbiq qaydası |
| ---: | :--- | :--- |
| **1** | **7 günlük sürüşən pəncərə (TTL)** | `GET /social/feed` yalnız `expires_at > NOW()` (son **7 gün**) postlarını oxuyur. Gecə saat **04:00 (Asia/Baku)** cron job-u 14 gündən köhnə post, reaksiya və şərhləri batch-lə (`DELETE ... LIMIT 5000`) silir (və ya həftəlik PostgreSQL partition `DROP` edir). DB heç vaxt böyümür. |
| **2** | **Asinxron (Async) post yaradılması** | Test bitirmə (`POST /quiz/submit`) və liqa settlement zamanı lent postu sinxron yazılmır — `outbox` / message queue-ya hadisə atılır, arxa plan worker-i hədd yoxlaması və deduplikasiya edib yazır. Əsas tədris API-sinin cavab vaxtına **0 ms** əlavə yük düşür. |
| **3** | **Sıfır media yükləməsi** | İstifadəçidən şəkil/video qəbul edilmir. `SHARED_QUESTION` yalnız `question_id` saxlayır; şəkillər artıq mövcud `Sual Bankı` CDN-indən verilir. |
| **4** | **Kursor (Keyset) səhifələmə — `OFFSET` qadağandır** | Səhifələmə yalnız `(created_at DESC, id DESC)` kompozit indeksi və Base64 opaque `cursor` ilə işləyir. Maksimum `size = 20` (server tərəfdə `clamp(1, 20)`). |
| **5** | **Hibrid oxuma + Qısa Redis keşi** | İstifadəçinin izlədikləri (`following_ids`) və blokladıqları (`blocked_ids`) Redis-də **60 saniyə** keşlənir (izləmə/blok dəyişəndə invalidate olunur). İlk səhifə (`cursor = null`) nəticəsi istifadəçi üzrə **30 saniyə** keşlənir. `unreadCount` badge sorğusu Redis counter-dən `O(1)` oxunur. |
| **6** | **Denormalizasiya olunmuş sayğaclar** | `kudos_count`, `comment_count` və `reaction_counts_json` birbaşa `social_posts` sətrində atomik yenilənir (`UPDATE ... SET kudos_count = kudos_count + 1`). Lent oxunarkən `COUNT(*)` subquery və ya ağır `JOIN` **qəti qadağandır**. |
| **7** | **Rate-limiting və İdempotentlik** | Redis sliding-window limiti: `share-question` (3/gün, 1/dəq), `reactions` (30/dəq), `comments` (10/saat), `feed GET` (60/dəq). Cavab (`answer`) və reaksiya (`reactions`) unikal DB constraint ilə qorunur; paralel 2 sorğuda ikiqat XP və ya ikiqat reaksiya yaranmır. |

> **Əlavə qoruma (Çox izlənilən hesablar):** Bir istifadəçinin izləyə biləcəyi maksimum hesab sayı **500** ilə məhdudlaşdırılır ki, `author_id = ANY($followingIds)` sorğusu həmişə indeksdən sürətli (10 ms-dən az) qayıtsın.

---

## 4. Tövsiyə Olunan DB Sxemi

```sql
-- 1. Lent paylaşımları (7 günlük TTL)
CREATE TABLE social_posts (
    id                   UUID PRIMARY KEY,
    track_id             UUID NOT NULL,
    author_id            UUID NOT NULL,
    type                 VARCHAR(32) NOT NULL, -- STREAK_MILESTONE | LEAGUE_PROMOTION | PERFECT_QUIZ | WEEKLY_XP | MEDAL_EARNED | DAILY_QUESTION | SHARED_QUESTION
    title                VARCHAR(240) NOT NULL,
    subject_code         VARCHAR(32) NULL,
    metric_value         INT NOT NULL DEFAULT 0,
    question_id          UUID NULL,            -- DAILY_QUESTION və SHARED_QUESTION üçün
    bonus_xp             INT NOT NULL DEFAULT 0,
    dedupe_key           VARCHAR(120) NULL,    -- təkrar post yaranmasının qarşısı
    kudos_count          INT NOT NULL DEFAULT 0 CHECK (kudos_count >= 0),
    comment_count        INT NOT NULL DEFAULT 0 CHECK (comment_count >= 0),
    reaction_counts_json JSONB NOT NULL DEFAULT '{}'::jsonb, -- {"CELEBRATE":4,"LOVE":2}
    is_hidden            BOOLEAN NOT NULL DEFAULT FALSE,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at           TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '7 days'),
    UNIQUE (dedupe_key)
);
CREATE INDEX idx_social_posts_feed ON social_posts (track_id, author_id, created_at DESC, id DESC) WHERE is_hidden = FALSE;
CREATE INDEX idx_social_posts_expires ON social_posts (expires_at);

-- 2. Reaksiyalar (5 Duolingo reaksiyası, istifadəçi başına maks 1)
CREATE TABLE social_post_reactions (
    post_id      UUID NOT NULL REFERENCES social_posts(id) ON DELETE CASCADE,
    user_id      UUID NOT NULL,
    reaction     VARCHAR(16) NOT NULL, -- CELEBRATE | HIGH_FIVE | SUPPORT | HUNDRED | LOVE
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (post_id, user_id)
);

-- 3. Qısa təbrik şərhləri (yalnız qarşılıqlı dostlar)
CREATE TABLE social_post_comments (
    id           UUID PRIMARY KEY,
    post_id      UUID NOT NULL REFERENCES social_posts(id) ON DELETE CASCADE,
    author_id    UUID NOT NULL,
    body         VARCHAR(140) NOT NULL,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_social_comments_post ON social_post_comments (post_id, created_at ASC, id ASC);

-- 4. Lent içi sual cavabları (DAILY_QUESTION və SHARED_QUESTION)
CREATE TABLE social_question_answers (
    post_id        UUID NOT NULL REFERENCES social_posts(id) ON DELETE CASCADE,
    user_id        UUID NOT NULL,
    question_id    UUID NOT NULL,
    selected_label VARCHAR(8) NOT NULL,
    is_correct     BOOLEAN NOT NULL,
    earned_xp      INT NOT NULL DEFAULT 0,
    answered_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (post_id, user_id)
);

-- 5. Server-side bloklama və səssizə alma
CREATE TABLE social_blocks (
    blocker_id UUID NOT NULL,
    blocked_id UUID NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (blocker_id, blocked_id),
    CHECK (blocker_id <> blocked_id)
);
CREATE INDEX idx_social_blocks_blocked ON social_blocks (blocked_id);

CREATE TABLE social_mutes (
    muter_id   UUID NOT NULL,
    muted_id   UUID NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (muter_id, muted_id),
    CHECK (muter_id <> muted_id)
);
```

---

## 5. API Müqaviləsi

Bütün sorğular avtorizasiyalıdır (`Authorization: Bearer <accessToken>`, `X-Track-Id: <trackUuid>`).

### 5.1. Lentin oxunması (Mövcud endpoint — geri uyğun)
`GET /api/v1/social/feed?cursor={opaque}&size=20`

- Yalnız son **7 günün** (`expires_at > NOW()`), gizlədilməmiş (`is_hidden = false`), bloklanmamış və səssizə alınmamış izlənilənlərin (+ özünün + sistemin `DAILY_QUESTION`) paylaşımlarını qaytarır.
- **Cavab nümunəsi (`200 OK`):**
```json
{
  "items": [
    {
      "id": "p-101",
      "type": "SHARED_QUESTION",
      "author": {
        "userId": "u-55",
        "displayName": "Aysel Məmmədova",
        "username": "aysel_m",
        "photoFileId": "file-123",
        "avatar": null,
        "isFollowing": true,
        "followsMe": true
      },
      "title": "Məntiqdən bir sual paylaşdı",
      "subject": "MENTIQ",
      "value": 0,
      "kudosCount": 6,
      "kudosByMe": true,
      "myReaction": "CELEBRATE",
      "reactions": { "CELEBRATE": 4, "LOVE": 2 },
      "commentCount": 2,
      "dailyQuestion": {
        "questionId": "q-901",
        "text": "2x + 6 = 16 olarsa, x neçədir?",
        "imageUrl": null,
        "options": [
          { "label": "A", "text": "4", "imageUrl": null },
          { "label": "B", "text": "5", "imageUrl": null },
          { "label": "C", "text": "6", "imageUrl": null }
        ],
        "bonusXp": 0,
        "answered": false,
        "earnedXp": 0
      },
      "createdAt": "2026-12-29T11:30:00Z",
      "expiresAt": "2027-01-05T11:30:00Z"
    }
  ],
  "nextCursor": "eyJjIjoiMjAyNi0xMi0yOVQxMTozMDowMFoiLCJpIjoicC0xMDEifQ=="
}
```
> **Təhlükəsizlik:** `answered = false` olduqda `correct`, `correctLabel` və `explanation` sahələri cavabda **heç vaxt göndərilmir**.

### 5.2. Sualı lentə paylaşmaq (Yeni — Duolingo "Share a Sentence" analoqu)
`POST /api/v1/social/posts/share-question`
```json
{
  "questionId": "q-901"
}
```
- **Server yoxlamaları:**
  1. `questionId` aktiv və dərc olunmuş (`PUBLISHED`) sual olmalıdır (əks halda `404`).
  2. İstifadəçi həmin sualı əvvəl cavablamış olmalıdır (təsadüfi sual ID brute-force-unun qarşısı üçün; əks halda `403`).
  3. Gündəlik limit (`3 / gün`) aşılıbsa `429 Too Many Requests` (`DAILY_SHARE_LIMIT_REACHED`).
  4. Eyni istifadəçi eyni `questionId`-ni son 7 gündə paylaşıbsa `409 Conflict` (`ALREADY_SHARED_RECENTLY`).
- **Cavab (`201 Created`):** yaradılmış `FeedPost` obyekti.

### 5.3. Lentdəki sualı cavablamaq (Mövcud endpoint — `DAILY_QUESTION` + `SHARED_QUESTION`)
`POST /api/v1/social/posts/{postId}/answer`
```json
{
  "selectedLabel": "B"
}
```
- Eyni tranzaksiyada `social_question_answers` yazılır və yalnız `is_correct = true && bonus_xp > 0` olduqda XP əlavə olunur.
- Eyni istifadəçi təkrar sorğu göndərdikdə (və ya 2 cihazdan paralel) ilkin nəticə qaytarılır, ikinci dəfə XP verilmir.
- `expires_at <= NOW()` olduqda `409 Conflict` (`QUESTION_EXPIRED`).

### 5.4. 5 Reaksiya (İdempotent — mövcud `kudos` ilə tam uyğun)
- `PUT /api/v1/social/posts/{postId}/reactions`
  - Sorğu: `{ "reaction": "CELEBRATE" }` (`CELEBRATE | HIGH_FIVE | SUPPORT | HUNDRED | LOVE`)
  - Cavab (`200 OK`): `{ "postId": "p-101", "kudosByMe": true, "kudosCount": 6, "myReaction": "CELEBRATE", "reactions": { "CELEBRATE": 4, "LOVE": 2 } }`
- `DELETE /api/v1/social/posts/{postId}/reactions`
  - Reaksiyanı silir və eyni formatda yenilənmiş sayğacları qaytarır.
- Mövcud `POST /api/v1/social/posts/{postId}/kudos` köhnə mobil tətbiq üçün saxlanır (default `LOVE` toggle edir).

### 5.5. Şərhlər (Yalnız qarşılıqlı dostlar)
- `GET /api/v1/social/posts/{postId}/comments?cursor={opaque}&size=20`
  - Bloklanmış istifadəçilərin şərhləri filtrələnir.
- `POST /api/v1/social/posts/{postId}/comments`
  - Sorğu: `{ "body": "Əla nəticə, davam et!" }` (geri uyğunluq üçün `text` açarı da qəbul olunması tövsiyə olunur; hazırkı mobil klient `text` göndərir, cavabda həm `text`, həm `body` oxuyur).
  - Yalnız qarşılıqlı dostlar (`isFollowing && followsMe`) və post müəllifi yaza bilər (əks halda `403 MUTUAL_FRIENDS_ONLY`).
  - Maks 140 simvol, URL qadağandır, post başına maks 3 şərh (`429`).
- `DELETE /api/v1/social/posts/{postId}/comments/{commentId}`
  - Yalnız şərh müəllifi və ya post müəllifi silə bilər.

### 5.6. Birbaşa post oxuma və Server-side Blok / Mute
- `GET /api/v1/social/posts/{postId}` — bildirişdən birbaşa açılış üçün eyni `FeedPost` obyektini qaytarır (müddəti bitibsə, gizlidirsə və ya bloklanıbsa `404`).
- `PUT / DELETE /api/v1/social/users/{userId}/block` — idempotent qarşılıqlı bloklama + izləmələrin silinməsi.
- `PUT / DELETE /api/v1/social/users/{userId}/mute` — idempotent birtərəfli səssizə alma.

---

## 6. Qəbul Meyarları (Acceptance Criteria)

1. Mövcud mobil tətbiq heç bir UI dəyişikliyi olmadan yeni `GET /api/v1/social/feed`, `kudos` və `answer` cavablarını xətasız oxuyur.
2. 7 günü keçmiş postlar `GET /api/v1/social/feed` cavabında çıxmır; gecə 04:00 (UTC+4) təmizləmə job-u 14 gündən köhnə qeydləri silir.
3. `POST /social/posts/share-question` gündə 3-dən artıq paylaşımda `429`, son 7 gündə təkrar `questionId` üçün `409`, cavablanmamış sual üçün `403` qaytarır.
4. `SHARED_QUESTION` və `DAILY_QUESTION` postlarında cavab verilməmişdən əvvəl `correctLabel` və `explanation` JSON-da göndərilmir.
5. Eyni suala 2 cihazdan paralel `answer` sorğusu göndərildikdə yalnız 1 nəticə və maksimum 1 XP yazılır.
6. Reaksiya (`PUT/DELETE /reactions`) `kudosCount` və `reactions` sayğaclarını atomik yeniləyir və 1 istifadəçi eyni posta maksimum 1 bildiriş yaradır.
7. Qarşılıqlı dost olmayan istifadəçi şərh yazmaq istədikdə `403 MUTUAL_FRIENDS_ONLY`, URL göndərdikdə `400` alır.
8. A istifadəçisi B-ni blokladıqda hər iki tərəfdə izləmə silinir, B-nin postları, hekayələri və şərhləri A-da dərhal itir.
9. Test bitirmə zamanı lent postu asinxron yaradılır; lent servisi müvəqqəti dayansa belə test nəticəsi uğurla qeydə alınır.
10. `GET /api/v1/social/feed` sorğusunda `OFFSET` və ya `COUNT(*)` subquery istifadə olunmur; 100K+ post cədvəlində p95 cavab vaxtı `< 100 ms` qalır.
