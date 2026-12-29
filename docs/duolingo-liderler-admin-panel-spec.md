# HazırOl · Duolingo Tipli Liqalar — Admin Panel və Backend İdarəetmə Sənədi

**Tarix:** 29 dekabr 2026  
**Əlaqəli əsas sənəd:** `docs/duolingo-liderler-backend-spec.md`  
**Əhatə dairəsi:** Backend (Admin API + DB konfiqurasiya/audit) və Admin Panel (Frontend UI)  
**API Prefiksi:** `/api/v1/admin/leagues`  
**Vaxt qurşağı:** Bakı vaxtı (`Asia/Baku`, `UTC+4`)

---

## 1. Məqsəd və Köhnə Admin Panel Hissələrinin Ləğvi

Bu sənəd yeni Duolingo tipli həftəlik liqa sisteminin **Admin Paneldən idarə olunması** üçün həm backend, həm də admin panel frontend komandalarının etməli olduğu dəyişiklikləri müəyyən edir.

### Silinməli / Əvəz edilməli köhnə hissələr
1. **`Oyunlaşdırma → Liqa hədləri` (`Hədləri dəyiş`)** ekranı və ümumi XP (`totalXp`) əsaslı liqa hədləri API-ləri tamamilə silinir.
2. **`Oyunlaşdırma → Reytinq`** bölməsindəki köhnə dövr tabları (`Günlük`, `Aylıq`, `İllik`, `Bütün dövr`) silinir; yerinə yalnız **Həftəlik Liqalar (Qruplar)** idarəetməsi gəlir.
3. **`İstifadəçilər → İstifadəçi profili`** ekranındakı `LİQA` sahəsi artıq ümumi XP-dən hesablanmır — `user_league_state.current_tier` dəyərini göstərir və admin üçün **"Liqanı dəyiş"** əməliyyatı əlavə olunur.

---

## 2. İdarəetmə Çərçivəsi (Nə idarə olunur, nə sabit qalır?)

| Bölmə | Admin paneldən idarə olunanlar | Tətbiq qaydası |
| :--- | :--- | :--- |
| **1. Liqa qaydaları (10 pillə)** | Hər liqa üçün qrup ölçüsü (`cohortSize`, default `30`), yüksəlmə zonası (`promotionZoneSize`), düşmə zonası (`demotionZoneSize`), Top-3 almaz mükafatları (`1 / 2 / 3`-cü yer) | Dəyişikliklər cari açıq qrupları pozmamaq üçün **növbəti həftədən** qüvvəyə minir |
| **2. Qoşulma və Matchmaking** | Minimum fərqli test sayı (`requiredQuizzesForEligibility`, default `2`), aktivlik qruplarının XP hədləri (`LOW / MEDIUM / HIGH`) | Yeni qrupa qoşulmalarda dərhal tətbiq olunur |
| **3. “Cütünü tap” (`PairChallenge`)** | Mini-oyunu aktiv/deaktiv etmək (`enabled`), enerji xərci (`energyCost`), səviyyə XP-ləri (`levelXp`), giriş animasiyası (`entranceAnimationEnabled`) | Dərhal qüvvəyə minir; artıq başlamış cəhdlərə təsir etmir |
| **4. Canlı qruplar və Moderasiya** | Cari həftənin qruplarına (`cohorts`) istiqamət/liqa üzrə baxış, şübhəli/anti-cheat istifadəçini qrupdan çıxarmaq (`shadow-flag` seçimi ilə), istifadəçinin liqasını əl ilə dəyişmək | Səbəb (`reason`) məcburidir; bütün əməliyyatlar audit jurnalına yazılır |
| **5. Yekunlaşdırma (Settlement) & Arxiv** | Bazar ertəsi 00:00 cron statusuna baxış, xəta olduqda təhlükəsiz (idempotent) yenidən başlatma, keçmiş həftələrin podium arxivi | Yalnız `FAILED` və ya `PARTIAL` həftələr yenidən başladıla bilər |

**Sabit qalan qaydalar (paneldən dəyişdirilmir):**
- 10 liqa kodu və ardıcıllığı (`BRONZE` → `IZI`) — mobil tətbiqin ikon/rəng xəritəsi bunlara bağlıdır.
- Həftəlik sıfırlanma vaxtı (Bazar ertəsi 00:00, `Asia/Baku`).
- Maksimum `±1` pillə yüksəlmə/düşmə qaydası (`BRONZE`-da düşmə `0`, `IZI`-də yüksəlmə `0`).
- Bərabər XP sıralaması (`weekly_xp DESC, last_xp_at ASC, user_id ASC`).

