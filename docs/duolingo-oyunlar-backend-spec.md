# HazırOl · Çox-oyunlu Mini-Oyun Platforması (Backend Texniki Spesifikasiya)

**Tarix:** 2 yanvar 2027  
**Status:** Tətbiqə hazır (Kanonik dizayn təsdiqlənib — Phase 1 MVP + Phase 2 genişlənmə)  
**Əlaqəli əsas sənədlər:** `docs/duolingo-oyunlar-admin-panel-spec.md`, `docs/duolingo-oyunlar-flutter-plani.md`, `docs/duolingo-liderler-backend-spec.md`, `docs/backend-duzelishler-2026-12-25.md`, `api-docs.json`  
**Əhatə dairəsi:** Mini-oyun kataloqu (`GameConfig`), həftəlik rotasiya (`Rotation`), cəhd həyat dövrü (`Attempt`), ortaq məzmun bankları (`PairItem`, `StatementItem`, `SequenceItem`, `Question`), enerji/almaz/XP iqtisadiyyatı, anti-cheat, RBAC və audit  
**API Prefiksi:** `/api/v1` (mobil), `/api/v1/admin/games` (admin)  
**Vaxt qurşağı:** Bakı vaxtı (`Asia/Baku`, `UTC+4`)

**Status nişanları:** `✅ MÖVCUD` · `🔧 GENİŞLƏNDİR` · `🆕 YENİ` · `⛔ DEPRECATED`

---

## 1. Məqsəd, Köhnə Sistemin Miqrasiyası və Drift / OpenAPI Düzəlişləri

Bu sənəd hazırda tək oyunlu (`PAIR_CHALLENGE`, vurma cədvəli `2×2..10×6`) və `GET /api/v1/gamification/leagues/current` daxilində singleton kimi ilişmiş `pairChallenge` strukturunu **tam konfiqurasiya olunan, çox-oyunlu, çox-istiqamətli və server-müəllifli mini-oyun backend platformasına** çevirir.

### 1.1. Aradan qaldırılan mövcud boşluqlar (repo auditindən)
- `api-docs.json:2196,4275,4342,14544`: Singleton `PairChallengeView` yalnız `enabled`, `energyCost`, `entranceAnimationEnabled`, `levelXp[]`, `maxXp` qaytarır; `PUT /api/v1/admin/gamification/pair-challenge` (`Settings`) `levelXp` redaktəsini və `min/max` məhdudiyyətlərini dəstəkləmir.
- `lib/data/api/api_pair_challenge.dart:17-34,82-91`: 10 kart / 5 cüt və `face:int` formatı sərt kodlanıb; `pairComplete` (`:94-103`) sorğusunda `Idempotency-Key` başlığı yoxdur; `GET /attempts/{id}` bərpa, `abandon` və server `expiresAt` taymeri mövcud deyil.
- `api-docs.json:4275`: `POST /api/v1/gamification/pair-challenge/attempts` üçün `403` və `409` cavab sxemləri səhvən `Start` kimi tiplənib — `ApiError` (`:12890`) olmalıdır.
- `api-docs.json:8323`: `GET /api/v1/shop/items` cavabındakı `ShopView.items` sxem adı toqquşması (`Item` moderasiya hesabatı sxemi tərəfindən əzilib) ayrıca `ShopItemView` adına köçürülməlidir.
- `api-docs.json:9796` (`CustomPracticeView:20838`): Yalnız `GET /api/v1/exam/attempts/custom-practice` mövcuddur; `POST` başlama `StartAttemptRequest.mode=CUSTOM_PRACTICE` üzərindən gedir — mini-oyunlarda hər əməliyyat açıq `/api/v1/games/**` müqaviləsi ilə ayrılır.
- `api-docs.json:18521` (`DiamondTransactionView.reason`): 17 dəyər arasında oyun səbəbi yoxdur — `GAME_TIME_BOOST` əlavə edilir.
- `api-docs.json:19897` (`XpEntryView.reason`): `PAIR_CHALLENGE` var, ümumi `GAME_COMPLETED` yoxdur — `GAME_COMPLETED` əlavə edilir (`PAIR_CHALLENGE` geriyə uyğun saxlanır).
- `api-docs.json:9152`: `GET /api/v1/gamification/rewards` əslində `MedalsView` qaytarır; ayrı `/quests` və ya `/missions` servisi yoxdur. MVP-də missiya inteqrasiyası mövcud `GET /api/v1/progress/daily-plan` (`:8781`) daxilində `PlanItemType = MINI_GAME` ilə həll edilir.
- `api-docs.json:21750` (`QuestionAdminResponse`): `type` yalnız `MULTIPLE_CHOICE | OPEN_ENDED | MATCHING | ESSAY` qəbul edir; `PairItem` (dinamik text/formula/image), `StatementItem` (True/False) və `SequenceItem` (ardıcıllıq) bankları mövcud deyil.
- **Vurma cədvəli (`2×2..10×6`) çıxarılır:** Əsas oyun rejimindən silinir; yalnız Məntiq (`sub_log`) fənnində `game_pair_items.sub_category = 'MATH_FAST'` kimi opsional qala bilər.

### 1.2. Köhnə Sənəd / OpenAPI Drift Birləşdirməsi

| # | Mövzu | Köhnə drift | Kanonik qərar (tək həqiqət mənbəyi) |
| --- | --- | --- | --- |
| 1 | `PairChallenge.enabled` default | `false` (`backend-duzelishler-2026-12-25.md:213`) vs `true` (`duolingo-liderler-admin-panel-spec.md:69`) | Default **`false`**. Yalnız `content readiness >= 20` `PUBLISHED` cüt və aktiv rotasiya olduqda `PRODUCT_ADMIN` / `SUPER_ADMIN` tərəfindən açılır. |
| 2 | PairChallenge XP | `1080 XP` (`[60..180]`) | Yeni kanonik **`320 XP`** (`[15, 20, 25, 30, 35, 40, 45, 50, 60]`). Köhnə 1080 XP ləğv edilir. |
| 3 | PairChallenge enerji xərci | `15` enerji | Yeni kanonik **`10`** enerji (`LEADERBOARD_FAB`). `PATH_SIDE_NODE = 5`, `PRACTICE_HUB = 0`. |
| 4 | Endpoint məkanı | `/admin/gamification/pair-challenge` + `/leaderboard/weekly` (`backend-duzelishler-2026-12-25.md:209,219`) vs `/leagues/current` | Yeni əsas endpoint-lər: **`/api/v1/games/*`** və **`/api/v1/admin/games/*`**. Köhnə `leagues/current.pairChallenge` və `GET/PUT /api/v1/admin/gamification/pair-challenge` **`deprecated` alias** kimi qorunur. |
| 5 | `Question.difficulty` vs `game_*_items.difficulty` | `api-docs.json:21750` `Question` enum-u `EASY \| MEDIUM \| HARD` işlədir | Yeni `game_*_items` cədvəlləri **`EASY \| MEDIUM \| HIGH`** işlədir. `BLITZ`/`RAPID_REVIEW` adapteri `Question.difficulty = 'HARD'` → API-də `'HIGH'` kimi map edir (yazı zamanı tərsinə `'HIGH'` → `'HARD'`). |
| 6 | Almazlı sınaq vs Enerjili mini-oyun XP | `magistratura-almaz-modeli.md:53`: pullu sınaqlar liqa XP vermir | **Enerji** ilə girilən `LEADERBOARD_FAB` və `PATH_SIDE_NODE` oyunları `league_cohort_members.weekly_xp`-ə yazılır (join-on-first-XP işləyir). `PRACTICE_HUB` pulsuzdur (max `30 XP/gün`, `XP_BOOST` tətbiq edilmir). **Almazla** alınan sınaqların "0 liqa XP" qaydası dəyişmir. |
| 7 | Köhnə `MOBILE_API.md` & `/billing/coins` | `MOBILE_API.md` `energy`/`wallet`/`shop`/`leagues`/`pair-challenge` əhatə etmir; `/gamification/leaderboard/{daily,weekly,monthly,yearly,all-time}` və `/users/by-username/{username}/public` (`api_constants.dart:169`) `api-docs.json`-da yoxdur | `api-docs.json` əsas mənbədir; yeni Swagger buraxılışında köhnə `/billing/coins*` qeydləri işarələnməli və `/gamification/leaderboard/*` silinməsi qorunmalıdır (`duolingo-liderler-backend-spec.md:16-21`). |

---

## 2. Oyun Kataloqu, Enum-lar və Yerləşmə Matrisi

### 2.1. Kanonik Enum-lar

| Enum | Dəyərlər |
| --- | --- |
| `GameCode` | `PAIR_MATCH`, `BLITZ`, `TRUE_FALSE` (Phase 1 MVP) · `SEQUENCE`, `FLASHCARDS`, `RAPID_REVIEW` (Phase 2) |
| `GamePhase` | `PHASE_1`, `PHASE_2` |
| `GamePlacement` | `LEADERBOARD_FAB`, `PATH_SIDE_NODE`, `PRACTICE_HUB`, `REWARDS_QUEST` |
| `GameLockedVisibility` | `LOCKED_PREVIEW` (default), `HIDDEN` |
| `GameContentSource` | `QUESTION_BANK`, `PAIR_BANK`, `STATEMENT_BANK`, `SEQUENCE_BANK` |
| `GameDifficulty` | `EASY`, `MEDIUM`, `HIGH` (`Question.difficulty = HARD` ↔ `HIGH`) |
| `GameContentStatus` | `DRAFT`, `REVIEW`, `PUBLISHED`, `ARCHIVED` |
| `GamePairMediaType` | `TEXT`, `FORMULA`, `IMAGE` |
| `GameAttemptStatus` | `IN_PROGRESS`, `COMPLETED`, `EXPIRED`, `ABANDONED` |
| `GameSessionMode` | `RANKED_FAB`, `PATH_BONUS`, `FREE_PRACTICE` |
| `GameEligibilityState` | `AVAILABLE`, `LOCKED_PREVIEW`, `HIDDEN`, `CONTENT_NOT_READY`, `DAILY_CAP_PRACTICE_ONLY` |
| `GameFraudFlag` | `NONE`, `SPEED_ANOMALY`, `DUPLICATE_BURST`, `CLOCK_SKEW` |
| `GameAdminRole` | `CONTENT_EDITOR`, `PRODUCT_ADMIN`, `SUPER_ADMIN` |
| `PlanItemType` (genişlənmə) | `REVIEW_DUE`, `WEAK_TOPIC_QUIZ`, `NEXT_TOPIC_QUIZ`, `SUBJECT_MOCK`, `GENERAL_MOCK`, `MISTAKE_REPLAY`, **`MINI_GAME`** `🆕 YENİ` |
| `XpReason` (genişlənmə) | Mövcudlar + **`GAME_COMPLETED`** `🆕 YENİ` (`PAIR_CHALLENGE` `⛔ DEPRECATED` — geriyə uyğun saxlanır) |
| `DiamondReason` (genişlənmə) | Mövcud 17 dəyər + **`GAME_TIME_BOOST`** `🆕 YENİ` |

