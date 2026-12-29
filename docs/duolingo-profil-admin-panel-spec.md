# HazırOl · Duolingo Tipli Profil — Admin Panel və Backend İdarəetmə Sənədi

**Tarix:** 29 dekabr 2026  
**Əlaqəli əsas sənəd:** `docs/duolingo-profil-backend-admin-spec.md`  
**Əhatə dairəsi:** Backend (Admin API + DB konfiqurasiya/media/audit) və Admin Panel (Frontend UI)  
**API Prefiksi:** `/api/v1/admin/gamification` və `/api/v1/admin/social`  
**Vaxt qurşağı:** Bakı vaxtı (`Asia/Baku`, `UTC+4`)

---

## 1. Məqsəd

Bu sənəd HazırOl-un Duolingo tipli **Profil** bölməsinin **Admin Paneldən (`Oyunlaşdırma → Profil & Nişanlar`)** tam idarə olunması — aylıq çağırış nişanlarının yaradılması, hibrid görsel yüklənməsi (`iconKey` lokal + CDN `imageUrl`), nailiyyət kataloqunun pillə/mükafat redaktəsi, ortaq seriya limitlərinin tənzimlənməsi və istifadəçi dəstək/audit əməliyyatları üçün backend və frontend tələblərini müəyyən edir.

---

## 2. İdarəetmə Çərçivəsi (Nə idarə olunur, nə sabit qalır?)

| Bölmə | Admin paneldən idarə olunanlar | Tətbiq qaydası |
| :--- | :--- | :--- |
| **1. Aylıq Çağırış Nişanları** | Ay (`YYYY-MM`), başlıq, təsvir, **CDN görseli (`imageUrl`)** + fallback `iconKey`, aksent rəngi, hədəf xal (defolt `30`), almaz mükafatı (defolt `50`), aktiv/deaktiv statusu | Yeni ay başlamadan planlana bilər; cari ayın görseli/mətni dərhal yenilənir, hədəf xalı yalnız başlamamış aylarda dəyişdirilir |
| **2. Nailiyyət Kataloqu & Görsellər** | Pillə hədləri (`targets[]`), hər pillənin almaz mükafatı, başlıq/təsvir, görünürlük (`isActive`), əsas nailiyyətlərdə lokal `iconKey`, yeni əlavə olunanlarda **CDN `imageUrl`** | Redis kataloq keşi 30 san içində yenilənir; mövcud istifadəçilərin qazanılmış pilləsi geri alınmır |
| **3. Ortaq Seriya (Friend Streaks)** | `friendStreaksEnabled` (aç/bağla), `maxActiveFriendStreaks` (defolt `5`), `dailyNudgeLimit` (defolt `1`), dürtmə (Nudge) push şablon mətni, `friendsRankingLimit` (defolt `50`) | Dərhal qüvvəyə minir |
| **4. İstifadəçi Dəstəyi & Audit** | İstifadəçinin `rankTier`, `top3Finishes`, aylıq nişan proqresi və aktiv ortaq seriyalarına baxış; texniki nasazlıq halında əl ilə nişan vermə / ortaq seriya bərpası | Səbəb (`reason`) məcburidir; hər əməliyyat `profile_admin_audit_logs` cədvəlinə yazılır |

**Sabit qalan sistem qaydaları (paneldən dəyişdirilmir):**
- **Hibrid görsel strategiyası:** Mobil tətbiqdəki 47 sabit nailiyyət və şəxsi rekord SVG-si (`assets/icons/achievements/`) lokal qalır (`imageUrl: null`); yalnız aylıq nişanlar və sonradan əlavə olunan yeni nailiyyətlər CDN-dən (`imageUrl`) yüklənir.
- **Həftəlik liqa mənbəyi:** Profil ekranı liqanı `totalXp`-dən deyil, birbaşa həftəlik koqort `rankTier` sahəsindən göstərir.
- **Ortaq seriya təhlükəsizliyi:** Yalnız qarşılıqlı izləyən (mutual follow) istifadəçilər ortaq seriya başlada bilər.

---

## 3. Backend Dəyişiklikləri

### 3.1. Əlavə DB Cədvəlləri

