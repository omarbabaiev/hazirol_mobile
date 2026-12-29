# HazırOl · Duolingo Tipli Lent — Admin Panel və Backend İdarəetmə Sənədi

**Tarix:** 29 dekabr 2026  
**Əlaqəli əsas sənəd:** `docs/duolingo-lent-backend-spec.md`  
**Əhatə dairəsi:** Backend (Admin API + DB konfiqurasiya/moderasiya/audit) və Admin Panel (Frontend UI)  
**API Prefiksi:** `/api/v1/admin/social`  
**Vaxt qurşağı:** Bakı vaxtı (`Asia/Baku`, `UTC+4`)

---

## 1. Məqsəd

Bu sənəd yeni Duolingo tipli **Lent** sisteminin **Admin Paneldən (`Oyunlaşdırma → Sosial lent`)** tam idarə olunması, anti-spam limitlərinin dinamik tənzimlənməsi, "Günün sualı"nın planlanması və paylaşım/şərh moderasiyası üçün backend və frontend tələblərini müəyyən edir.

---

## 2. İdarəetmə Çərçivəsi (Nə idarə olunur, nə sabit qalır?)

| Bölmə | Admin paneldən idarə olunanlar | Tətbiq qaydası |
| :--- | :--- | :--- |
| **1. Anti-spam və Lent limitləri** | `shareQuestionEnabled` (aç/bağla), `dailyShareLimit` (default `3`), `commentsEnabled` (aç/bağla), `commentMaxLength` (default `140`), `maxCommentsPerPost` (default `3`), `feedTtlDays` (default `7`), `dailyQuestionBonusXp` (default `10`), `sharedQuestionBonusXp` (default `0`), `maxFollowingCount` (default `500`) | Dərhal qüvvəyə minir (Redis konfiqurasiya keşi 30 san içində yenilənir) |
| **2. Avtomatik nailiyyət (Milestone) qaydaları** | Hansı sistem postlarının (`STREAK_MILESTONE`, `LEAGUE_PROMOTION`, `PERFECT_QUIZ`, `WEEKLY_XP`, `MEDAL_EARNED`) aktiv olması; seriya hədləri (`[3,7,14,30,50,100,180,365]`) və həftəlik XP hədləri (`[500,1000,2500]`) | Yeni yaranan hadisələrə dərhal tətbiq olunur |
| **3. Günün Sualı (`DAILY_QUESTION`) cədvəli** | İstiqamət (`trackId`) və tarix (Bakı vaxtı) üzrə `Sual Bankı`-ndan xüsusi sual təyin etmək (boş qalarsa sistem aktiv suallardan avtomatik seçir) | Yalnız gələcək tarixlər dəyişdirilə bilər; artıq dərc olunmuş bugünkü sual dəyişdirilmir |
| **4. Paylaşım və Şərh Moderasiyası** | Canlı paylaşımlara və şərhlərə baxış, gizlətmə (`hide`) / bərpa (`restore`), şikayətli şərhi silmə, istifadəçiyə müvəqqəti paylaşım/şərh qadağası (`postingBan`) | Səbəb (`reason`) məcburidir; gizlədilən post/şərh lenti və keşi dərhal yeniləyir |
| **5. Şikayətlər və TTL Təmizləmə Monitorinqi** | İstifadəçi şikayətləri növbəsi (`OPEN / REVIEWING / ACTIONED / REJECTED`), gecə 04:00 TTL təmizləmə cron-unun statusu | Bütün moderasiya qərarları audit jurnalına yazılır |

**Sabit qalan sistem qaydaları (paneldən dəyişdirilmir):**
- Azad mətn və ya şəkil/video yükləməsi qadağandır (yalnız sistem nailiyyətləri və `Sual Bankı` sualları).
- 5 reaksiya kodu (`CELEBRATE`, `HIGH_FIVE`, `SUPPORT`, `HUNDRED`, `LOVE`).
- Şərhlərdə URL/HTML qadağası və yalnız qarşılıqlı dostlar (`isFollowing && followsMe`) qaydası.

---

## 3. Backend Dəyişiklikləri

### 3.1. Əlavə DB Cədvəlləri