### 2.2. Oyun Kataloqu və Default Parametrlər (`track_mag` MVP)

| `gameCode` | Adı (AZ) | Faza | Məzmun bankı | `LEADERBOARD_FAB` enerji / taymer / XP | `PATH_SIDE_NODE` enerji / taymer / XP | `PRACTICE_HUB` | Min `PUBLISHED` həddi | `minMsPerAction` |
| --- | --- | --- | --- | --- | --- | --- | ---: | ---: |
| `PAIR_MATCH` | Cütünü tap | `PHASE_1` | `PAIR_BANK` (`game_pair_items`) | `10` enerji · `105 san` (+`3s` grace) · 9 səviyyə, `[15,20,25,30,35,40,48,56,65]` cüt, `levelXp=[15,20,25,30,35,40,45,50,60]` (max **`320 XP`**) | `5` enerji · `90 san` · 3 ulduz `[15,20,30]` (ilk **`65 XP`**, təkrar cap **`10 XP`**) | `0` enerji · taymersiz · `10 XP`/sessiya | `>= 20` | `250 ms/pair` |
| `BLITZ` | Sürətli Blitz | `PHASE_1` | `QUESTION_BANK` (`estimated_sec<=15`, `has_image=false`, `game_eligible=true`) | `10` enerji · `105 san` (+`3s` grace) · 3 checkpoint, `checkpointXp=[10,20,40]` (max **`70 XP`**) | `5` enerji · `90 san` · 3 ulduz `[15,20,30]` (ilk **`65 XP`**, təkrar cap **`10 XP`**) | — (MVP-də `Səhvlərimi təmizlə` / Phase 2 `RAPID_REVIEW`) | `>= 15` | `800 ms/q` |
| `TRUE_FALSE` | Doğru / Yanlış Sprint | `PHASE_1` | `STATEMENT_BANK` (`game_statement_items`) | `8` enerji · `90 san` (+`3s` grace) · 3 checkpoint, `checkpointXp=[10,15,30]` (max **`55 XP`**) | `5` enerji · `90 san` · 3 ulduz `[15,20,30]` (ilk **`65 XP`**, təkrar cap **`10 XP`**) | — (Phase 2-də açıla bilər) | `>= 15` | `400 ms/stmt` |
| `SEQUENCE` | Ardıcıllıq / Sıralama | `PHASE_2` | `SEQUENCE_BANK` (`game_sequence_items`, 3–6 addım) | Konfiqurasiya olunur (range `0..25`) | `5` enerji · `90 san` · `[15,20,30]` | `0` enerji · taymersiz | `>= 10` | `800 ms/item` |
| `FLASHCARDS` | Kartlar | `PHASE_2` | `PAIR_BANK` (`game_pair_items`, 100% ortaq) | — (rotasiya xarici sakit rejim) | Opsional | `0` enerji · taymersiz · `10 XP`/sessiya | `>= 10` | — |
| `RAPID_REVIEW` | Mövzu Təkrarı | `PHASE_2` | `QUESTION_BANK` (`estimated_sec<=15`, `has_image=false`, `game_eligible=true`) | — | Opsional | `0` enerji · taymersiz · `10 XP`/sessiya | `>= 15` | `600 ms/q` |

> **Aktiv istiqamət:** MVP-də `track_mag` (`Magistratura`) aktivdir. Bütün cədvəllər `track_id` ilə ayrılıb; `track_dq`, `track_abit`, `track_miq` admin paneldən toggle + `content readiness` keçildikdə kod dəyişikliyi olmadan açılır.
> **İlk fənn sırası (`track_mag`):** 1) `sub_inf` (İnformatika) → 2) `sub_eng` (Xarici dil) → 3) `sub_log` (Məntiq, opsional `sub_category='MATH_FAST'`) → 4) `sub_az` (Azərbaycan dili).
> **Default `PAIR_MATCH.enabled`:** `false`. `content readiness >= 20` və aktiv rotasiya yaradıldıqda açılır.

### 2.3. Yerləşmə (`placement`) Qaydaları
- **`LEADERBOARD_FAB`**: Eyni anda yalnız **1 aktiv oyun**. Default həftəlik rotasiya (`Asia/Baku`, `UTC+4`):
  - **B.e. 00:00:00 – Ç.a. 23:59:59** (`day_of_week` 1–2): `BLITZ`
  - **Çərşənbə 00:00:00 – C.a. 23:59:59** (`day_of_week` 3–4): `TRUE_FALSE`
  - **Cümə 00:00:00 – Bazar 23:59:59** (`day_of_week` 5–7): `PAIR_MATCH` (həftəsonu flaqman)
- **`PATH_SIDE_NODE`**: `Fənlər` ilanvari yolunda `i.isEven` mövzularının qarşısında optional 3 ulduzlu yan qovşaq (`HomeQuestBadges` və `_JumpToActiveButton` zonalarına toxunmur).
- **`PRACTICE_HUB`**: `Daha çox → Məşq` bölməsində rotasiyasız, sakit/taymersiz təkrar (`Səhvlərimi təmizlə` mövcud `POST /api/v1/exam/mistakes/replay` + `FLASHCARDS` + sərbəst `PAIR_MATCH`).
- **`REWARDS_QUEST`**: Ayrı `/quests` servisi MVP-də yaradılmır; mövcud `GET /api/v1/progress/daily-plan` cavabında `items[]` daxilində `type: "MINI_GAME"` elementi kimi qaytarılır.

---

## 3. Həftəlik Rotasiya Həlledicisi (`Asia/Baku`, `UTC+4`), Açılma Şərtləri və Readiness Gate

### 3.1. Rotasiya Prioriteti (`resolveActiveFabGame(trackId, nowUtc)`)
1. `bakuNow = nowUtc AT TIME ZONE 'Asia/Baku'`
2. `isoDow = EXTRACT(ISODOW FROM bakuNow)` (`1=B.e. .. 7=Bazar`), `localTime = bakuNow::time`
3. **Kill-switch yoxlaması:** Hər hansı namizəd üçün `game_configs.kill_switch = true` və ya `enabled = false` olarsa, həmin namizəd **skip** olunur.
4. **Prioritet 1 — Admin override:** `game_rotation_overrides` cədvəlində `track_id = :trackId AND placement = 'LEADERBOARD_FAB' AND active = TRUE AND starts_at <= :nowUtc AND ends_at > :nowUtc` (ən yüksək `priority DESC, created_at DESC`).
5. **Prioritet 2 — Həftəlik şablon:** `game_rotation_rules` cədvəlində `track_id = :trackId AND placement = 'LEADERBOARD_FAB' AND active = TRUE AND isoDow BETWEEN start_dow AND end_dow AND localTime >= start_time AND localTime <= end_time` (`priority DESC`).
6. **Readiness Gate:** Seçilən oyunun `track_id` üzrə `PUBLISHED` element sayı `< game_configs.min_published_items` olarsa:
   - Növbəti aktiv/hazır override və ya şablon namizədi yoxlanılmır — tək aktiv oyun qaydası pozulmasın deyə, server `eligibilityState = "CONTENT_NOT_READY"`, `fabSlot = null` qaytarır və admin analitikasında xəbərdarlıq göstərir.
   - `windowEndsAt` cari aktiv override/qaydanın `Asia/Baku` üzrə bitmə anıdır (ISO-8601 UTC formatında, məs. `"2027-01-03T19:59:59Z"` = Bazar `23:59:59+04:00`).

### 3.2. İstifadəçi Açılma Şərtləri (`eligibility`)

| Yerləşmə | Şərt | Şərt ödənmədikdə cavab |
| --- | --- | --- |
| `LEADERBOARD_FAB` | `user_league_state.rankings_enabled = TRUE` **VƏ** cari `Asia/Baku` həftəsində tamamlanmış dərs/quiz sayı `>= min_weekly_lessons` (default `1`) **VƏ** `contentReadiness >= min_published_items` **VƏ** `rollout_pct` deterministic hash `(userId, gameCode)` `< rollout_pct` | `locked_visibility = 'LOCKED_PREVIEW'` (default) → `eligibilityState = "LOCKED_PREVIEW"`, `lockReason = "COMPLETE_WEEKLY_LESSON"` (`"1 dərs bitir → oyunu aç"`); `HIDDEN` → slot siyahıdan çıxarılır; `rankings_enabled = false` → `lockReason = "RANKINGS_OPTED_OUT"`. |
| `PATH_SIDE_NODE` | Mövzu istifadəçi üçün açılıb **VƏ** həmin mövzuda `>= 1` quiz tamamlanıb **VƏ** mövzu üzrə `PUBLISHED` kontent `>= min_published_items` (`PAIR_MATCH: 20`, `TRUE_FALSE: 15`, `BLITZ: 15`) | `PATH_SIDE_NODE` mövzu xəritəsində gizlədilir (`eligibilityState = "CONTENT_NOT_READY"` və ya `"HIDDEN"`). |
| `PRACTICE_HUB` | `rankings_enabled` və liqa statusundan **tam asılı deyil**. Yalnız istifadəçinin açdığı/keçdiyi mövzulardan `PUBLISHED` kontent seçilir. | Mövzu üzrə uyğun kontent yoxdursa boş vəziyyət (`available: false`, `reason: "CONTENT_NOT_READY"`). |

### 3.3. `ROLLOUT` (Determined Bucketing)
`bucket = ABS(hashtextextended(user_id::text || ':' || game_code, 0)) % 100` (və ya SHA-256 ilk 4 bayt mod 100 — dil-müstəqil sabitlik üçün **SHA-256** tövsiyə olunur). `bucket < game_configs.rollout_pct` olarsa oyun istifadəçiyə görünür; `rollout_pct = 100` hamı üçün açıqdır.

---

## 4. Verilənlər Bazası Sxemi (PostgreSQL DDL)