```sql
-- 1. Aylıq çağırış nişanları kataloqu
CREATE TABLE monthly_challenges (
    id              UUID PRIMARY KEY,
    year_month      CHAR(7) NOT NULL UNIQUE, -- məs: '2027-01' (Asia/Baku)
    title           VARCHAR(80) NOT NULL,
    description     VARCHAR(240) NOT NULL,
    icon_key        VARCHAR(64) NULL,        -- lokal fallback açarı
    image_url       TEXT NOT NULL,           -- CDN URL (SVG / PNG / WebP)
    accent_color    CHAR(7) NOT NULL DEFAULT '#FF8D22',
    target_points   INT NOT NULL DEFAULT 30 CHECK (target_points BETWEEN 5 AND 200),
    reward_diamonds INT NOT NULL DEFAULT 50 CHECK (reward_diamonds BETWEEN 0 AND 500),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_by      UUID NOT NULL,
    updated_by      UUID NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Server əsaslı nailiyyət kataloqu
CREATE TABLE achievement_catalog (
    code                 VARCHAR(64) PRIMARY KEY, -- dəyişməz açar (məs: STREAK_MASTER)
    title                VARCHAR(80) NOT NULL,
    description_template VARCHAR(240) NOT NULL,
    icon_key             VARCHAR(64) NOT NULL,    -- lokal SVG açarı (məs: ach_streak)
    image_url            TEXT NULL,               -- NULL = lokal SVG, dolu = CDN fallback/yeni nişan
    targets_json         JSONB NOT NULL,          -- məs: [3, 7, 14, 30, 100]
    rewards_json         JSONB NOT NULL,          -- məs: [10, 15, 25, 40, 100]
    sort_order           INT NOT NULL DEFAULT 0,
    is_active            BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by           UUID NULL,
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Ortaq seriya və profil sosial ayarları (tək sətirli konfiqurasiya)
CREATE TABLE profile_gamification_settings (
    id                        SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    friend_streaks_enabled    BOOLEAN NOT NULL DEFAULT TRUE,
    max_active_friend_streaks INT NOT NULL DEFAULT 5 CHECK (max_active_friend_streaks BETWEEN 1 AND 15),
    daily_nudge_limit         INT NOT NULL DEFAULT 1 CHECK (daily_nudge_limit BETWEEN 0 AND 5),
    nudge_push_template       VARCHAR(160) NOT NULL DEFAULT '{name} səni bugünkü məşqə çağırır — ortaq seriyanızı qoruyun!',
    friends_ranking_limit     INT NOT NULL DEFAULT 50 CHECK (friends_ranking_limit BETWEEN 10 AND 100),
    updated_by                UUID NULL,
    updated_at                TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Profil admin əməliyyatlarının audit jurnalı
CREATE TABLE profile_admin_audit_logs (
    id             UUID PRIMARY KEY,
    admin_user_id  UUID NOT NULL,
    action         VARCHAR(48) NOT NULL, -- UPLOAD_ASSET | UPSERT_MONTHLY_CHALLENGE | UPDATE_ACHIEVEMENT | UPDATE_FRIEND_STREAK_SETTINGS | GRANT_MONTHLY_BADGE | RESTORE_FRIEND_STREAK
    target_type    VARCHAR(32) NOT NULL,
    target_id      VARCHAR(80) NOT NULL,
    reason         TEXT NULL,
    before_json    JSONB NULL,
    after_json     JSONB NULL,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_profile_admin_audit_created ON profile_admin_audit_logs (created_at DESC);
```

### 3.2. Admin API Müqaviləsi

Bütün endpoint-lər `ROLE_SUPER_ADMIN` və ya `ROLE_GAME_ADMIN` icazəsi tələb edir (`Authorization: Bearer <adminAccessToken>`). Yalnız oxuma və istifadəçi dəstəyi (`GET .../profile-gamification`) `ROLE_SUPPORT` üçün də açıq ola bilər.

#### 1) Nişan görseli yükləmək (CDN Upload)
- `POST /api/v1/admin/gamification/assets/upload` (`multipart/form-data`, sahə: `file`, `category`: `MONTHLY_BADGE | ACHIEVEMENT`)
- **Validasiya:**
  - İcazə verilən formatlar: `image/svg+xml`, `image/png`, `image/webp`.
  - Maksimum fayl ölçüsü: **256 KB** (mobil keş və sürət üçün).
  - SVG yükləndikdə `<script>`, `onload`/`onclick` event handler-ləri və xarici `xlink:href` bloklanır (XSS qoruması).