---

## 3. Backend Dəyişiklikləri

### 3.1. Əlavə DB Cədvəlləri və Snapshot Qaydası

> **Vacib (Snapshot qaydası):** Əsas sənəddəki `league_cohorts` cədvəlinə `promotion_zone_size`, `demotion_zone_size`, `reward_rank_1`, `reward_rank_2`, `reward_rank_3` sütunları əlavə edilməlidir. Yeni qrup yaradıldıqda bu dəyərlər `league_tier_configs` cədvəlindən kopyalanır ki, adminin həftə ortasında etdiyi dəyişikliklər davam edən yarışı pozmasın.

```sql
-- 1. Hər liqa pilləsi üzrə dinamik konfiqurasiya
CREATE TABLE league_tier_configs (
    tier                VARCHAR(20) PRIMARY KEY, -- BRONZE .. IZI
    sort_order          INT NOT NULL UNIQUE,
    display_name_az     VARCHAR(40) NOT NULL,
    cohort_size         INT NOT NULL DEFAULT 30 CHECK (cohort_size BETWEEN 5 AND 100),
    promotion_zone_size INT NOT NULL CHECK (promotion_zone_size >= 0),
    demotion_zone_size  INT NOT NULL CHECK (demotion_zone_size >= 0),
    reward_rank_1       INT NOT NULL DEFAULT 0 CHECK (reward_rank_1 >= 0),
    reward_rank_2       INT NOT NULL DEFAULT 0 CHECK (reward_rank_2 >= 0),
    reward_rank_3       INT NOT NULL DEFAULT 0 CHECK (reward_rank_3 >= 0),
    updated_by          UUID NULL,
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (promotion_zone_size + demotion_zone_size < cohort_size)
);

-- 2. Qlobal liqa, matchmaking və PairChallenge ayarları (tək sətirli konfiqurasiya)
CREATE TABLE league_global_settings (
    id                               SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    required_quizzes_for_eligibility INT NOT NULL DEFAULT 2 CHECK (required_quizzes_for_eligibility >= 0),
    bucket_low_max_xp                INT NOT NULL DEFAULT 200 CHECK (bucket_low_max_xp >= 0),
    bucket_medium_max_xp             INT NOT NULL DEFAULT 800 CHECK (bucket_medium_max_xp > bucket_low_max_xp),
    pair_challenge_enabled           BOOLEAN NOT NULL DEFAULT TRUE,
    pair_challenge_energy_cost       INT NOT NULL DEFAULT 15 CHECK (pair_challenge_energy_cost >= 0),
    pair_challenge_level_xp          JSONB NOT NULL DEFAULT '[60,75,90,105,120,135,150,165,180]'::jsonb,
    pair_challenge_entrance_anim     BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by                       UUID NULL,
    updated_at                       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Həftəsonu yekunlaşdırma (Settlement) icra jurnalı
CREATE TABLE league_settlement_runs (
    id                UUID PRIMARY KEY,
    week_id           VARCHAR(10) NOT NULL UNIQUE,
    status            VARCHAR(16) NOT NULL, -- RUNNING | COMPLETED | PARTIAL | FAILED
    cohorts_total     INT NOT NULL DEFAULT 0,
    cohorts_settled   INT NOT NULL DEFAULT 0,
    users_promoted    INT NOT NULL DEFAULT 0,
    users_stayed      INT NOT NULL DEFAULT 0,
    users_demoted     INT NOT NULL DEFAULT 0,
    error_message     TEXT NULL,
    started_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    finished_at       TIMESTAMPTZ NULL
);

-- 4. Admin əməliyyatlarının audit jurnalı
CREATE TABLE league_admin_audit_logs (
    id                UUID PRIMARY KEY,
    admin_user_id     UUID NOT NULL,
    action            VARCHAR(40) NOT NULL, -- UPDATE_TIER_CONFIG | UPDATE_SETTINGS | REMOVE_MEMBER | OVERRIDE_TIER | RETRY_SETTLEMENT
    target_type       VARCHAR(30) NOT NULL, -- TIER | SETTINGS | COHORT_MEMBER | USER | SETTLEMENT
    target_id         VARCHAR(80) NOT NULL,
    reason            TEXT NULL,
    before_json       JSONB NULL,
    after_json        JSONB NULL,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

### 3.2. Admin API Müqaviləsi

Bütün endpoint-lər admin autentifikasiyası və `ROLE_SUPER_ADMIN` və ya `ROLE_GAME_ADMIN` rolu tələb edir (`Authorization: Bearer <adminAccessToken>`).

#### 1) Konfiqurasiyanı oxumaq
`GET /api/v1/admin/leagues/config`
- Cavab (`200 OK`): 10 liqa pilləsinin cədvəlini (`tiers`) və qlobal ayarları (`settings`) qaytarır.

```json
{
  "tiers": [
    {
      "tier": "BRONZE",
      "sortOrder": 1,
      "displayNameAz": "Bürünc",
      "cohortSize": 30,
      "promotionZoneSize": 15,
      "demotionZoneSize": 0,
      "rewardDiamonds": { "first": 20, "second": 15, "third": 10 },
      "updatedAt": "2026-12-29T10:00:00Z"
    }
  ],
  "settings": {
    "requiredQuizzesForEligibility": 2,
    "matchmakingBuckets": { "lowMaxXp": 200, "mediumMaxXp": 800 },
    "pairChallenge": {
      "enabled": true,
      "energyCost": 15,
      "levelXp": [60, 75, 90, 105, 120, 135, 150, 165, 180],
      "entranceAnimationEnabled": true
    }
  }
}
```

#### 2) Liqa pilləsini redaktə etmək
`PUT /api/v1/admin/leagues/config/tiers/{tier}`
```json
{
  "cohortSize": 30,
  "promotionZoneSize": 10,
  "demotionZoneSize": 5,
  "rewardDiamonds": { "first": 40, "second": 30, "third": 20 }
}
```
- **Validasiya:**
  - `cohortSize` 5–100 aralığında olmalıdır.
  - `BRONZE` üçün `demotionZoneSize == 0`, `IZI` üçün `promotionZoneSize == 0` məcburidir (əks halda `400 Bad Request`).
  - `promotionZoneSize + demotionZoneSize < cohortSize` şərti ödənməlidir.
- **Cavab (`200 OK`):** yenilənmiş konfiqurasiya + `"effectiveFrom": "NEXT_WEEK"`.
- Audit jurnalına `UPDATE_TIER_CONFIG` kimi yazılır (`before_json` / `after_json` ilə).

#### 3) Qoşulma, Matchmaking və “Cütünü tap” ayarlarını redaktə etmək
`PUT /api/v1/admin/leagues/config/settings`
```json
{
  "requiredQuizzesForEligibility": 2,
  "matchmakingBuckets": {
    "lowMaxXp": 200,
    "mediumMaxXp": 800
  },
  "pairChallenge": {
    "enabled": true,
    "energyCost": 15,
    "levelXp": [60, 75, 90, 105, 120, 135, 150, 165, 180],
    "entranceAnimationEnabled": true
  }
}
```
- **Validasiya:** `mediumMaxXp > lowMaxXp`, `levelXp` boş ola bilməz və bütün elementlər `> 0` olmalıdır.
- Audit jurnalına `UPDATE_SETTINGS` kimi yazılır.

#### 4) Canlı qruplara baxış (Monitorinq)
- `GET /api/v1/admin/leagues/cohorts?trackId={uuid}&weekId={2026-W53}&tier={GOLD}&status={OPEN}&page=0&size=20`
  - Qrupların siyahısını (`cohortId`, `trackId`, `weekId`, `tier`, `activityBucket`, `memberCount`, `maxMembers`, `status`, `topXp`, `createdAt`) qaytarır.
- `GET /api/v1/admin/leagues/cohorts/{cohortId}`
  - Qrup detalları + bütün üzvlərin sıralı siyahısı (`position`, `userId`, `displayName`, `username`, `weeklyXp`, `zone`, `shadowFlagged`, `joinedAt`).

#### 5) İstifadəçini qrupdan çıxarmaq (Anti-cheat / Moderasiya)
`POST /api/v1/admin/leagues/cohorts/{cohortId}/members/{userId}/remove`
```json
{
  "reason": "Anti-cheat: qeyri-təbii XP artımı",
  "applyShadowFlag": true
}
```
- `reason` boş ola bilməz (`400 Bad Request`).
- İstifadəçi cari həftənin qrupundan çıxarılır (`member_count` yenilənir), həmin həftə yüksəlmə/mükafat almır. `applyShadowFlag = true` olarsa anti-cheat bayrağı da qoyulur.
- Audit jurnalına `REMOVE_MEMBER` kimi yazılır.

#### 6) İstifadəçinin liqasını əl ilə dəyişmək (Dəstək)
`PUT /api/v1/admin/leagues/users/{userId}/tier`
```json
{
  "trackId": "track-uuid",
  "targetTier": "GOLD",
  "moveImmediately": false,
  "reason": "Texniki xəta səbəbindən istifadəçinin liqası bərpa edildi"
}
```
- `reason` boş ola bilməz (`400 Bad Request`).
- `user_league_state.current_tier` yenilənir.
- `moveImmediately = false` (default): dəyişiklik növbəti həftədən qüvvəyə minir.
- `moveImmediately = true`: istifadəçi cari həftənin köhnə qrupundan çıxarılır və növbəti XP ilə yeni liqada qrupa daxil olur.
- Audit jurnalına `OVERRIDE_TIER` kimi yazılır.

#### 7) Yekunlaşdırma (Settlement) monitorinqi və yenidən başlatma
- `GET /api/v1/admin/leagues/settlements?limit=12` — son həftələrin cron icra tarixçəsini (`weekId`, `status`, `cohortsTotal`, `cohortsSettled`, `usersPromoted`, `usersStayed`, `usersDemoted`, `errorMessage`, `startedAt`, `finishedAt`) qaytarır.
- `POST /api/v1/admin/leagues/settlements/{weekId}/retry` — yalnız `FAILED` və ya `PARTIAL` statuslu həftə üçün idempotent settlement job-unu yenidən işə salır (əks halda `409 Conflict`). Audit jurnalına `RETRY_SETTLEMENT` kimi yazılır.

#### 8) Keçmiş həftələrin podium arxivi
- `GET /api/v1/admin/leagues/podiums?trackId={uuid}&weekId={2026-W52}&tier={GOLD}&page=0&size=20` — seçilmiş həftə və liqa üzrə qrupların Top-3 qaliblərini (`cohortId`, `tier`, `top: [rank, userId, displayName, xp, rewardDiamonds]`) qaytarır.

---

## 4. Admin Panel (Frontend UI) Dəyişiklikləri

`Oyunlaşdırma` menyusu altında **`Liqalar`** səhifəsi aşağıdakı **4 tab** strukturunda qurulmalıdır:

### Tab 1: `Liqa qaydaları`
- 10 liqanı sıra ilə (`Bürünc` → `İzi`) göstərən redaktə olunan cədvəl:
  - Sütunlar: `Liqa` (ikon + ad), `Qrup ölçüsü`, `Yüksəlmə zonası`, `Düşmə zonası`, `1-ci / 2-ci / 3-cü yer (Almaz)`, `Əməliyyat (Redaktə et)`.
- **Redaktə modalı:**
  - `BRONZE` üçün `Düşmə zonası` sahəsi kilidli (`0`), `IZI` üçün `Yüksəlmə zonası` sahəsi kilidli (`0`) olmalıdır.
  - Real-time frontend validasiyası: `Yüksəlmə + Düşmə < Qrup ölçüsü`.
  - Yuxarıda məlumat xəbərdarlığı (info banner): *"Dəyişikliklər cari açıq qruplara təsir etmir, növbəti Bazar ertəsi 00:00-dan qüvvəyə minir."*

### Tab 2: `Ayarlar & Cütünü tap`
- **Kart 1 — Qoşulma və Matchmaking:**
  - `Qoşulma üçün minimum fərqli test sayı` (rəqəm sahəsi, default `2`).
  - `Aşağı aktivlik üst həddi (LOW max XP)` (default `200`).
  - `Orta aktivlik üst həddi (MEDIUM max XP)` (default `800`, `LOW`-dan böyük olmalıdır).
- **Kart 2 — “Cütünü tap” (`PairChallenge`):**
  - `Aktivdir` (toggle).
  - `Enerji xərci` (default `15`).
  - `Giriş animasiyası` (toggle).
  - `Səviyyə XP-ləri` (9 səviyyə üçün rəqəm sahələri; avtomatik cəmi — `Maksimum XP` hesablanıb göstərilir).
- `Yadda saxla` düyməsi → `PUT /api/v1/admin/leagues/config/settings`.

### Tab 3: `Canlı qruplar`
- **Filtrlər:** `İstiqamət` (Magistratura və s.), `Həftə` (default cari `weekId`), `Liqa` (`Hamısı` / `Bürünc`..`İzi`), `Status` (`OPEN / SETTLING / SETTLED`).
- **Qruplar cədvəli:** `Qrup ID`, `Liqa`, `Aktivlik (LOW/MED/HIGH)`, `Üzv sayı (məs. 28 / 30)`, `Lider XP`, `Status`, `Bax`.
- **Qrup detalları (Drawer / Modal):**
  - Üzvlərin siyahısı: `Sıra`, `İstifadəçi`, `Həftəlik XP`, `Zona` (yaşıl `Yüksəlmə`, boz `Təhlükəsiz`, qırmızı `Düşmə` nişanı), `Anti-cheat` işarəsi.
  - Hər sətirdə **`Qrupdan çıxar`** düyməsi → təsdiq modalı (`Səbəb` məcburi mətn sahəsi + `Shadow-flag tətbiq et` checkbox-ı).
- **İstifadəçi profili inteqrasiyası (`İstifadəçilər → Profil`):**
  - Mövcud `LİQA` kartının yanında **`Liqanı dəyiş`** düyməsi → modal (`İstiqamət`, `Yeni liqa`, `Dərhal tətbiq et / Növbəti həftədən`, məcburi `Səbəb`).

### Tab 4: `Yekunlaşdırma & Podium arxivi`
- **Yuxarı blok — Həftəsonu yekunlaşdırma (Settlement) jurnalı:**
  - Son 12 həftənin siyahısı: `Həftə`, `Status` (`Tamamlandı` / `Qismən` / `Xəta`), `Qruplar`, `Yüksələn / Qalan / Düşən`, `Vaxt`.
  - Yalnız `Xəta` (`FAILED`) və ya `Qismən` (`PARTIAL`) sətirlərində **`Yenidən başlat`** düyməsi görünür.
- **Aşağı blok — Podium arxivi:**
  - `İstiqamət`, `Həftə` və `Liqa` filtrləri ilə keçmiş həftələrin Top-3 qaliblərinin siyahısı.

---

## 5. Qəbul Meyarları (Acceptance Criteria)

### Backend
1. Admin `BRONZE` üçün `demotionZoneSize > 0` və ya `IZI` üçün `promotionZoneSize > 0` göndərdikdə `400 Bad Request` qayıdır.
2. `promotionZoneSize + demotionZoneSize >= cohortSize` olduqda `400 Bad Request` qayıdır.
3. Liqa pilləsi redaktə olunduqda cari açıq qrupların snapshot qaydaları dəyişmir, yalnız növbəti həftə yaradılan qruplara tətbiq olunur.
4. `PairChallenge` ayarları dəyişdirildikdə mobil tətbiqin `GET /api/v1/gamification/leagues/current` cavabında dərhal əks olunur.
5. Qrupdan üzv çıxarma və liqa dəyişmə sorğuları `reason` boş olduqda `400 Bad Request` qaytarır və uğurlu olduqda `league_admin_audit_logs` cədvəlinə yazılır.
6. `COMPLETED` statuslu həftə üçün `/settlements/{weekId}/retry` çağırıldıqda `409 Conflict` qayıdır; `FAILED` həftə üçün idempotent şəkildə tamamlanır.

### Admin Panel (Frontend)
7. Köhnə `Liqa hədləri` ekranı və `günlük / aylıq / illik / bütün dövr` reytinq tabları paneldən tamamilə çıxarılıb.
8. `Oyunlaşdırma → Liqalar` altında 4 tabın hamısı işləyir, boş/yüklənmə/xəta halları düzgün göstərilir.
9. Moderasiya (`Qrupdan çıxar`, `Liqanı dəyiş`) və `Yenidən başlat` əməliyyatları təsdiq modalı və səbəb sahəsi olmadan icra olunmur.