Bütün cədvəllər `snake_case`, cəm adlandırma, `CHECK`, `UNIQUE` və indekslərlə qorunur.

```sql
-- 1. Track-səviyyəli oyun konfiqurasiyası (singleton PairChallenge-i əvəz edir)
CREATE TABLE game_configs (
    id                         UUID PRIMARY KEY,
    track_id                   UUID NOT NULL,
    game_code                  VARCHAR(24) NOT NULL
        CHECK (game_code IN ('PAIR_MATCH','BLITZ','TRUE_FALSE','SEQUENCE','FLASHCARDS','RAPID_REVIEW')),
    phase                      VARCHAR(10) NOT NULL CHECK (phase IN ('PHASE_1','PHASE_2')),
    title_az                   VARCHAR(80) NOT NULL,
    description_az             VARCHAR(240) NOT NULL DEFAULT '',
    content_source             VARCHAR(20) NOT NULL
        CHECK (content_source IN ('QUESTION_BANK','PAIR_BANK','STATEMENT_BANK','SEQUENCE_BANK')),
    enabled                    BOOLEAN NOT NULL DEFAULT FALSE,
    kill_switch                BOOLEAN NOT NULL DEFAULT FALSE,
    entrance_animation_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    placements                 TEXT[] NOT NULL DEFAULT ARRAY['LEADERBOARD_FAB']::TEXT[],
    -- LEADERBOARD_FAB parametrləri
    fab_energy_cost            INT NOT NULL CHECK (fab_energy_cost BETWEEN 0 AND 25),
    fab_time_limit_sec         INT NULL CHECK (fab_time_limit_sec IS NULL OR fab_time_limit_sec BETWEEN 15 AND 600),
    grace_sec                  INT NOT NULL DEFAULT 3 CHECK (grace_sec BETWEEN 0 AND 15),
    level_xp_json              JSONB NOT NULL DEFAULT '[]'::JSONB,     -- məs. [15,20,25,30,35,40,45,50,60]
    level_targets_json         JSONB NOT NULL DEFAULT '[]'::JSONB,     -- məs. [15,20,25,30,35,40,48,56,65]
    max_xp_per_run             INT NOT NULL CHECK (max_xp_per_run >= 0),
    -- PATH_SIDE_NODE parametrləri
    path_energy_cost           INT NOT NULL DEFAULT 5 CHECK (path_energy_cost BETWEEN 0 AND 25),
    path_time_limit_sec        INT NOT NULL DEFAULT 90 CHECK (path_time_limit_sec BETWEEN 15 AND 600),
    path_level_xp_json         JSONB NOT NULL DEFAULT '[15,20,30]'::JSONB,
    path_replay_xp_cap         INT NOT NULL DEFAULT 10 CHECK (path_replay_xp_cap >= 0),
    -- PRACTICE_HUB parametrləri
    practice_energy_cost       INT NOT NULL DEFAULT 0 CHECK (practice_energy_cost = 0),
    practice_session_xp        INT NOT NULL DEFAULT 10 CHECK (practice_session_xp >= 0),
    -- Eligibility, limitlər, boost və anti-cheat
    min_weekly_lessons         INT NOT NULL DEFAULT 1 CHECK (min_weekly_lessons >= 0),
    locked_visibility          VARCHAR(20) NOT NULL DEFAULT 'LOCKED_PREVIEW'
        CHECK (locked_visibility IN ('LOCKED_PREVIEW','HIDDEN')),
    min_published_items        INT NOT NULL CHECK (min_published_items >= 1),
    xp_boost_eligible_fab      BOOLEAN NOT NULL DEFAULT TRUE,
    xp_boost_eligible_path     BOOLEAN NOT NULL DEFAULT TRUE,
    xp_boost_eligible_practice BOOLEAN NOT NULL DEFAULT FALSE CHECK (xp_boost_eligible_practice = FALSE),
    time_boost_enabled         BOOLEAN NOT NULL DEFAULT TRUE,
    time_boost_sec             INT NOT NULL DEFAULT 30 CHECK (time_boost_sec BETWEEN 5 AND 120),
    time_boost_max_per_unit    INT NOT NULL DEFAULT 1 CHECK (time_boost_max_per_unit BETWEEN 0 AND 3),
    time_boost_price_diamonds  INT NOT NULL DEFAULT 10 CHECK (time_boost_price_diamonds BETWEEN 1 AND 500),
    min_ms_per_action          INT NOT NULL DEFAULT 250 CHECK (min_ms_per_action >= 0),
    post_cap_practice_allowed  BOOLEAN NOT NULL DEFAULT TRUE,
    rollout_pct                INT NOT NULL DEFAULT 100 CHECK (rollout_pct BETWEEN 0 AND 100),
    min_app_version            VARCHAR(20) NULL,
    rules_json                 JSONB NOT NULL DEFAULT '{}'::JSONB,
    version                    INT NOT NULL DEFAULT 1,
    updated_by                 UUID NULL,
    updated_at                 TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (track_id, game_code)
);

-- 2. Track üzrə qlobal mini-oyun limitləri (singleton / track)
CREATE TABLE game_global_settings (
    track_id                  UUID PRIMARY KEY,
    daily_xp_attempt_cap      INT NOT NULL DEFAULT 5 CHECK (daily_xp_attempt_cap BETWEEN 0 AND 50),
    daily_practice_xp_cap     INT NOT NULL DEFAULT 3 CHECK (daily_practice_xp_cap BETWEEN 0 AND 20),
    global_kill_switch        BOOLEAN NOT NULL DEFAULT FALSE,
    default_locked_visibility VARCHAR(20) NOT NULL DEFAULT 'LOCKED_PREVIEW'
        CHECK (default_locked_visibility IN ('LOCKED_PREVIEW','HIDDEN')),
    blitz_mistakes_sync       BOOLEAN NOT NULL DEFAULT TRUE,
    version                   INT NOT NULL DEFAULT 1,
    updated_by                UUID NULL,
    updated_at                TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Həftəlik rotasiya qaydaları (Asia/Baku ISODOW: 1=B.e. .. 7=Bazar)
CREATE TABLE game_rotation_rules (
    id          UUID PRIMARY KEY,
    track_id    UUID NOT NULL,
    placement   VARCHAR(24) NOT NULL CHECK (placement IN ('LEADERBOARD_FAB','REWARDS_QUEST')),
    game_code   VARCHAR(24) NOT NULL,
    start_dow   SMALLINT NOT NULL CHECK (start_dow BETWEEN 1 AND 7),
    start_time  TIME NOT NULL DEFAULT '00:00:00',
    end_dow     SMALLINT NOT NULL CHECK (end_dow BETWEEN 1 AND 7),
    end_time    TIME NOT NULL DEFAULT '23:59:59',
    priority    INT NOT NULL DEFAULT 10,
    active      BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by  UUID NULL,
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (start_dow <= end_dow),
    FOREIGN KEY (track_id, game_code) REFERENCES game_configs (track_id, game_code)
);
CREATE INDEX idx_game_rot_rules_lookup ON game_rotation_rules (track_id, placement, active, start_dow, end_dow, priority DESC);

-- 4. Müvəqqəti rotasiya override-ları (məs. imtahan həftəsi / kampaniya)
CREATE TABLE game_rotation_overrides (
    id          UUID PRIMARY KEY,
    track_id    UUID NOT NULL,
    placement   VARCHAR(24) NOT NULL CHECK (placement IN ('LEADERBOARD_FAB','REWARDS_QUEST')),
    game_code   VARCHAR(24) NOT NULL,
    starts_at   TIMESTAMPTZ NOT NULL,
    ends_at     TIMESTAMPTZ NOT NULL,
    reason      VARCHAR(240) NOT NULL,
    priority    INT NOT NULL DEFAULT 100,
    active      BOOLEAN NOT NULL DEFAULT TRUE,
    created_by  UUID NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (ends_at > starts_at),
    FOREIGN KEY (track_id, game_code) REFERENCES game_configs (track_id, game_code)
);
CREATE INDEX idx_game_rot_overrides_active ON game_rotation_overrides (track_id, placement, active, starts_at, ends_at, priority DESC);

-- 5. Cüt bankı (PAIR_MATCH + FLASHCARDS 100% paylaşır)
CREATE TABLE game_pair_items (
    id              UUID PRIMARY KEY,
    track_id        UUID NOT NULL,
    subject_id      UUID NOT NULL,
    topic_id        UUID NOT NULL,
    sub_category    VARCHAR(40) NULL, -- məs. 'MATH_FAST' (yalnız sub_log)
    difficulty      VARCHAR(10) NOT NULL CHECK (difficulty IN ('EASY','MEDIUM','HIGH')),
    status          VARCHAR(12) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','REVIEW','PUBLISHED','ARCHIVED')),
    left_type       VARCHAR(10) NOT NULL DEFAULT 'TEXT' CHECK (left_type IN ('TEXT','FORMULA','IMAGE')),
    left_text       VARCHAR(48) NULL,
    left_file_id    UUID NULL,
    right_type      VARCHAR(10) NOT NULL DEFAULT 'TEXT' CHECK (right_type IN ('TEXT','FORMULA','IMAGE')),
    right_text      VARCHAR(48) NULL,
    right_file_id   UUID NULL,
    example_note    VARCHAR(200) NULL,
    explanation     VARCHAR(400) NULL,
    external_ref    VARCHAR(120) NULL,
    ai_generated    BOOLEAN NOT NULL DEFAULT FALSE,
    created_by      UUID NULL,
    reviewed_by     UUID NULL,
    published_at    TIMESTAMPTZ NULL,
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (
        (left_type = 'IMAGE' AND left_file_id IS NOT NULL) OR
        (left_type IN ('TEXT','FORMULA') AND left_text IS NOT NULL AND char_length(btrim(left_text)) BETWEEN 1 AND 48)
    ),
    CHECK (
        (right_type = 'IMAGE' AND right_file_id IS NOT NULL) OR
        (right_type IN ('TEXT','FORMULA') AND right_text IS NOT NULL AND char_length(btrim(right_text)) BETWEEN 1 AND 48)
    ),
    UNIQUE (track_id, external_ref)
);
CREATE INDEX idx_pair_items_ready ON game_pair_items (track_id, status, subject_id, topic_id, difficulty);

-- 6. Bəyanat bankı (TRUE_FALSE Sprint)
CREATE TABLE game_statement_items (
    id              UUID PRIMARY KEY,
    track_id        UUID NOT NULL,
    subject_id      UUID NOT NULL,
    topic_id        UUID NOT NULL,
    sub_category    VARCHAR(40) NULL,
    difficulty      VARCHAR(10) NOT NULL CHECK (difficulty IN ('EASY','MEDIUM','HIGH')),
    status          VARCHAR(12) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','REVIEW','PUBLISHED','ARCHIVED')),
    statement_text  VARCHAR(140) NOT NULL CHECK (char_length(btrim(statement_text)) BETWEEN 3 AND 140),
    is_true         BOOLEAN NOT NULL,
    short_note      VARCHAR(180) NULL CHECK (short_note IS NULL OR char_length(short_note) <= 180),
    external_ref    VARCHAR(120) NULL,
    ai_generated    BOOLEAN NOT NULL DEFAULT FALSE,
    created_by      UUID NULL,
    reviewed_by     UUID NULL,
    published_at    TIMESTAMPTZ NULL,
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (track_id, external_ref)
);
CREATE INDEX idx_stmt_items_ready ON game_statement_items (track_id, status, subject_id, topic_id, difficulty);

-- 7. Ardıcıllıq bankı (Phase 2 — SEQUENCE)
CREATE TABLE game_sequence_items (
    id              UUID PRIMARY KEY,
    track_id        UUID NOT NULL,
    subject_id      UUID NOT NULL,
    topic_id        UUID NOT NULL,
    sub_category    VARCHAR(40) NULL,
    difficulty      VARCHAR(10) NOT NULL CHECK (difficulty IN ('EASY','MEDIUM','HIGH')),
    status          VARCHAR(12) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','REVIEW','PUBLISHED','ARCHIVED')),
    prompt          VARCHAR(240) NOT NULL,
    ordered_steps   JSONB NOT NULL, -- [{ "id": "s1", "text": "..." }, ...] 3..6 addım, düzgün sırada
    explanation     VARCHAR(400) NULL,
    external_ref    VARCHAR(120) NULL,
    ai_generated    BOOLEAN NOT NULL DEFAULT FALSE,
    created_by      UUID NULL,
    reviewed_by     UUID NULL,
    published_at    TIMESTAMPTZ NULL,
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (jsonb_typeof(ordered_steps) = 'array' AND jsonb_array_length(ordered_steps) BETWEEN 3 AND 6),
    UNIQUE (track_id, external_ref)
);
CREATE INDEX idx_seq_items_ready ON game_sequence_items (track_id, status, subject_id, topic_id, difficulty);

-- 8. Mövcud questions cədvəlinə genişlənmə (BLITZ & RAPID_REVIEW üçün)
ALTER TABLE questions
    ADD COLUMN IF NOT EXISTS estimated_sec SMALLINT NULL CHECK (estimated_sec IS NULL OR estimated_sec BETWEEN 1 AND 600),
    ADD COLUMN IF NOT EXISTS has_image     BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS game_eligible BOOLEAN NOT NULL DEFAULT FALSE;
CREATE INDEX IF NOT EXISTS idx_questions_game_ready
    ON questions (subject_id, topic_id, status, game_eligible, has_image, estimated_sec);

-- 9. Ümumi oyun cəhdləri (Attempt)
CREATE TABLE game_attempts (
    id                    UUID PRIMARY KEY,
    user_id               UUID NOT NULL,
    track_id              UUID NOT NULL,
    game_code             VARCHAR(24) NOT NULL,
    placement             VARCHAR(24) NOT NULL CHECK (placement IN ('LEADERBOARD_FAB','PATH_SIDE_NODE','PRACTICE_HUB','REWARDS_QUEST')),
    session_mode          VARCHAR(20) NOT NULL CHECK (session_mode IN ('RANKED_FAB','PATH_BONUS','FREE_PRACTICE')),
    rotation_ref_id       UUID NULL,               -- override/rule id snapshot
    rotation_window_key   VARCHAR(64) NULL,        -- məs. '2027-W01:FRI-SUN:PAIR_MATCH'
    subject_id            UUID NULL,
    topic_id              UUID NULL,
    status                VARCHAR(16) NOT NULL DEFAULT 'IN_PROGRESS'
        CHECK (status IN ('IN_PROGRESS','COMPLETED','EXPIRED','ABANDONED')),
    baku_day              DATE NOT NULL,           -- limitlər üçün Asia/Baku günü
    week_id               VARCHAR(10) NOT NULL,    -- ISO weekId (Asia/Baku)
    current_step          INT NOT NULL DEFAULT 1,
    total_steps           INT NOT NULL CHECK (total_steps >= 1),
    xp_eligible           BOOLEAN NOT NULL DEFAULT TRUE,   -- daily cap keçildikdə false
    xp_boost_applied      BOOLEAN NOT NULL DEFAULT FALSE,
    xp_multiplier         SMALLINT NOT NULL DEFAULT 1 CHECK (xp_multiplier IN (1, 2)),
    charged_energy        INT NOT NULL DEFAULT 0 CHECK (charged_energy >= 0),
    base_xp_awarded       INT NOT NULL DEFAULT 0 CHECK (base_xp_awarded >= 0),
    total_xp_awarded      INT NOT NULL DEFAULT 0 CHECK (total_xp_awarded >= 0),
    time_limit_sec        INT NULL,
    grace_sec             INT NOT NULL DEFAULT 3,
    boost_sec_total       INT NOT NULL DEFAULT 0 CHECK (boost_sec_total >= 0),
    time_boost_count      INT NOT NULL DEFAULT 0 CHECK (time_boost_count >= 0),
    config_snapshot_json  JSONB NOT NULL,          -- enerji, levelXp, targets, minMsPerAction
    state_snapshot_json   JSONB NOT NULL DEFAULT '{}'::JSONB, -- aktiv 5-sətir PAIR batch və ya qalan sual id-ləri
    correct_count         INT NOT NULL DEFAULT 0,
    wrong_count           INT NOT NULL DEFAULT 0,
    best_combo            INT NOT NULL DEFAULT 0,
    fraud_flag            VARCHAR(20) NOT NULL DEFAULT 'NONE'
        CHECK (fraud_flag IN ('NONE','SPEED_ANOMALY','DUPLICATE_BURST','CLOCK_SKEW')),
    started_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    step_started_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at            TIMESTAMPTZ NULL,        -- started_at/step_started_at + time_limit_sec + grace_sec + boost_sec_total
    finished_at           TIMESTAMPTZ NULL,
    CHECK (expires_at IS NULL OR expires_at >= started_at)
);
CREATE INDEX idx_game_attempts_user_active ON game_attempts (user_id, track_id, placement, status);
CREATE INDEX idx_game_attempts_day_cap ON game_attempts (user_id, track_id, baku_day, session_mode, xp_eligible);

-- 10. Hər səviyyə / checkpoint / ulduz nəticəsi (idempotent addım qeydi)
CREATE TABLE game_attempt_steps (
    attempt_id          UUID NOT NULL REFERENCES game_attempts(id) ON DELETE CASCADE,
    step_no             INT NOT NULL CHECK (step_no >= 1),
    target_count        INT NOT NULL DEFAULT 0,
    correct_count       INT NOT NULL DEFAULT 0,
    wrong_count         INT NOT NULL DEFAULT 0,
    elapsed_ms          BIGINT NOT NULL CHECK (elapsed_ms >= 0),
    boost_sec_used      INT NOT NULL DEFAULT 0 CHECK (boost_sec_used >= 0),
    base_xp             INT NOT NULL DEFAULT 0 CHECK (base_xp >= 0),
    awarded_xp          INT NOT NULL DEFAULT 0 CHECK (awarded_xp >= 0),
    response_json       JSONB NOT NULL,            -- təkrar sorğuda exact replay üçün
    completed_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (attempt_id, step_no)
);

-- 11. Timer Boost alış jurnalı (maks 1 dəfə / səviyyə və ya run)
CREATE TABLE game_time_boosts (
    id                 UUID PRIMARY KEY,
    attempt_id         UUID NOT NULL REFERENCES game_attempts(id) ON DELETE CASCADE,
    step_no            INT NOT NULL DEFAULT 0,     -- PAIR_MATCH: level (1..9), run-taymerli oyunlar: 0
    user_id            UUID NOT NULL,
    added_sec          INT NOT NULL CHECK (added_sec > 0),
    charged_diamonds   INT NOT NULL CHECK (charged_diamonds > 0),
    diamond_tx_id      UUID NOT NULL,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (attempt_id, step_no)
);

-- 12. Gündəlik XP limit sayğacları (Asia/Baku günü üzrə)
CREATE TABLE game_daily_counters (
    user_id                  UUID NOT NULL,
    track_id                 UUID NOT NULL,
    baku_day                 DATE NOT NULL,
    fab_xp_attempts_used     INT NOT NULL DEFAULT 0 CHECK (fab_xp_attempts_used >= 0),
    practice_xp_sessions     INT NOT NULL DEFAULT 0 CHECK (practice_xp_sessions >= 0),
    updated_at               TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, track_id, baku_day)
);

-- 13. Mövzu yan qovşağı (PATH_SIDE_NODE) ulduz proqresi (təkrar anti-farm cap üçün)
CREATE TABLE game_topic_progress (
    user_id              UUID NOT NULL,
    track_id             UUID NOT NULL,
    topic_id             UUID NOT NULL,
    game_code            VARCHAR(24) NOT NULL,
    best_stars           SMALLINT NOT NULL DEFAULT 0 CHECK (best_stars BETWEEN 0 AND 3),
    first_completed_at   TIMESTAMPTZ NULL,
    last_completed_at    TIMESTAMPTZ NULL,
    PRIMARY KEY (user_id, track_id, topic_id, game_code)
);

-- 14. Anti-cheat siqnalları (mövcud /api/v1/admin/anti-cheat/* növbəsinə source='GAMES' ilə qidalanır)
CREATE TABLE game_fraud_signals (
    id              UUID PRIMARY KEY,
    attempt_id      UUID NOT NULL REFERENCES game_attempts(id) ON DELETE CASCADE,
    user_id         UUID NOT NULL,
    track_id        UUID NOT NULL,
    game_code       VARCHAR(24) NOT NULL,
    source          VARCHAR(16) NOT NULL DEFAULT 'GAMES',
    signal_type     VARCHAR(24) NOT NULL CHECK (signal_type IN ('SPEED_ANOMALY','DUPLICATE_BURST','CLOCK_SKEW')),
    observed_ms     BIGINT NOT NULL,
    threshold_ms    BIGINT NOT NULL,
    severity        VARCHAR(10) NOT NULL CHECK (severity IN ('LOW','MEDIUM','HIGH')),
    status          VARCHAR(16) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN','SHADOW_FLAGGED','CLEARED')),
    details_json    JSONB NOT NULL DEFAULT '{}'::JSONB,
    resolved_by     UUID NULL,
    resolved_at     TIMESTAMPTZ NULL,
    resolution_note VARCHAR(500) NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_game_fraud_open ON game_fraud_signals (track_id, status, severity, created_at DESC);

-- 15. Ümumi idempotentlik açarı cədvəli (payload hash ilə 422 qorunması)
CREATE TABLE game_idempotency_keys (
    user_id         UUID NOT NULL,
    endpoint_scope  VARCHAR(40) NOT NULL,          -- START | BATCH | STEP_COMPLETE | TIME_BOOST | FINISH | ABANDON
    idempotency_key VARCHAR(128) NOT NULL,
    payload_sha256  CHAR(64) NOT NULL,
    http_status     SMALLINT NOT NULL,
    response_json   JSONB NOT NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, endpoint_scope, idempotency_key)
);
CREATE INDEX idx_game_idem_cleanup ON game_idempotency_keys (created_at);

-- 16. CSV/JSON toplu import işləri (dry-run → commit axını üçün)
CREATE TABLE game_import_jobs (
    id              UUID PRIMARY KEY,
    track_id        UUID NOT NULL,
    bank_type       VARCHAR(20) NOT NULL CHECK (bank_type IN ('pairs','statements','sequences','questions')),
    status          VARCHAR(16) NOT NULL DEFAULT 'PREVIEWED' CHECK (status IN ('PREVIEWED','COMMITTED','FAILED','EXPIRED')),
    summary_json    JSONB NOT NULL DEFAULT '{}'::JSONB, -- total, valid, invalid, duplicates
    errors_json     JSONB NOT NULL DEFAULT '[]'::JSONB, -- sətir-sətir yoxlama xətaları
    payload_json    JSONB NOT NULL DEFAULT '[]'::JSONB, -- commit üçün doğrulanmış sətirlər
    created_by      UUID NOT NULL,
    committed_at    TIMESTAMPTZ NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_game_import_jobs_track ON game_import_jobs (track_id, bank_type, created_at DESC);
```