- **Cavab:**
```json
{
  "assetId": "ast_01j...",
  "imageUrl": "<CDN_BASE_URL>/gamification/badges/2027-01-a9f3c1.webp",
  "contentType": "image/webp",
  "sizeBytes": 34812
}
```
- CDN faylları məzmun hash-i ilə saxlanır və `Cache-Control: public, max-age=31536000, immutable` başlığı ilə paylanır.

#### 2) Aylıq Çağırış Nişanları (CRUD)
- `GET /api/v1/admin/gamification/monthly-challenges?year=2027`
  - Hər ay üçün konfiqurasiya + `unlockedUsersCount` və `claimedUsersCount` statistikası qaytarır.
- `POST /api/v1/admin/gamification/monthly-challenges`
```json
{
  "yearMonth": "2027-01",
  "title": "Yanvar Çağırışı",
  "description": "Ay ərzində 30 tapşırıq xalı topla və Yanvar nişanını qazan.",
  "iconKey": "ach_goal",
  "imageUrl": "<CDN_BASE_URL>/gamification/badges/2027-01-a9f3c1.webp",
  "accentColor": "#FF8D22",
  "targetPoints": 30,
  "rewardDiamonds": 50,
  "isActive": true
}
```
- `PUT /api/v1/admin/gamification/monthly-challenges/{id}` — Başlamış cari ayda `targetPoints` dəyişdirilərsə `409 CHALLENGE_ALREADY_STARTED` qaytarılır (görsel, başlıq, təsvir və aktivlik yenilənə bilər).

#### 3) Nailiyyət Kataloqu (CRUD)
- `GET /api/v1/admin/gamification/achievements`
- `POST /api/v1/admin/gamification/achievements` (yeni nailiyyət əlavə etmək — `imageUrl` məcburidir ki, köhnə mobil versiyalarda da görünsün)
- `PUT /api/v1/admin/gamification/achievements/{code}`
```json
{
  "title": "Seriya ustası",
  "descriptionTemplate": "Ardıcıl {target} gün məşq et",
  "iconKey": "ach_streak",
  "imageUrl": null,
  "targets": [3, 7, 14, 30, 100],
  "rewards": [10, 15, 25, 40, 100],
  "sortOrder": 1,
  "isActive": true
}
```
- Yeniləndikdə Redis `gamification:achievements:catalog` keşi dərhal silinir.

#### 4) Ortaq Seriya & Profil Ayarları
- `GET /api/v1/admin/social/friend-streaks/config`
- `PUT /api/v1/admin/social/friend-streaks/config`
```json
{
  "friendStreaksEnabled": true,
  "maxActiveFriendStreaks": 5,
  "dailyNudgeLimit": 1,
  "nudgePushTemplate": "{name} səni bugünkü məşqə çağırır — ortaq seriyanızı qoruyun!",
  "friendsRankingLimit": 50
}
```

#### 5) İstifadəçi Dəstəyi & Bərpa
- `GET /api/v1/admin/users/{userId}/profile-gamification` — `rankTier`, `top3Finishes`, aktiv ortaq seriyalar, aylıq nişan proqresi və qazanılmış nailiyyətlər.
- `POST /api/v1/admin/users/{userId}/monthly-badges/{challengeId}/grant` — `{ "reason": "Texniki xəta səbəbindən bərpa" }` (idempotent).
- `POST /api/v1/admin/users/{userId}/friend-streaks/{streakId}/restore` — `{ "streakDays": 14, "reason": "Server nasazlığı səbəbindən bərpa" }`.
- `GET /api/v1/admin/gamification/audit-logs?action=&page=0&size=20`.

---

## 4. Admin Panel (Frontend UI) Dəyişiklikləri

Admin panel menyusunda **`Oyunlaşdırma → Profil & Nişanlar`** bölməsi aşağıdakı **4 tab** strukturunda hazırlanmalıdır:

### Tab 1: `Aylıq Nişanlar`
- **Görünüş:** İl seçicisi (`2026`, `2027`) + 12 aylıq kart/cədvəl (`Ay`, `Görsel önizləməsi`, `Başlıq`, `Hədəf xal`, `Almaz`, `Qazanan sayı`, `Status`, `Redaktə et`).
- **Yarat / Redaktə Modalı:**
  - **Görsel Yükləyici (Drag & Drop):** SVG / PNG / WebP seçimi (`≤ 256 KB`), yükləndikdən sonra həm **Açıq (Light)**, həm **Tünd (Dark)** fonda canlı önizləmə.
  - **Fallback `iconKey` seçimi:** Şəbəkə xətası halında göstəriləcək lokal ikon siyahısı.
  - Başlamış cari ayda `Hədəf xal` sahəsi kilidli (`disabled`) göstərilir və izah tooltip-i çıxır.

### Tab 2: `Nailiyyət Kataloqu`
- **Cədvəl:** `Kod`, `Görsel mənbəyi` (`Lokal SVG` və ya `CDN`), `Başlıq`, `Pillə hədləri`, `Mükafatlar`, `Status`, `Əməliyyat`.
- **Redaktə Drawer-i:**
  - Pillə hədlərini (`targets[]`) və almaz mükafatlarını (`rewards[]`) cərgə-cərgə redaktə etmək (artan sıra validasiyası ilə).
  - Sabit nailiyyətlərdə `Lokal SVG istifadə et (tövsiyə olunur)` seçimi aktiv olur (`imageUrl: null`); yeni əlavə olunan nailiyyətlərdə isə CDN görsel yükləməsi açılır.

### Tab 3: `Ortaq Seriya & Profil Ayarları`
- **Kart 1 — Ortaq Seriya (Friend Streaks):** `Aktivdir` switch-i, `Maksimum aktiv dost seriyası` (1–15), `Gündəlik dürtmə (Nudge) limiti` (0–5), `Push bildiriş şablonu` (`{name}` dəyişəni ilə canlı önizləmə).
- **Kart 2 — Dostlar Sıralaması:** `Maksimum sıralama sayı` (10–100) və keş yeniləmə məlumatı.

### Tab 4: `İstifadəçi Dəstəyi & Audit`
- İstifadəçi axtarışı (`email`, `username` və ya `UUID`) → istifadəçinin `rankTier`, `top3Finishes`, aktiv ortaq seriyaları və cari aylıq nişan proqresi açılır.
- Hər aylıq nişanın yanında **`Nişanı bərpa et`**, ortaq seriyanın yanında **`Seriyanı bərpa et`** düyməsi (təsdiq modalı + məcburi `Səbəb`).
- Aşağıda filtrlənə bilən **Audit Jurnalı** cədvəli (`Admin`, `Əməliyyat`, `Hədəf`, `Səbəb`, `Tarix`).

---

## 5. Qəbul Meyarları (Acceptance Criteria)

### Backend
1. `POST /api/v1/admin/gamification/assets/upload` 256 KB-dan böyük faylları və içində `<script>` olan SVG-ləri `400 INVALID_ASSET` ilə rədd edir; uğurlu fayllar `immutable` CDN URL qaytarır.
2. Cari ay başladıqdan sonra `monthly_challenges.target_points` dəyişmə cəhdi `409` ilə bloklanır, amma `imageUrl` və `title` yenilənə bilir.
3. Nailiyyət kataloqu yeniləndikdə Redis keşi dərhal təmizlənir və `GET /api/v1/gamification/achievements` yeni pillə/mükafatları qaytarır.
4. `friendStreaksEnabled = false` olduqda yeni ortaq seriya dəvətləri `403 FEATURE_DISABLED` qaytarır.
5. Bütün konfiqurasiya və əl ilə bərpa əməliyyatları `profile_admin_audit_logs` cədvəlinə `before_json` / `after_json` və `reason` ilə yazılır.

### Admin Panel (Frontend)
6. `Oyunlaşdırma → Profil & Nişanlar` altında 4 tabın hamısı işləyir; görsel yükləyici həm Light, həm Dark fonda önizləmə göstərir.
7. Sabit nailiyyətlərdə `Lokal SVG` seçimi qorunur; yeni nailiyyət yaradarkən CDN görseli yüklənmədən saxlama düyməsi aktiv olmur.
8. İstifadəçi dəstəyi bölməsində nişan və ya ortaq seriya bərpası `Səbəb` sahəsi boş olduqda göndərilmir və icradan sonra Audit Jurnalında dərhal görünür.