```sql
-- 1. Lent qlobal ayarları və anti-spam limitləri (tək sətirli konfiqurasiya)
CREATE TABLE social_feed_settings (
    id                         SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    feed_ttl_days              INT NOT NULL DEFAULT 7 CHECK (feed_ttl_days BETWEEN 3 AND 30),
    share_question_enabled     BOOLEAN NOT NULL DEFAULT TRUE,
    daily_share_limit          INT NOT NULL DEFAULT 3 CHECK (daily_share_limit BETWEEN 0 AND 20),
    comments_enabled           BOOLEAN NOT NULL DEFAULT TRUE,
    comment_max_length         INT NOT NULL DEFAULT 140 CHECK (comment_max_length BETWEEN 40 AND 280),
    max_comments_per_post      INT NOT NULL DEFAULT 3 CHECK (max_comments_per_post BETWEEN 1 AND 10),
    daily_question_bonus_xp    INT NOT NULL DEFAULT 10 CHECK (daily_question_bonus_xp BETWEEN 0 AND 100),
    shared_question_bonus_xp   INT NOT NULL DEFAULT 0 CHECK (shared_question_bonus_xp BETWEEN 0 AND 50),
    max_following_count        INT NOT NULL DEFAULT 500 CHECK (max_following_count BETWEEN 50 AND 2000),
    enabled_post_types_json    JSONB NOT NULL DEFAULT '["STREAK_MILESTONE","LEAGUE_PROMOTION","PERFECT_QUIZ","WEEKLY_XP","MEDAL_EARNED","DAILY_QUESTION","SHARED_QUESTION"]'::jsonb,
    streak_milestones_json     JSONB NOT NULL DEFAULT '[3,7,14,30,50,100,180,365]'::jsonb,
    weekly_xp_milestones_json  JSONB NOT NULL DEFAULT '[500,1000,2500]'::jsonb,
    updated_by                 UUID NULL,
    updated_at                 TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Günün sualı planlaması (istiqamət + tarix üzrə)
CREATE TABLE social_daily_question_schedule (
    id             UUID PRIMARY KEY,
    track_id       UUID NOT NULL,
    publish_date   DATE NOT NULL, -- Asia/Baku təqvim günü
    question_id    UUID NOT NULL,
    bonus_xp       INT NULL,      -- NULL olduqda global daily_question_bonus_xp tətbiq olunur
    published_post UUID NULL,     -- dərc olunduqda social_posts.id yazılır
    created_by     UUID NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (track_id, publish_date)
);

-- 3. Sosial şikayətlər növbəsi
CREATE TABLE social_reports (
    id             UUID PRIMARY KEY,
    reporter_id    UUID NOT NULL,
    target_user_id UUID NOT NULL,
    post_id        UUID NULL,
    comment_id     UUID NULL,
    reason_code    VARCHAR(32) NOT NULL, -- SPAM | HARASSMENT | INAPPROPRIATE | CHEATING | OTHER
    note           VARCHAR(300) NULL,
    status         VARCHAR(16) NOT NULL DEFAULT 'OPEN', -- OPEN | REVIEWING | ACTIONED | REJECTED
    resolved_by    UUID NULL,
    resolved_note  TEXT NULL,
    resolved_at    TIMESTAMPTZ NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_social_reports_status ON social_reports (status, created_at DESC);

-- 4. İstifadəçiyə müvəqqəti paylaşım / şərh qadağası
CREATE TABLE social_posting_bans (
    user_id        UUID PRIMARY KEY,
    reason         TEXT NOT NULL,
    expires_at     TIMESTAMPTZ NULL, -- NULL = müddətsiz
    created_by     UUID NOT NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. Gecə 04:00 TTL təmizləmə icra jurnalı
CREATE TABLE social_cleanup_runs (
    id               UUID PRIMARY KEY,
    status           VARCHAR(16) NOT NULL, -- COMPLETED | FAILED
    deleted_posts    INT NOT NULL DEFAULT 0,
    deleted_comments INT NOT NULL DEFAULT 0,
    deleted_reactions INT NOT NULL DEFAULT 0,
    error_message    TEXT NULL,
    started_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    finished_at      TIMESTAMPTZ NULL
);

-- 6. Admin əməliyyatlarının audit jurnalı
CREATE TABLE social_admin_audit_logs (
    id             UUID PRIMARY KEY,
    admin_user_id  UUID NOT NULL,
    action         VARCHAR(40) NOT NULL, -- UPDATE_SETTINGS | HIDE_POST | RESTORE_POST | DELETE_COMMENT | RESOLVE_REPORT | BAN_POSTING | UNBAN_POSTING | SCHEDULE_DAILY_Q
    target_type    VARCHAR(30) NOT NULL,
    target_id      VARCHAR(80) NOT NULL,
    reason         TEXT NULL,
    before_json    JSONB NULL,
    after_json     JSONB NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

### 3.2. Admin API Müqaviləsi

Bütün endpoint-lər `ROLE_SUPER_ADMIN`, `ROLE_GAME_ADMIN` və ya `ROLE_MODERATOR` icazəsi tələb edir (`Authorization: Bearer <adminAccessToken>`). Ayarların dəyişdirilməsi yalnız `ROLE_SUPER_ADMIN` / `ROLE_GAME_ADMIN` üçündür.

#### 1) Lent ayarlarını oxumaq və yeniləmək
- `GET /api/v1/admin/social/settings`
- `PUT /api/v1/admin/social/settings`
```json
{
  "feedTtlDays": 7,
  "shareQuestionEnabled": true,
  "dailyShareLimit": 3,
  "commentsEnabled": true,
  "commentMaxLength": 140,
  "maxCommentsPerPost": 3,
  "dailyQuestionBonusXp": 10,
  "sharedQuestionBonusXp": 0,
  "maxFollowingCount": 500,
  "enabledPostTypes": [
    "STREAK_MILESTONE",
    "LEAGUE_PROMOTION",
    "PERFECT_QUIZ",
    "WEEKLY_XP",
    "MEDAL_EARNED",
    "DAILY_QUESTION",
    "SHARED_QUESTION"
  ],
  "streakMilestones": [3, 7, 14, 30, 50, 100, 180, 365],
  "weeklyXpMilestones": [500, 1000, 2500]
}
```
- Yeniləndikdə Redis konfiqurasiya keşi dərhal silinir və `social_admin_audit_logs` cədvəlinə yazılır.

#### 2) Paylaşımların və şərhlərin moderasiyası
- `GET /api/v1/admin/social/posts?trackId={uuid}&type={SHARED_QUESTION}&authorId={uuid}&hidden={false}&reportedOnly={true}&page=0&size=20`
  - Paylaşımların siyahısını (`id`, `type`, `author`, `title`, `kudosCount`, `commentCount`, `reportCount`, `isHidden`, `createdAt`, `expiresAt`) qaytarır.
- `POST /api/v1/admin/social/posts/{postId}/hide` — `{ "reason": "Təkrarlanan spam" }` → `is_hidden = true`, müəllif və izləyicilərin ilk səhifə keşindən dərhal çıxarılır.
- `POST /api/v1/admin/social/posts/{postId}/restore` — `{ "reason": "Yanlış şikayət" }` → `is_hidden = false`.
- `GET /api/v1/admin/social/posts/{postId}/comments` — postun bütün şərhləri.
- `DELETE /api/v1/admin/social/comments/{commentId}` — `{ "reason": "Uyğunsuz ifadə" }` → şərhi silir, `comment_count` azaldılır, auditə yazılır.

#### 3) İstifadəçiyə paylaşım / şərh qadağası
- `POST /api/v1/admin/social/users/{userId}/posting-ban`
  - Sorğu: `{ "reason": "Ardıcıl uyğunsuz şərhlər", "durationHours": 72 }` (`durationHours: null` → müddətsiz).
  - Qadağalı istifadəçi `share-question` və `POST /comments` çağıranda `403 POSTING_BANNED` alır (amma dərs və testlərini normal davam etdirir).
- `DELETE /api/v1/admin/social/users/{userId}/posting-ban` — qadağanı aradan qaldırır.

#### 4) Şikayət növbəsi
- `GET /api/v1/admin/social/reports?status={OPEN}&page=0&size=20`
- `PUT /api/v1/admin/social/reports/{reportId}`
```json
{
  "status": "ACTIONED",
  "hideTarget": true,
  "banTargetHours": 24,
  "resolvedNote": "Şərh silindi və 24 saatlıq məhdudiyyət qoyuldu"
}
```
- `hideTarget = true` olduqda eyni tranzaksiyada əlaqəli post gizlədilir və ya şərh silinir.

#### 5) Günün sualı (`DAILY_QUESTION`) planlaması
- `GET /api/v1/admin/social/daily-questions?trackId={uuid}&from={2026-12-29}&to={2027-01-15}`
- `POST /api/v1/admin/social/daily-questions`
```json
{
  "trackId": "track-uuid",
  "publishDate": "2026-12-30",
  "questionId": "q-901",
  "bonusXp": 10
}
```
- Yalnız `publishDate > today(Asia/Baku)` və `PUBLISHED` statuslu suallar üçün icazə verilir (`400` / `409` əks halda).
- `DELETE /api/v1/admin/social/daily-questions/{scheduleId}` — hələ dərc olunmamış planı ləğv edir.

#### 6) TTL Təmizləmə monitorinqi
- `GET /api/v1/admin/social/cleanup-runs?limit=14` — son 14 günün gecə 04:00 təmizləmə nəticələrini qaytarır.

---

## 4. Admin Panel (Frontend UI) Dəyişiklikləri

Mövcud `Oyunlaşdırma → Sosial lent` bölməsi aşağıdakı **4 tab** strukturunda yenilənməlidir:

### Tab 1: `Paylaşımlar & Moderasiya`
- **Filtrlər:** `İstiqamət`, `Paylaşım növü` (`Hamısı`, `Paylaşılan sual`, `Günün sualı`, `Seriya`, `Liqa`, `İdeal test`, `Medal`), `Yalnız şikayət olunanlar` (toggle), `Status` (`Aktiv` / `Gizli`), istifadəçi axtarışı.
- **Cədvəl:** `Müəllif`, `Növ`, `Başlıq / Sual önizləməsi`, `Reaksiya`, `Şərh`, `Şikayət sayı`, `Tarix / Bitmə`, `Əməliyyatlar`.
- **Əməliyyatlar:**
  - `Şərhlərə bax` (drawer açılır, hər şərhin yanında `Sil` düyməsi).
  - `Gizlət` / `Bərpa et` (təsdiq modalı + məcburi `Səbəb`).
  - `İstifadəçiyə məhdudiyyət qoy` (24 saat / 72 saat / 7 gün / Müddətsiz + `Səbəb`).

### Tab 2: `Şikayətlər`
- Status filtrləri: `Açıq`, `Baxılır`, `Tədbir görüldü`, `Rədd edildi`.
- Hər şikayət kartında hədəf post/şərhin məzmunu birbaşa görünür və 2 sürətli düymə olur:
  - **`Gizlət və bağla`** (təsdiq modalı ilə postu gizlədir/şərhi silir, istəyə görə 24s qadağa qoyur).
  - **`Rədd et`** (qeyd ilə şikayəti bağlayır).

### Tab 3: `Günün sualı cədvəli`
- `İstiqamət` seçimi + 14 günlük təqvim/siyahı görünüşü.
- Dərc olunmuş günlər kilidli (`Dərc edilib` nişanı + neçə nəfərin cavabladığı), gələcək günlərdə **`Sual seç`** düyməsi (`Sual Bankı` axtarış modalı ilə sual seçimi və önizləməsi).

### Tab 4: `Ayarlar & Limitlər`
- **Kart 1 — Kill-switch və Anti-spam limitləri:** `Sual paylaşımı aktivdir`, `Şərhlər aktivdir`, gündəlik paylaşım limiti, şərh simvol limiti, post başına maks şərh, `TTL (gün)`, `Günün sualı XP`, `Paylaşılan sual XP`, maks izləmə sayı.
- **Kart 2 — Avtomatik paylaşım növləri və hədlər:** Hər `type` üçün aç/bağla switch-i, seriya hədləri (`3, 7, 14, 30...`) və həftəlik XP hədləri (`500, 1000, 2500`).
- **Kart 3 — Sistem sağlamlığı (TTL Təmizləmə):** Son 7 günün gecə 04:00 silinmə statusu (`Tamamlandı / Xəta`, silinən post/şərh sayı).

---

## 5. Qəbul Meyarları (Acceptance Criteria)

### Backend
1. Admin `commentsEnabled = false` və ya `shareQuestionEnabled = false` etdikdə mobil API dərhal müvafiq yazma sorğularını bloklayır (`403 FEATURE_DISABLED`).
2. Post gizlədildikdə (`POST .../hide`) Redis keşi təmizlənir və həmin post `GET /api/v1/social/feed` və `GET /api/v1/social/posts/{postId}` cavablarından dərhal çıxır.
3. Şikayət `hideTarget = true` ilə bağlandıqda şikayət statusu və post/şərhin gizlədilməsi tək tranzaksiyada icra olunur.
4. `posting-ban` almış istifadəçi testlərini normal həll edə bilir, amma sual paylaşa və şərh yaza bilmir (`403 POSTING_BANNED`).
5. Keçmiş və ya bugünkü tarix üçün `DAILY_QUESTION` planlama sorğusu `400/409` ilə rədd edilir.
6. Bütün moderasiya və konfiqurasiya dəyişiklikləri `social_admin_audit_logs` cədvəlinə `before_json` / `after_json` və `reason` ilə yazılır.

### Admin Panel (Frontend)
7. `Oyunlaşdırma → Sosial lent` altında 4 tabın hamısı işləyir; gizlətmə, şərh silmə və qadağa əməliyyatları səbəb sahəsi olmadan göndərilmir.
8. Şikayətlər tabında "Gizlət və bağla" basıldıqda siyahı yenilənir və əlaqəli paylaşım `Paylaşımlar` tabında `Gizli` görünür.
9. `Ayarlar & Limitlər` tabında edilən dəyişikliklər səhifə yeniləndikdən sonra saxlanılmış halda görünür.