---

## 5. İqtisadiyyat, Ledger, İdempotentlik və Anti-Cheat İnvariantları

1. **Tək enerji çıxılması (no per-question `-1`):**
   - `POST /api/v1/games/{gameCode}/attempts` bir DB tranzaksiyasında (`SELECT ... FOR UPDATE` istifadəçi enerjisi və `game_daily_counters` sətri üzərində):
     - PRO limitsiz enerji (`energy.unlimited = true`) → `chargedEnergy = 0`.
     - `PRACTICE_HUB` → `chargedEnergy = 0`.
     - `LEADERBOARD_FAB` (`PAIR_MATCH = 10`, `BLITZ = 10`, `TRUE_FALSE = 8`) və `PATH_SIDE_NODE` (`5`) → cəhd başlayanda bir dəfə çıxılır. Enerji çatmırsa `409 INSUFFICIENT_ENERGY` (`currentEnergy`, `energyCost`, `missingEnergy`).
     - Mövcud `POST /api/v1/energy/consume` bu cəhdlərə çağırılmır.
2. **Optimist qiymət yoxlaması (`expectedEnergyCost` / `expectedPriceDiamonds`):**
   - Admin qiyməti dəyişdikdə köhnə ekran `409 PRICE_CHANGED` alır (details: `{ currentPrice, expectedPrice }`) və balans toxunulmaz qalır.
   - Artıq `IN_PROGRESS` olan cəhd, admin sonradan qiyməti dəyişsə və ya oyunu söndürsə (`kill_switch = false` olduqda) `config_snapshot_json` şərtləri ilə tamamlanır; yalnız `kill_switch = true` aktiv oyunu dərhal bloklaya bilər (bu halda enerji geri qaytarma siyasəti admin qərarı / `refund` ledger ilə icra olunur).
3. **`Idempotency-Key` + Payload Hash (`422`):**
   - `Idempotency-Key` başlığı **`start`**, **`step/complete`**, **`batch`** (optional deyil — kart yeniləməsi varsa idempotent `batchSeq` ilə) və **`time-boost`** endpoint-lərində **məcburidir**.
   - Eyni `(user_id, endpoint_scope, idempotency_key)` fərqli `payload_sha256` ilə gələrsə → `422 IDEMPOTENCY_KEY_REUSED`. Eyni hash ilə gələrsə saxlanılan `response_json` qaytarılır (ikinci dəfə enerji/almaz çıxılmır, XP yazılmır).
   - Əlavə müdafiə: `(attempt_id, step_no)` `PRIMARY KEY` və `game_time_boosts (attempt_id, step_no)` `UNIQUE`.
4. **XP və Həftəlik Liqa İnteqrasiyası (`weekly_xp`):**
   - `LEADERBOARD_FAB` və `PATH_SIDE_NODE` oyunlarından qazanılan XP eyni tranzaksiyada:
     - `xp_history` (`reason = 'GAME_COMPLETED'`, `ref_type = game_code`, `ref_id = attempt_id`),
     - istifadəçinin `total_xp` sahəsinə,
     - aktiv `Asia/Baku` həftəsinin `league_cohort_members.weekly_xp` sahəsinə (əgər `NOT_JOINED` idisə join-on-first-XP tetiklənir) yazılır.
   - **Gündəlik limitlər (`Asia/Baku` günü üzrə):**
     - `daily_xp_attempt_cap = 5` (bütün `LEADERBOARD_FAB` XP-li cəhdləri cəmi). 6-cı cəhddən etibarən `post_cap_practice_allowed = true` olarsa cəhd `xp_eligible = false`, `0 XP` məşq rejimində başlayır (əks halda `429 DAILY_GAME_CAP_REACHED`).
     - `PRACTICE_HUB`: `10 XP`/tamamlanan sessiya, `daily_practice_xp_cap = 3` sessiya (`30 XP/gün`, sonra `0 XP`).
     - `PATH_SIDE_NODE`: ilk 3 ulduzlu tamamlanmada `[15, 20, 30]` = `65 XP` (yalnız yeni açılan ulduzların XP-si); artıq tamamlanmış mövzu təkrarında run başına maks **`10 XP`** anti-farm cap (`path_replay_xp_cap`).
   - **`XP_BOOST` (`2×`):** Yalnız `xp_boost_eligible = true` (`LEADERBOARD_FAB`, `PATH_SIDE_NODE`) və `rewards.xpBoostUntil > NOW()` olduqda tətbiq edilir. `PRACTICE_HUB` XP-sinə **heç vaxt** tətbiq edilmir.
   - **Gecikən XP (Bazar ertəsi 00:00 keçidi):** Addım `completed_at` anındakı `Asia/Baku` həftəsinə yazılır (köhnə bağlanmış həftəyə yazılmır).
5. **`Timer Boost` (`+30 san`, `10 almaz`):**
   - Yalnız `LEADERBOARD_FAB` və `PATH_SIDE_NODE` taymerli rejimlərdə, `attempt.status = 'IN_PROGRESS'` və vaxt hələ bitməyibsə (`NOW() <= expires_at`).
   - `PAIR_MATCH`: hər səviyyə (`stepNo = 1..9`) başına maks `1` dəfə. `BLITZ` / `TRUE_FALSE` / `PATH_SIDE_NODE`: run başına (`stepNo = 0`) maks `1` dəfə.
   - Almaz çıxılması `diamond_wallets` (`CHECK (balance >= 0)`) + `diamond_transactions` (`reason = 'GAME_TIME_BOOST'`, `delta = -chargedDiamonds`, `ref_type = 'GAME_ATTEMPT'`, `ref_id = attempt_id`) ilə **tək tranzaksiyada** icra olunur.
6. **Taymer və Grace Period:**
   - `expiresAt = startedAt + timeLimitSec + graceSec (3s) + boostSecTotal` (`PAIR_MATCH`-də hər səviyyə başlayanda `step_started_at` əsasında hesablanır; `BLITZ`, `TRUE_FALSE`, `PATH_SIDE_NODE`-da run əsasında).
   - `NOW() > expiresAt` olarsa `410 ATTEMPT_EXPIRED` qayıdır; lakin **əvvəlki keçilmiş checkpoint/səviyyələrin XP-si qorunur** (`status = 'EXPIRED'`).
7. **Anti-cheat (`minMsPerAction` + `fraud_signals`):**
   - Server `elapsedMs = (NOW() - step_started_at)` ölçür (klient vaxtına inanmır).
   - `PAIR_MATCH`: `< 250 ms * completedPairs`; `TRUE_FALSE`: `< 400 ms * answeredStatements`; `BLITZ`: `< 800 ms * answeredQuestions`.
   - Pozulduqda sorğunu bloklamaq yerinə **`shadow-flag`** prinsipi ilə `game_attempts.fraud_flag = 'SPEED_ANOMALY'` yazılır və `game_fraud_signals` (`OPEN`, `source='GAMES'`) qeydi açılır; mövcud `/api/v1/admin/anti-cheat/signals/{signalId}` (`api-docs.json:2664`) üzərindən `SUPER_ADMIN` qərar verir (`SHADOW_FLAGGED` — reytinqdən gizlədilir, `CLEARED` — təmizlənir).
8. **Səhv təkrarı sinxronizasiyası:**
   - `game_global_settings.blitz_mistakes_sync = true` olduqda `BLITZ` və `RAPID_REVIEW` rejimində səhv cavablanan `Question` ID-ləri mövcud `exam_mistakes` cədvəlinə (`NOT_FIXED`) əlavə olunur.

---

## 6. Mobil API Müqaviləsi (`/api/v1/games/*`)

Standart başlıqlar:
- `Authorization: Bearer <accessToken>`
- `X-Track-Id: <trackUuid>` (opsional, yoxdursa aktiv istiqamət)
- `Idempotency-Key: <uuid>` (bütün yazan əməliyyatlarda **məcburi**)

### 6.1. Oyun kataloqu və aktiv rotasiya `🆕 YENİ`
`GET /api/v1/games/catalog`

İstifadəçinin cari istiqaməti üzrə aktiv `LEADERBOARD_FAB` oyununu, `PATH_SIDE_NODE` mövzu xəritəsi xülasəsini, `PRACTICE_HUB` rejimlərini, gündəlik qalan limitləri və `inProgressAttempt` məlumatını bir sorğuda qaytarır.

**Cavab `200 OK`:**
```json
{
  "trackId": "uuid",
  "timezone": "Asia/Baku",
  "serverTime": "2027-01-02T14:20:00+04:00",
  "globalKillSwitch": false,
  "dailyLimits": {
    "fabXpAttemptsUsed": 2,
    "fabXpAttemptsCap": 5,
    "fabXpAttemptsRemaining": 3,
    "practiceXpSessionsUsed": 1,
    "practiceXpSessionsCap": 3,
    "postCapPracticeAllowed": true
  },
  "xpBoostActive": false,
  "xpBoostUntil": null,
  "leaderboardFab": {
    "gameCode": "PAIR_MATCH",
    "phase": "PHASE_1",
    "title": "Cütünü tap",
    "placement": "LEADERBOARD_FAB",
    "eligibilityState": "AVAILABLE",
    "lockReason": null,
    "minWeeklyLessons": 1,
    "completedWeeklyLessons": 3,
    "windowStartsAt": "2027-01-01T00:00:00+04:00",
    "windowEndsAt": "2027-01-03T23:59:59+04:00",
    "energyCost": 10,
    "timeLimitSec": 105,
    "graceSec": 3,
    "levelCount": 9,
    "levelTargets": [15, 20, 25, 30, 35, 40, 48, 56, 65],
    "levelXp": [15, 20, 25, 30, 35, 40, 45, 50, 60],
    "maxXp": 320,
    "xpBoostEligible": true,
    "entranceAnimationEnabled": true,
    "timeBoost": {
      "enabled": true,
      "addSec": 30,
      "maxPerUnit": 1,
      "priceDiamonds": 10
    },
    "readiness": {
      "publishedCount": 64,
      "minRequired": 20,
      "ready": true
    },
    "inProgressAttemptId": null
  },
  "practiceHub": [
    {
      "gameCode": "PAIR_MATCH",
      "title": "Sərbəst cütləşdirmə",
      "energyCost": 0,
      "timed": false,
      "sessionXp": 10,
      "xpBoostEligible": false,
      "available": true,
      "readyTopicCount": 4
    },
    {
      "gameCode": "FLASHCARDS",
      "phase": "PHASE_2",
      "title": "Kartlar",
      "energyCost": 0,
      "timed": false,
      "sessionXp": 10,
      "xpBoostEligible": false,
      "available": false,
      "reason": "PHASE_NOT_ENABLED"
    }
  ],
  "pathNodes": [
    {
      "topicId": "uuid",
      "subjectId": "uuid",
      "gameCode": "PAIR_MATCH",
      "title": "Mövzu bonusu",
      "energyCost": 5,
      "timeLimitSec": 90,
      "levelXp": [15, 20, 30],
      "replayXpCap": 10,
      "bestStars": 2,
      "xpBoostEligible": true,
      "available": true
    }
  ]
}
```

### 6.2. Cəhd başlat / mövcud aktiv cəhdə qayıt `🆕 YENİ`
`POST /api/v1/games/{gameCode}/attempts`  
Başlıqlar: `Idempotency-Key*`, `X-Track-Id?`

**Sorğu:**
```json
{
  "placement": "LEADERBOARD_FAB",
  "expectedEnergyCost": 10,
  "subjectId": null,
  "topicId": null
}
```
(`subjectId` və `topicId` `PATH_SIDE_NODE` üçün məcburidir; `PRACTICE_HUB`-da opsional filtrdir.)

**Cavab `200 OK` (`GameAttemptResponse`):**
```json
{
  "attemptId": "uuid",
  "gameCode": "PAIR_MATCH",
  "placement": "LEADERBOARD_FAB",
  "sessionMode": "RANKED_FAB",
  "status": "IN_PROGRESS",
  "xpEligible": true,
  "xpMultiplier": 1,
  "chargedEnergy": 10,
  "energy": { "current": 15, "max": 25, "unlimited": false },
  "currentStep": 1,
  "totalSteps": 9,
  "stepTarget": 15,
  "timeLimitSec": 105,
  "graceSec": 3,
  "startedAt": "2027-01-02T14:22:00+04:00",
  "expiresAt": "2027-01-02T14:23:48+04:00",
  "timeBoostUsedForUnit": false,
  "timeBoostPriceDiamonds": 10,
  "timeBoostAddSec": 30,
  "payload": {
    "batchSeq": 1,
    "leftCards": [ { "id": "l1", "type": "TEXT", "text": "RAM", "imageUrl": null } ],
    "rightCards": [ { "id": "r1", "type": "TEXT", "text": "Operativ yaddaş", "imageUrl": null } ]
  }
}
```
*(Təhlükəsizlik: `PAIR_MATCH` cavabında heç vaxt `pairId` və ya eşləşmə açarı sızdırılmır — yalnız qarışdırılmış `leftCards[]` və `rightCards[]` qaytarılır. `BLITZ` üçün `questions[]` (`correctLabel` olmadan); `TRUE_FALSE` üçün `statements[]` (`isTrue` olmadan); `SEQUENCE` üçün qarışdırılmış `steps[]` qaytarılır.)*

### 6.3. Aktiv cəhdlər və bərpa `🆕 YENİ`
- `GET /api/v1/games/attempts/in-progress` → `GameAttemptResponse[]` (istifadəçinin bütün aktiv cəhdləri).
- `GET /api/v1/games/attempts/{attemptId}` → `GameAttemptResponse` (klient bağlanıb açıldıqda `expiresAt`, `currentStep`, cari `payload` və artıq tamamlanmış XP bərpa olunur).

### 6.4. `PAIR_MATCH` dinamik 5-sətir refill `🆕 YENİ`
`POST /api/v1/games/attempts/{attemptId}/batch`  
Başlıq: `Idempotency-Key*`

Yuxarı səviyyələrdə hədəf cüt sayı `15..65` olduğu halda ekranda yalnız 5 sətir saxlanır. Təsdiqlənmiş cütləri göndərərək növbəti 5-li / əvəzedici kartları alır:
```json
// Sorğu
{ "stepNo": 1, "batchSeq": 1, "matchedPairs": [ { "leftId": "l1", "rightId": "r4" } ] }

// Cavab 200 OK
{
  "acceptedPairs": [ { "leftId": "l1", "rightId": "r4", "correct": true } ],
  "wrongPairs": [],
  "matchedCount": 5,
  "targetCount": 15,
  "nextBatchSeq": 2,
  "refillLeftCards": [ { "id": "l6", "type": "TEXT", "text": "CPU", "imageUrl": null } ],
  "refillRightCards": [ { "id": "r6", "type": "TEXT", "text": "Mərkəzi prosessor", "imageUrl": null } ],
  "expiresAt": "2027-01-02T14:23:48+04:00"
}
```
*(Alternativ tək-sorğulu tamamlanma: kiçik batch-lərdə `step/complete` daxilində bütün `pairs[]` birdən göndərilə bilər; server hər iki halda bütün cütləri doğrulayır.)*

### 6.5. Səviyyə / Checkpoint / Ulduz tamamlama `🆕 YENİ`
`POST /api/v1/games/attempts/{attemptId}/steps/{stepNo}/complete`  
Başlıq: `Idempotency-Key*`

**Sorğu (`payload` `gameCode`-dan asılıdır):**
```json
// PAIR_MATCH
{ "pairs": [ { "leftId": "l1", "rightId": "r4" } ] }

// BLITZ / RAPID_REVIEW
{ "answers": [ { "questionId": "uuid", "label": "B" } ] }

// TRUE_FALSE
{ "answers": [ { "statementId": "uuid", "value": true } ] }

// SEQUENCE (Phase 2)
{ "orders": [ { "itemId": "uuid", "stepIds": ["s2", "s1", "s3"] } ] }
```

**Cavab `200 OK`:**
```json
{
  "attemptId": "uuid",
  "stepNo": 1,
  "passed": true,
  "correctCount": 15,
  "wrongCount": 1,
  "starsEarned": 3,
  "baseXp": 15,
  "xpMultiplier": 1,
  "awardedXp": 15,
  "attemptXp": 15,
  "weeklyXp": 255,
  "totalXp": 1595,
  "mistakesLogged": 0,
  "nextStep": 2,
  "nextStepTarget": 20,
  "nextExpiresAt": "2027-01-02T14:25:35+04:00",
  "nextPayload": { "batchSeq": 1, "leftCards": [], "rightCards": [] },
  "attemptStatus": "IN_PROGRESS",
  "leagueJoinedNow": false
}
```
Son addımda `nextStep = null`, `nextPayload = null`, `attemptStatus = "COMPLETED"`.

### 6.6. Taymer artırma (`Timer Boost`) `🆕 YENİ`
`POST /api/v1/games/attempts/{attemptId}/time-boost`  
Başlıq: `Idempotency-Key*`

```json
// Sorğu
{ "stepNo": 1, "expectedPriceDiamonds": 10 }

// Cavab 200 OK
{
  "attemptId": "uuid",
  "stepNo": 1,
  "addedSec": 30,
  "chargedDiamonds": 10,
  "newDiamondBalance": 140,
  "expiresAt": "2027-01-02T14:24:18+04:00",
  "timeBoostUsedForUnit": true
}
```
*(Run-taymerli oyunlarda — `BLITZ`, `TRUE_FALSE`, `PATH_SIDE_NODE` — `stepNo = 0` göndərilir. İkinci dəfə çağırıldıqda `409 TIME_BOOST_ALREADY_USED`.)*

### 6.7. Cəhdi bitirmə / tərk etmə `🆕 YENİ`
- `POST /api/v1/games/attempts/{attemptId}/finish` (`Idempotency-Key*`) → `GameAttemptSummaryResponse` (`status: "COMPLETED" | "EXPIRED"`, keçilən checkpoint/səviyyə XP-ləri qorunur, `bestCombo`, `correctCount`, `wrongCount`, `totalXpAwarded`).
- `POST /api/v1/games/attempts/{attemptId}/abandon` (`Idempotency-Key*`) → `status: "ABANDONED"`. Qazanılmış əvvəlki səviyyə XP-ləri silinmir; giriş enerjisi geri qaytarılmır (`409 ATTEMPT_NOT_ACTIVE` əgər artıq bitibsə).

### 6.8. `GET /api/v1/progress/daily-plan` genişlənməsi `🔧 GENİŞLƏNDİR`
`api-docs.json:8781` cavabındakı `PlanItemView.type` enum-una **`MINI_GAME`** əlavə edilir:
```json
{
  "type": "MINI_GAME",
  "gameCode": "PAIR_MATCH",
  "placement": "LEADERBOARD_FAB",
  "quizId": null,
  "subjectId": null,
  "topicId": null,
  "title": "Günün mini-oyunu: Cütünü tap",
  "count": 1,
  "done": false
}
```
İstifadəçi həmin gün `Asia/Baku` üzrə ən azı 1 `LEADERBOARD_FAB` və ya `PATH_SIDE_NODE` cəhdini tamamladıqda `done = true` olur.

### 6.9. Geriyə uyğun `deprecated` alias-lar `⛔ DEPRECATED`
- `GET /api/v1/gamification/leagues/current` cavabındakı `pairChallenge` obyekti saxlanır və daxilən `PAIR_MATCH` `game_configs` sətirindən oxunur (`enabled`, `energyCost`, `entranceAnimationEnabled`, `levelXp: [15..60]`, `maxXp: 320`).
- `POST /api/v1/gamification/pair-challenge/attempts` və `.../levels/{level}/complete` köhnə mobil versiyalar üçün adapter kimi saxlanır; eyni `game_attempts` və `game_pair_items` cədvəllərinə yazır (vurma cədvəli qayıtmır!). `403/409` OpenAPI cavab sxemi `ApiError`-a düzəldilir.

---

## 7. Admin API Müqaviləsi (`/api/v1/admin/games/*`) və RBAC Matrisi

### 7.1. RBAC İcazə Matrisi

| Əməliyyat sahəsi | `CONTENT_EDITOR` | `PRODUCT_ADMIN` | `SUPER_ADMIN` |
| --- | :---: | :---: | :---: |
| Məzmun bankları yarat/redaktə (`DRAFT` / `REVIEW`) + CSV/JSON dry-run/commit + AI `DRAFT` yaratma | ✅ | ✅ | ✅ |
| Məzmun statusunu `PUBLISHED` / `ARCHIVED` etmə, `DELETE` və `questions/eligibility` | ❌ | ✅ | ✅ |
| `GameConfig` oxuma, `placements`, `rollout_pct`, `locked_visibility`, `entrance_animation_enabled` | 👁️ (oxuma) | ✅ | ✅ |
| Rotasiya şablonu & override-ları (UTC+4) | 👁️ | ✅ | ✅ |
| Analitika & `readiness` hesabatı | 👁️ | ✅ | ✅ |
| İqtisadiyyat (`energy_cost`, `level_xp`, `time_boost_price_diamonds`, `daily_*_cap`, `xp_boost_eligible`) | 👁️ | 👁️ | ✅ |
| Global kill-switch (`global_kill_switch`, `kill_switch`) | ❌ | ❌ | ✅ |
| Anti-cheat siqnalları (`OPEN` / `SHADOW_FLAGGED` / `CLEARED`) + manual XP override | ❌ | 👁️ | ✅ |
| Audit jurnalı (`GET /api/v1/admin/audit?section=GAMES`) | ❌ | ✅ | ✅ |

### 7.2. Admin Endpoint Siyahısı

| Metod | Yol | RBAC | Təsvir |
| --- | --- | --- | --- |
| `GET` | `/api/v1/admin/games/catalog` | hamı | Track üzrə bütün `GameConfig` + `globalKillSwitch` + `readiness` xülasəsi |
| `PUT` | `/api/v1/admin/games/catalog/{gameCode}` | `PRODUCT_ADMIN`+ | Qeyri-iqtisadi konfiq (`enabled`, `placements`, `rolloutPct`, `lockedVisibility`, `entranceAnimationEnabled`; iqtisadi sahə göndərilərsə `403 INSUFFICIENT_ROLE`) |
| `PUT` | `/api/v1/admin/games/global-kill-switch` | `SUPER_ADMIN` | `{ "globalKillSwitch": true, "reason": "..." }` — bütün oyunları anında söndürür |
| `PUT` | `/api/v1/admin/games/catalog/{gameCode}/kill-switch` | `SUPER_ADMIN` | `{ "active": true, "reason": "..." }` — konkret oyunu anında söndürür |
| `GET` | `/api/v1/admin/games/economy` | hamı (oxuma) | Global + oyun-üzrə enerji/XP/almaz/limit dəyərləri |
| `PUT` | `/api/v1/admin/games/economy/global` | `SUPER_ADMIN` | `dailyXpAttemptCap`, `dailyPracticeXpCap`, `defaultLockedVisibility`, `blitzMistakesSync` |
| `PUT` | `/api/v1/admin/games/economy/{gameCode}` | `SUPER_ADMIN` | `fabEnergyCost`, `fabTimeLimitSec`, `levelTargets`, `levelXp`, `path*`, `practice*`, `timeBoost*`, `xpBoostEligible*`, `minMsPerAction` |
| `GET` | `/api/v1/admin/games/rotations` | hamı | Həftəlik şablon + aktiv/gələcək override-lar (`Asia/Baku`) |
| `PUT` | `/api/v1/admin/games/rotations/template` | `PRODUCT_ADMIN`+ | Həftəlik şablonu tam yenilə (kəsişmə yoxlaması `409 ROTATION_OVERLAP`) |
| `POST` | `/api/v1/admin/games/rotations/overrides` | `PRODUCT_ADMIN`+ | Tarix-vaxt override-u yarat |
| `DELETE` | `/api/v1/admin/games/rotations/overrides/{overrideId}` | `PRODUCT_ADMIN`+ | Override-u sil |
| `GET` | `/api/v1/admin/games/rotations/preview?days=14` | hamı | Qarşıdakı `N` günün effektiv `LEADERBOARD_FAB` cədvəli (`UTC+4`) |
| `GET` | `/api/v1/admin/games/readiness` | hamı | Track-səviyyəli və mövzu-səviyyəli `PUBLISHED` sayğacları vs minimum hədlər |
| `GET`/`POST`/`PUT` | `/api/v1/admin/games/banks/{bankType}[/{id}]` | `CONTENT_EDITOR`+ | `{bankType}` ∈ `pairs \| statements \| sequences \| questions` (`pairs` → `game_pair_items`, `statements` → `game_statement_items`, `sequences` → `game_sequence_items`) |
| `DELETE` | `/api/v1/admin/games/banks/{bankType}/{id}` | `PRODUCT_ADMIN`+ | Bank elementini silmə (`CONTENT_EDITOR` yalnız `REVIEW` təklif edir) |
| `POST` | `/api/v1/admin/games/banks/{bankType}/{id}/transition` | `CONTENT_EDITOR` (`DRAFT`/`REVIEW`) · `PRODUCT_ADMIN`+ (`PUBLISHED`/`ARCHIVED`) | Tək element status keçidi (`409 INVALID_STATUS_TRANSITION`) |
| `POST` | `/api/v1/admin/games/banks/{bankType}/bulk-transition` | `CONTENT_EDITOR` (`DRAFT`/`REVIEW`) · `PRODUCT_ADMIN`+ (`PUBLISHED`/`ARCHIVED`) | Toplu status keçidi (`{ ids[], status }`) |
| `POST` | `/api/v1/admin/games/banks/{bankType}/import/dry-run` | `CONTENT_EDITOR`+ | CSV/JSON dry-run yoxlama; bazaya yazmır, `game_import_jobs` (`PREVIEWED`) və `importJobId` qaytarır |
| `POST` | `/api/v1/admin/games/banks/{bankType}/import/commit` | `CONTENT_EDITOR`+ | `{ "importJobId": "uuid" }` — `external_ref` üzrə idempotent yazma (həmişə `DRAFT` statusunda) |
| `POST` | `/api/v1/admin/games/banks/{bankType}/ai-generate-drafts` | `CONTENT_EDITOR`+ | Opsional AI qaralama generasiyası (heç vaxt avtomatik `PUBLISHED` olmur!) |
| `PUT` | `/api/v1/admin/games/banks/questions/{questionId}/eligibility` | `PRODUCT_ADMIN`+ | Mövcud `questions` üçün `estimatedSec`, `hasImage`, `gameEligible` yeniləməsi |
| `GET` | `/api/v1/admin/games/analytics?from=&to=&gameCode=` | `PRODUCT_ADMIN`+ | DAU, tamamlama faizi, orta səviyyə, enerji/almaz sərfi, XP dağılımı |
| `GET` | `/api/v1/admin/anti-cheat/signals` | `PRODUCT_ADMIN` (oxuma) / `SUPER_ADMIN` | ✅ Mövcud (`api-docs.json:12244`); `source=GAMES` + `type=SPEED_ANOMALY \| DUPLICATE_BURST \| CLOCK_SKEW` və `status=OPEN \| SHADOW_FLAGGED \| CLEARED` genişlənməsi |
| `PUT` | `/api/v1/admin/anti-cheat/signals/{signalId}` | `SUPER_ADMIN` | ✅ Mövcud (`api-docs.json:2664`); `{ "status": "SHADOW_FLAGGED \| CLEARED", "note": "..." }` |
| `GET`/`PUT` | `/api/v1/admin/anti-cheat/users/{userId}` | `SUPER_ADMIN` | ✅ Mövcud (`api-docs.json:2581`); hesabın shadow-flag vəziyyətini oxu/dəyiş |
| `GET` | `/api/v1/admin/audit?section=GAMES` | `PRODUCT_ADMIN`+ | ✅ Mövcud (`api-docs.json:12094`); `section` filtri case-insensitive (`GAMES` ↔ `games`, yolun `/admin/`-dən sonrakı ilk seqmenti) |
| `GET`/`PUT` | `/api/v1/admin/gamification/pair-challenge` | `SUPER_ADMIN` | `⛔ DEPRECATED` (`api-docs.json:2196`) — `PAIR_MATCH` `game_configs` aliası (`Deprecation: true`) |

**Audit log qaydaları:** Hər mutasiya (`PUT`, `POST`, `DELETE`) `audit_logs` cədvəlinə `section = 'GAMES'`, kanonik `action` (`UPDATE_CATALOG`, `GLOBAL_KILL_SWITCH`, `TOGGLE_GAME_KILL_SWITCH`, `UPDATE_ROTATION_TEMPLATE`, `CREATE_OVERRIDE`, `DELETE_OVERRIDE`, `UPDATE_ECONOMY`, `TRANSITION_ITEM`, `BULK_TRANSITION`, `IMPORT_COMMIT`, `AI_GENERATE_DRAFTS`, `REVIEW_FRAUD_SIGNAL`), `actor_id`, `track_id`, `target_id` və DB sütunları `before_json` / `after_json` (API JSON cavabında `beforeJson` / `afterJson`) ilə yazılır.

---

## 8. Xəta Kodları (`ApiError`)

Standart format (`api-docs.json:12890`): `{ "code", "message", "status", "timestamp", "details", "paywall" }`.

| HTTP | `code` | Nə vaxt qaytarılır | Balansa təsir |
| ---: | --- | --- | --- |
| `400` | `VALIDATION_ERROR` | Səhv param, `leftText > 48`, `statementText > 140`, `orderedSteps` 3–6 xaricində | Yox |
| `401` | `SESSION_REPLACED` | Hesaba başqa cihazdan daxil olunub | Yox |
| `403` | `FEATURE_DISABLED` | Qlobal feature flag / `globalKillSwitch` aktivdir | Yox |
| `403` | `CHALLENGE_DISABLED` | `enabled = false` və ya `kill_switch = true` | Yox |
| `403` | `PAYWALL_REQUIRED` | Ödənişli/PRO tələb edən əməliyyat (`paywall` obyekti doludur) | Yox |
| `403` | `INSUFFICIENT_ROLE` | Admin rolu tələb olunan əməliyyata çatmır | Yox |
| `403` | `GAME_NOT_ELIGIBLE` | `minWeeklyLessons` ödənməyib və ya `rankingsEnabled = false` (`RANKED_FAB`) | Yox |
| `403` | `TOPIC_NOT_UNLOCKED` | `PATH_SIDE_NODE` mövzusu açılmayıb / ≥1 quiz bitməyib | Yox |
| `404` | `ATTEMPT_NOT_FOUND` | Cəhd tapılmadı və ya başqa istifadəçiyə məxsusdur | Yox |
| `409` | `PRICE_CHANGED` | `expectedEnergyCost` / `expectedPriceDiamonds` server dəyərindən fərqlidir | Yox |
| `409` | `INSUFFICIENT_ENERGY` | Enerji çatmır (`details: { currentEnergy, energyCost, missingEnergy }`) | Yox |
| `409` | `INSUFFICIENT_DIAMONDS` | `Timer Boost` üçün almaz çatmır | Yox |
| `409` | `TIME_BOOST_ALREADY_USED` | Səviyyə/run başına maks 1 boost istifadə olunub | Yox |
| `409` | `CHALLENGE_ALREADY_STARTED` | `⛔ DEPRECATED` — köhnə `pair-challenge` aliasında paralel başlatma konflikti | Yox |
| `409` | `ATTEMPT_ALREADY_IN_PROGRESS` | Başqa placement/game aktiv konflikti olduqda (`details: { activeAttemptId }`) | Yox |
| `409` | `ATTEMPT_NOT_ACTIVE` | Bitmiş/tərk edilmiş cəhdə `boost`/`abandon`/`batch` göndərildi | Yox |
| `409` | `CONTENT_NOT_READY` | `PUBLISHED` element sayı `min_published_items`-dən azdır | Yox |
| `409` | `ROTATION_OVERLAP` | Admin rotasiya qaydaları eyni `dow` aralığında kəsişir | Yox |
| `409` | `INVALID_STEP_SEQUENCE` | Səviyyə atlama cəhdi (`stepNo != currentStep`) | Yox |
| `409` | `INVALID_STATUS_TRANSITION` | İcazəsiz status keçidi (məs. `DRAFT → PUBLISHED` `CONTENT_EDITOR` ilə və ya `ARCHIVED → PUBLISHED`) | Yox |
| `409` | `DUPLICATE_ITEM` | Eyni `track_id` + `external_ref` və ya duplikat bank elementi | Yox |
| `410` | `ATTEMPT_EXPIRED` | `NOW() > expiresAt` (grace daxil); əvvəlki checkpoint XP qorunur | Yox |
| `422` | `IDEMPOTENCY_KEY_REUSED` | Eyni `Idempotency-Key` fərqli sorğu body-si ilə təkrar göndərilib | Yox |
| `429` | `DAILY_GAME_CAP_REACHED` | `post_cap_practice_allowed = false` olduqda `dailyXpAttemptCap = 5` keçilib | Yox |
| `429` | `RATE_LIMITED` | Sorğu tezliyi limiti keçilib | Yox |

---

## 9. Geriyə Uyğunluq, Miqrasiya və Fazalı Buraxılış Planı

1. **DB miqrasiyası (sıfır fasiləli):**
   - Yeni `game_*` cədvəllərini və `questions` sütunlarını (`estimated_sec`, `has_image`, `game_eligible`) yarat.
   - `track_mag` üçün 6 `game_configs` sətirini seed et (`PAIR_MATCH`, `BLITZ`, `TRUE_FALSE` → `PHASE_1`, `enabled=false`; `SEQUENCE`, `FLASHCARDS`, `RAPID_REVIEW` → `PHASE_2`, `enabled=false`).
   - Default `game_rotation_rules` sətirlərini seed et (B.e.–Ç.a. `BLITZ`, Çərş.–C.a. `TRUE_FALSE`, Cümə–Bazar `PAIR_MATCH`).
   - Köhnə `pair_challenge_attempts` tarixçəsi `xp_history` (`reason = 'PAIR_CHALLENGE'`) ilə toxunulmaz saxlanır.
2. **Phase 1 (MVP):** `PAIR_MATCH`, `BLITZ`, `TRUE_FALSE`, `LEADERBOARD_FAB` rotasiyası, `PATH_SIDE_NODE`, `PRACTICE_HUB` (sərbəst `PAIR_MATCH` + mövcud `Səhvlərimi təmizlə`), `REWARDS_QUEST` (`daily-plan` `MINI_GAME`), `Timer Boost`, OpenAPI `ApiError` & `ShopItemView` düzəlişləri.
3. **Phase 2:** `SEQUENCE` (`game_sequence_items`), `FLASHCARDS` (`game_pair_items` ortaq), `RAPID_REVIEW`, multi-track (`track_dq`, `track_abit`, `track_miq`) kontent hazır olduqda toggle ilə aktivləşdirmə.
4. **Legacy sunset:** Yeni mobil versiya `rollout_pct = 100` olduqdan sonra (min. 60 gün) `pairChallenge` aliası və `GET/PUT /api/v1/admin/gamification/pair-challenge` ləğv edilir.

---

## 10. Qəbul Meyarları (Backend)

1. `GET /api/v1/games/catalog` `Asia/Baku` vaxtı ilə B.e.–Ç.a. `BLITZ`, Çərş.–C.a. `TRUE_FALSE`, Cümə–Bazar `PAIR_MATCH` qaytarır; admin override aktiv olduqda override üstün olur; kill-switch aktiv olduqda oyun dərhal gizlənir.
2. `track_mag` üzrə `PUBLISHED` sayı həddən aşağıdırsa (`PAIR_MATCH < 20`, `TRUE_FALSE < 15`, `BLITZ < 15`, `SEQUENCE < 10`, `FLASHCARDS < 10`), server oyunu gizlədir və start sorğusunda `409 CONTENT_NOT_READY` qaytarır.
3. `PAIR_MATCH` 9 səviyyəli `LEADERBOARD_FAB` cəhdi 10 enerji (PRO = 0) çıxır; `[15,20,25,30,35,40,45,50,60]` cəmi dəqiq `320 XP` yazır; eyni `Idempotency-Key` + eyni payload balansı ikinci dəfə azaltmır, fərqli payload `422 IDEMPOTENCY_KEY_REUSED` qaytarır.
4. `BLITZ` (`10` enerji, `105s`, `[10,20,40]` = `70 XP`) və `TRUE_FALSE` (`8` enerji, `90s`, `[10,15,30]` = `55 XP`) vaxt bitdikdə (`410 ATTEMPT_EXPIRED`) artıq keçilmiş checkpoint XP-lərini qoruyur.
5. `PATH_SIDE_NODE` `5` enerji çıxır; ilk 3 ulduzlu run `65 XP`, təkrar run maksimum `10 XP` verir.
6. `PRACTICE_HUB` `0` enerji çıxır, `rankingsEnabled = false` istifadəçi üçün də işləyir, `dailyPracticeXpCap = 3` (`30 XP/gün`) sonrası `0 XP` verir və `XP_BOOST` (`2×`) **heç vaxt** tətbiq edilmir.
7. `dailyXpAttemptCap = 5` dolduqdan sonra 6-cı `LEADERBOARD_FAB` cəhdi `xpEligible = false` (`0 XP`) məşq rejiminə keçir (və ya toggle bağlıdırsa `429 DAILY_GAME_CAP_REACHED`).
8. `Timer Boost` (`+30 san`, default `10 almaz`) səviyyə/run başına maks `1` dəfə işləyir, `diamond_transactions.reason = 'GAME_TIME_BOOST'` yazır; ikinci sorğu `409 TIME_BOOST_ALREADY_USED`, köhnə qiymət `409 PRICE_CHANGED` qaytarır.
9. `PAIR_MATCH < 250 ms/pair`, `TRUE_FALSE < 400 ms/stmt`, `BLITZ < 800 ms/q` aşkar edildikdə `game_fraud_signals` (`OPEN`, `SPEED_ANOMALY`) yazılır, sorğu shadow-flag edilir.
10. `CONTENT_EDITOR` statusu `PUBLISHED` etməyə, `DELETE` etməyə və ya `energy_cost` dəyişməyə cəhd etdikdə `403 INSUFFICIENT_ROLE` alır; `AI draft` heç vaxt avtomatik `PUBLISHED` olmur; bütün admin mutasiyaları `GET /api/v1/admin/audit?section=GAMES` altında `beforeJson`/`afterJson` diff ilə görünür.
11. `Question.difficulty = 'HARD'` `BLITZ` / `RAPID_REVIEW` cavablarında `'HIGH'` kimi map olunur; `GET /api/v1/progress/daily-plan` `type: "MINI_GAME"` elementini qaytarır.
12. `api-docs.json` yeniləməsində `pair-challenge` `403/409` cavab sxemləri `ApiError`-a, `ShopView.items` isə ayrıca `ShopItemView` sxeminə düzəldilir.
