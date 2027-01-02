# HazırOl · Çoxoyunlu Mini-Oyun Sistemi — Admin Panel və Backend İdarəetmə Sənədi

**Tarix:** 2 yanvar 2027  
**Əlaqəli əsas sənədlər:** `docs/duolingo-oyunlar-backend-spec.md`, `docs/duolingo-oyunlar-flutter-plani.md`, `docs/duolingo-liderler-admin-panel-spec.md`  
**Əhatə dairəsi:** Backend (Admin API + RBAC/audit/readiness nəzarəti) və Admin Panel (Frontend UI — 6 tab)  
**API Prefiksi:** `/api/v1/admin/games` (audit: `/api/v1/admin/audit?section=GAMES`, anti-cheat: `/api/v1/admin/anti-cheat/*`)  
**Vaxt qurşağı:** Bakı vaxtı (`Asia/Baku`, `UTC+4`, DST yoxdur)

---

## 1. Məqsəd və Köhnə Hissələrin Konsolidasiyası

Bu sənəd HazırOl-un tək `PairChallenge` mini-oyunundan **çoxoyunlu mini-oyun platformasına** (`PAIR_MATCH`, `BLITZ`, `TRUE_FALSE`, Phase 2: `SEQUENCE`, `FLASHCARDS`, `RAPID_REVIEW`) keçidinin **Admin Panel (`Oyunlaşdırma → Mini-oyunlar`)** tərəfindən tam idarə olunması üçün backend və frontend tələblərini müəyyən edir.

### Əvəz edilən / `deprecated` alias kimi saxlanılan köhnə hissələr
1. **`Oyunlaşdırma → Liqalar → Ayarlar & Cütünü tap` kartı** (`docs/duolingo-liderler-admin-panel-spec.md`, Tab 2): köhnə tək-oyun sahələri yeni **`Oyunlaşdırma → Mini-oyunlar`** bölməsinə köçürülür. `Liqalar` ekranında yalnız yeni bölməyə keçid linki və oxumaq üçün cari `LEADERBOARD_FAB` xülasəsi qalır.
2. **`GET/PUT /api/v1/admin/gamification/pair-challenge`** (`api-docs.json:2196`) və `GET /api/v1/gamification/leagues/current` içindəki `pairChallenge` bloku geriyə uyğunluq üçün **`deprecated` alias** kimi saxlanılır; bütün yeni admin yazmaları `/api/v1/admin/games/*` üzərindən aparılır.
3. **Köhnə `PAIR_MATCH` defoltları birləşdirilir (drift düzəlişi):**
   - `enabled`: `docs/backend-duzelishler-2026-12-25.md:213` (`false`) və `docs/duolingo-liderler-admin-panel-spec.md:69` (`true`) ziddiyyəti bağlanır — **`PAIR_MATCH.enabled` defolt `false`-dur**; yalnız `PUBLISHED` məzmun sayı `>= 20` və aktiv rotasiya olduqda açılır.
   - `energyCost`: `15` əvəzinə **`10`** (`LEADERBOARD_FAB`); `levelXp`: köhnə `1080 XP` balansı aradan qaldırılır → **`[15, 20, 25, 30, 35, 40, 45, 50, 60]` (maks `320 XP`)**.
   - Vurma cədvəli (`2×2..10×6`) əsas rejimdən çıxarılır; yalnız Məntiq (`sub_log`) üçün `game_pair_items` cədvəlində optional `subCategory = MATH_FAST` kimi saxlanıla bilər.
   - `section = 'GAMES'` audit süzgəci mövcud `GET /api/v1/admin/audit` (`api-docs.json:12094`, `size <= 100`) müqaviləsinə tam uyğundur (`section` — `/admin/`-dən sonrakı ilk yol seqmenti, yəni `games`; case-insensitive uyğunlaşdırma və `GAMES` aliası backend-də təmin edilir).

### Oyun kataloqu və buraxılış mərhələsi (`gameCode`)

| `gameCode` | Adı (AZ) | Mərhələ | Məzmun bankı | Min `PUBLISHED` həddi |
| :--- | :--- | :--- | :--- | ---: |
| `PAIR_MATCH` | Cütünü tap | Phase 1 (MVP) | `game_pair_items` | **`20`** |
| `BLITZ` | Sürətli Blitz | Phase 1 (MVP) | `Question` (`estimated_sec <= 15`, `has_image = false`, `game_eligible = true`) | **`15`** |
| `TRUE_FALSE` | Doğru / Yanlış Sprint | Phase 1 (MVP) | `game_statement_items` | **`15`** |
| `SEQUENCE` | Ardıcıllıq / Sıralama | Phase 2 | `game_sequence_items` | **`10`** |
| `FLASHCARDS` | Kartlar | Phase 2 | `game_pair_items` (100% paylaşılır) | **`10`** |
| `RAPID_REVIEW` | Mövzu Təkrarı | Phase 2 | `Question` (`estimated_sec <= 15`, `has_image = false`, `game_eligible = true`) | **`15`** |

---

## 2. İdarəetmə Çərçivəsi, Qüvvəyə Minmə Qaydaları və RBAC

### 2.1. Nə idarə olunur, nə sabit qalır?

| Bölmə | Admin paneldən idarə olunanlar | Tətbiq qaydası (Effective-Time) |
| :--- | :--- | :--- |
| **1. Kataloq & Qaydalar** | `enabled`, `killSwitch` (oyun-səviyyəli), `phase`, `placements[]`, `entranceAnimationEnabled`, `minAppVersion`, `rolloutPct`, `lockedVisibility` (`HIDDEN \| LOCKED_PREVIEW`), `minWeeklyLessons`, `trackEnabled` (`track_mag`, gələcək `track_dq`, `track_abit`, `track_miq`) | Redis keşi dərhal sıfırlanır (`<= 30 san`). **Artıq başlamış cəhdlərə təsir etmir** — öz ilkin snapshot qaydaları ilə bitir |
| **2. Rotasiya Təqvimi** | `LEADERBOARD_FAB` həftəlik defolt şablonu (B.e.–Ç.a. `BLITZ`, Ç.–C.a. `TRUE_FALSE`, Cümə–Bazar `PAIR_MATCH`) və konkret tarix/saat `override` pəncərələri (`Asia/Baku`) | Yalnız cari dəqiqədən sonrakı və ya aktiv pəncərələrdə icra olunur; eyni anda **`LEADERBOARD_FAB`-da maks 1 aktiv oyun** məcburidir |
| **3. İqtisadiyyat & Limitlər** | Giriş enerjisi (`0..25`), `levelXp[]`, `levelTargets[]`, `timeLimitSec`, `graceSec`, `Timer Boost` (`+30 san`, default `10 almaz`), `dailyXpAttemptCap` (`5`), `dailyPracticeXpCap` (`3`), `postCapPracticeAllowed`, `pathReplayXpCap` (`10`), `xpBoostEligibleFab/Path`, `minMsPerAction`, `blitzMistakesSync` | Yalnız **yeni cəhdlərə** tətbiq olunur; köhnə qiyməti göndərən klient `409 PRICE_CHANGED` alır |
| **4. Məzmun Bankları** | `game_pair_items`, `game_statement_items`, `game_sequence_items` (Phase 2) və `Question` `game_eligible` bayraqları; `DRAFT → REVIEW → PUBLISHED → ARCHIVED` axını; CSV/JSON dry-run import; opsional AI `DRAFT` generasiyası | `PUBLISHED` olmayan elementlər mobil API-yə çıxmır. Say həddən aşağı düşərsə server həmin oyun/mövzunu **avtomatik gizlədir** |
| **5. Analitika & Anti-Cheat** | Oyun/yerləşmə/fənn üzrə KPI-lar, `game_fraud_signals` növbəsi (mövcud `/api/v1/admin/anti-cheat/*` ilə), `SHADOW_FLAGGED` / `CLEARED` qərarları, şübhəli istifadəçi tarixçəsi | Bütün moderasiya qərarları audit jurnalına yazılır (`reason` məcburidir) |
| **6. Audit Jurnalı** | `GET /api/v1/admin/audit?section=GAMES` süzgəcli axtarış, DB `before_json` / `after_json` (API JSON: `beforeJson` / `afterJson`) vizual diff | Dəyişdirilməz (read-only / append-only) |

**Sabit qalan sistem qaydaları (paneldən dəyişdirilmir):**
- 6 `gameCode` identifikatoru və 4 `placement` (`LEADERBOARD_FAB`, `PATH_SIDE_NODE`, `PRACTICE_HUB`, `REWARDS_QUEST`).
- Mini-oyunlar **yalnız enerji** ilə qiymətlənir (PRO limitsiz enerji = `0`); sual-başı `-1` enerji çıxılması **yoxdur**. `Timer Boost` yeganə almaz xərcidir (`diamond_transactions.reason = 'GAME_TIME_BOOST'`).
- Almazla satılan sınaqlardan (`TOPIC_MOCK`, `SUBJECT_MOCK`, `GENERAL_MOCK`, `CUSTOM_PRACTICE`) fərqli olaraq, enerji ilə girilən `LEADERBOARD_FAB` və `PATH_SIDE_NODE` XP-ləri `league_cohort_members.weekly_xp`-ə yazılır (`join-on-first-XP` işləyir).
- `PRACTICE_HUB` heç vaxt rotasiyaya girmir, taymersiz və `0` enerjidir, `XP_BOOST` (`2×`) almır.
- Vaxt qurşağı: **`Asia/Baku` (`UTC+4`)**, API timestamp-ləri ISO-8601 UTC.
- AI generasiyası **heç vaxt** avtomatik `PUBLISHED` ola bilməz — həmişə `DRAFT` yaranır.

### 2.2. RBAC Matrisi

Bütün endpoint-lər `Authorization: Bearer <adminAccessToken>` (+ istehsalda məcburi MFA və opsional IP allowlist — `docs/izi-greenfield-backend-blueprint.md:101`) tələb edir. Aşağıdakı 3 əsas rol bu modulun icazə sərhədidir:

| İcazə / Əməliyyat | `CONTENT_EDITOR` | `PRODUCT_ADMIN` | `SUPER_ADMIN` |
| :--- | :---: | :---: | :---: |
| Kataloq, rotasiya, readiness və analitikanı **oxumaq** | ✅ | ✅ | ✅ |
| Məzmun bankı CRUD (`DRAFT` / `REVIEW` yaratma, redaktə) | ✅ | ✅ | ✅ |
| CSV/JSON toplu import (dry-run + `DRAFT` kimi yükləmə) | ✅ | ✅ | ✅ |
| AI `DRAFT` generasiyası başlatmaq | ✅ | ✅ | ✅ |
| Məzmunu **`PUBLISHED` / `ARCHIVED`** etmək (təsdiq) | ❌ (`403`) | ✅ | ✅ |
| Kataloq `enabled`, `placements[]`, `rolloutPct`, `minAppVersion`, `trackEnabled` | ❌ (`403`) | ✅ | ✅ |
| Rotasiya şablonu və `override` pəncərələri | ❌ (`403`) | ✅ | ✅ |
| `Question` bankında `game_eligible` bayrağını dəyişmək | ✅ (`REVIEW` təklifi) | ✅ | ✅ |
| **İqtisadiyyat** (enerji, `levelXp`, `Timer Boost` almazı, gündəlik limitlər, `xpBoostEligibleFab/Path`) | ❌ (`403`) | ❌ (`403`) | ✅ |
| **Qlobal / oyun kill-switch** (`globalKillSwitch = true`, `killSwitch = true`) | ❌ (`403`) | ❌ (`403`) | ✅ |
| **Anti-cheat / `game_fraud_signals` override** (`SHADOW_FLAGGED`, `CLEARED`, `minMsPerAction`) | ❌ (`403`) | ❌ (yalnız oxu) | ✅ |
| Audit jurnalını oxumaq (`section=GAMES`) | ❌ | ✅ (yalnız `GAMES`) | ✅ (hamısı) |

> **Qeyd:** Köhnə admin sənədlərindəki `ROLE_GAME_ADMIN` / `ROLE_SUPER_ADMIN` adları ilə uyğunluq: backend-də `ROLE_SUPER_ADMIN` → `SUPER_ADMIN`, `ROLE_GAME_ADMIN` → `PRODUCT_ADMIN` səviyyəsinə xəritələnir; mövcud `ROLE_CONTENT_EDITOR` / redaktor rolu `CONTENT_EDITOR` hüquqlarını alır. Qadağan olunmuş əməliyyatda backend `403 FORBIDDEN` (`code: "INSUFFICIENT_ROLE"`) qaytarır, UI-da isə müvafiq düymələr gizlədilir və ya kilidli tooltip ilə göstərilir.

---

## 3. Backend İnteqrasiyası və Admin API Müqaviləsi

### 3.1. Əlaqəli DB Cədvəlləri (Xülasə — tam DDL `docs/duolingo-oyunlar-backend-spec.md`)

- `game_global_settings` (singleton **per track**, PK = `track_id`): `daily_xp_attempt_cap` (`5`), `daily_practice_xp_cap` (`3`), `global_kill_switch`, `default_locked_visibility` (`LOCKED_PREVIEW | HIDDEN`), `blitz_mistakes_sync`, `version`, `updated_by`, `updated_at`.
- `game_configs` (`UNIQUE (track_id, game_code)`): `phase`, `title_az`, `description_az`, `content_source`, `enabled`, `kill_switch`, `entrance_animation_enabled`, `placements[]`, `fab_energy_cost`, `fab_time_limit_sec`, `grace_sec`, `level_xp_json`, `level_targets_json`, `max_xp_per_run`, `path_energy_cost`, `path_time_limit_sec`, `path_level_xp_json`, `path_replay_xp_cap`, `practice_energy_cost` (`= 0`), `practice_session_xp`, `min_weekly_lessons`, `locked_visibility`, `min_published_items`, `xp_boost_eligible_fab`, `xp_boost_eligible_path`, `xp_boost_eligible_practice` (`= FALSE`), `time_boost_enabled`, `time_boost_sec`, `time_boost_max_per_unit`, `time_boost_price_diamonds`, `min_ms_per_action`, `post_cap_practice_allowed`, `rollout_pct`, `min_app_version`, `rules_json`, `version`.
- `game_rotation_rules`: `LEADERBOARD_FAB` (və `REWARDS_QUEST`) həftəlik şablon qaydaları (`start_dow..end_dow`, `start_time..end_time`, `priority`, `active`, `Asia/Baku`).
- `game_rotation_overrides`: konkret tarix/saat `override` pəncərələri (`starts_at`, `ends_at`, `reason`, `priority`, `active`).
- `game_pair_items`: `PAIR_MATCH` + `FLASHCARDS` ortaq bankı (`left_text <= 48`, `right_text <= 48`, `left_type|right_type`, `sub_category?`, `example_note`, `explanation`, `difficulty`, `status`).
- `game_statement_items`: `TRUE_FALSE` bankı (`statement_text <= 140`, `is_true`, `short_note <= 180`, `difficulty`, `status`).
- `game_sequence_items` (Phase 2): `SEQUENCE` bankı (`prompt`, `ordered_steps` 3–6 addım, `explanation`, `difficulty`, `status`).
- `questions` (mövcud genişlənmə): `estimated_sec`, `has_image`, `game_eligible` (`BLITZ` və `RAPID_REVIEW` üçün).
- `game_attempts`, `game_attempt_steps`, `game_time_boosts`, `game_daily_counters`, `game_topic_progress` & `game_idempotency_keys` (`START | BATCH | STEP_COMPLETE | TIME_BOOST | FINISH | ABANDON`): cəhd snapshot-u (`config_snapshot_json`, `expires_at`, `boost_sec_total`), idempotentlik açarları.
- `game_import_jobs` (`id`, `track_id`, `bank_type`, `status`, `summary_json`, `errors_json`, `created_by`, `created_at`): CSV/JSON dry-run → commit və AI `DRAFT` işlərinin tarixçəsi.
- `game_fraud_signals` (`status`: `OPEN | SHADOW_FLAGGED | CLEARED`, mövcud `/api/v1/admin/anti-cheat/*` endpoint-lərinə inteqrasiya olunur) və `admin_audit_log` / `/api/v1/admin/audit` (`section = 'GAMES'`; DB sütunları: `before_json`, `after_json`; API JSON sahələri: `beforeJson`, `afterJson`).

> **Snapshot qaydası:** Cəhd yaradıldıqda (`POST /api/v1/games/{gameCode}/attempts`) enerji, taymer, `levelXp`, `levelTargets`, `Timer Boost` qiyməti və `minMsPerAction` dəyərləri `game_attempts.config_snapshot_json`-a kopyalanır. Admin həmin anda dəyişiklik etsə belə davam edən oyun pozulmur.

### 3.2. Standart Header və Xəta Zərfi

- Header-lər: `Authorization: Bearer <adminAccessToken>`, `X-Track-Id: <uuid>` (bütün track-scoped sorğularda UUID; `GET` endpoint-lərində `?trackId={uuid}` query parametri header-i üstələyə bilər), `Accept-Language: az`, `Idempotency-Key: <uuid>` (import commit və toplu təsdiqdə).
- Standart xəta formatı (`ApiError`): `{ code, message, status, timestamp, details }`.
- Əsas admin xəta kodları:
  - `400 VALIDATION_ERROR` (mənfi/aralıqdan kənar dəyər, boş `reason`, `leftText > 48`, `statementText > 140`, `orderedSteps` < 3 və ya > 6, düzgün olmayan tarix aralığı)
  - `403 INSUFFICIENT_ROLE` (RBAC pozuntusu)
  - `409 ROTATION_OVERLAP` (`LEADERBOARD_FAB`-da eyni vaxta iki aktiv oyun/override)
  - `409 CONTENT_NOT_READY` (`enabled = true` cəhdi, lakin `PUBLISHED` sayı minimum həddən aşağıdır)
  - `409 INVALID_STATUS_TRANSITION` (məs. `ARCHIVED → PUBLISHED` yox, əvvəl `REVIEW` tələbi)
  - `409 DUPLICATE_ITEM` (eyni track/mövzuda dublikat cüt/ifadə)

### 3.3. Admin API Endpoint İnteqrasiya Cədvəli

| Tab / Bölmə | Metod və Yol | Rol (min) | Məqsəd |
| :--- | :--- | :--- | :--- |
| **Kataloq & Qaydalar** | `GET /api/v1/admin/games/catalog?trackId={uuid}` | `CONTENT_EDITOR` | Bütün oyunların konfiqi, `readiness` statusu, `publishedCount` və fənn bölgüsü |
| | `PUT /api/v1/admin/games/catalog/{gameCode}` | `PRODUCT_ADMIN` | `enabled`, `placements[]`, `rolloutPct`, `minAppVersion`, `entranceAnimationEnabled`, `trackEnabled` yeniləmə (`readiness` yoxlanır) |
| | `PUT /api/v1/admin/games/catalog/{gameCode}/kill-switch` | `SUPER_ADMIN` | Tək oyun üçün təcili `killSwitch` (`true/false`) və məcburi `reason` (`TOGGLE_GAME_KILL_SWITCH`) |
| | `PUT /api/v1/admin/games/global-kill-switch` | `SUPER_ADMIN` | `globalKillSwitch` (`true/false`) və məcburi `reason` (`GLOBAL_KILL_SWITCH`) |
| **Rotasiya Təqvimi** | `GET /api/v1/admin/games/rotations?trackId={uuid}&from={YYYY-MM-DD}&to={YYYY-MM-DD}` | `CONTENT_EDITOR` | Defolt həftəlik şablon + tarix aralığındakı override pəncərələri + effektiv həll edilmiş təqvim |
| | `GET /api/v1/admin/games/rotations/preview?trackId={uuid}&days=14` | `CONTENT_EDITOR` | Qarşıdakı `N` gün (`Asia/Baku`) üçün effektiv həll edilmiş `LEADERBOARD_FAB` rotasiya önizləməsi |
| | `PUT /api/v1/admin/games/rotations/template` | `PRODUCT_ADMIN` | Həftəlik `LEADERBOARD_FAB` şablonunu yeniləmək (boşluq/üst-üstə düşmə yoxlaması ilə; `UPDATE_ROTATION_TEMPLATE`) |
| | `POST /api/v1/admin/games/rotations/overrides` | `PRODUCT_ADMIN` | Xüsusi tarix/saat `override` yaratmaq (`409 ROTATION_OVERLAP` / `409 CONTENT_NOT_READY`) |
| | `DELETE /api/v1/admin/games/rotations/overrides/{overrideId}` | `PRODUCT_ADMIN` | Gələcək və ya aktiv override-ı ləğv edib şablona qaytarmaq (`reason` məcburidir) |
| **İqtisadiyyat & Limitlər** | `GET /api/v1/admin/games/economy?trackId={uuid}` | `CONTENT_EDITOR` | Qlobal və oyun üzrə enerji, XP, taymer, `Timer Boost`, cap və anti-cheat hədləri |
| | `PUT /api/v1/admin/games/economy/global` | `SUPER_ADMIN` | `dailyXpAttemptCap`, `dailyPracticeXpCap`, `defaultLockedVisibility`, `blitzMistakesSync` |
| | `PUT /api/v1/admin/games/economy/{gameCode}` | `SUPER_ADMIN` | `fabEnergyCost`, `fabTimeLimitSec`, `graceSec`, `levelXp`, `levelTargets`, `pathEnergyCost`, `pathTimeLimitSec`, `pathLevelXp`, `pathReplayXpCap`, `practiceSessionXp`, `minWeeklyLessons`, `lockedVisibility`, `postCapPracticeAllowed`, `xpBoostEligibleFab`, `xpBoostEligiblePath`, `timeBoostEnabled`, `timeBoostSec`, `timeBoostMaxPerUnit`, `timeBoostPriceDiamonds`, `minMsPerAction` |
| **Məzmun Bankları** | `GET /api/v1/admin/games/readiness?trackId={uuid}` | `CONTENT_EDITOR` | Oyun × fənn × mövzu üzrə `PUBLISHED` sayğacı və minimum hədd müqayisəsi (`READY \| BELOW_THRESHOLD`) |
| | `GET /api/v1/admin/games/banks/{bankType}?trackId=&subjectId=&topicId=&difficulty=&status=&subCategory=&q=&page=&size=` | `CONTENT_EDITOR` | `bankType`: `pairs \| statements \| sequences \| questions` |
| | `POST /api/v1/admin/games/banks/{bankType}` | `CONTENT_EDITOR` | Yeni element yaratmaq (defolt status: `DRAFT`) |
| | `PUT /api/v1/admin/games/banks/{bankType}/{id}` | `CONTENT_EDITOR` | Mövcud elementi redaktə etmək (`PUBLISHED` elementə redaktə edilərsə `PRODUCT_ADMIN` və ya yenidən `REVIEW` tələbi) |
| | `POST /api/v1/admin/games/banks/{bankType}/{id}/transition` | `CONTENT_EDITOR` (`DRAFT→REVIEW`), `PRODUCT_ADMIN` (`PUBLISHED\|ARCHIVED`) | Status keçidi (`{ targetStatus, reason? }`) |
| | `POST /api/v1/admin/games/banks/{bankType}/bulk-transition` | `CONTENT_EDITOR` (`DRAFT`/`REVIEW`), `PRODUCT_ADMIN` (`PUBLISHED\|ARCHIVED`) | Seçilmiş elementləri toplu təsdiqləmək / arxivləmək (`Idempotency-Key`) |
| | `DELETE /api/v1/admin/games/banks/{bankType}/{id}` | `PRODUCT_ADMIN` | Yalnız `DRAFT`/`ARCHIVED` elementlər; istifadə olunmuşlar yalnız `ARCHIVED` edilir |
| | `POST /api/v1/admin/games/banks/{bankType}/import/dry-run` | `CONTENT_EDITOR` | CSV/JSON `multipart/form-data` yoxlaması — DB-yə yazmadan xəta/dublikat önizləməsi |
| | `POST /api/v1/admin/games/banks/{bankType}/import/commit` | `CONTENT_EDITOR` | Dry-run `importJobId` ilə yalnız etibarlı sətirləri `DRAFT` kimi yazmaq (`Idempotency-Key`) |
| | `POST /api/v1/admin/games/banks/{bankType}/ai-generate-drafts` | `CONTENT_EDITOR` | Opsional AI `DRAFT` generasiyası (`subjectId`, `topicId`, `difficulty`, `count <= 20`) — **heç vaxt avtomatik `PUBLISHED` etmir** |
| | `PUT /api/v1/admin/games/banks/questions/{questionId}/eligibility` | `PRODUCT_ADMIN` | Mövcud `Question` bankında `gameEligible` və `estimatedSec` yeniləmə (`has_image = false` yoxlanır) |
| **Analitika & Anti-Cheat** | `GET /api/v1/admin/games/analytics?trackId=&from=&to=&gameCode=&placement=` | `PRODUCT_ADMIN` | Cəhd sayı, tamamlama faizi, orta vaxt, orta XP, enerji xərci, `Timer Boost` alış sayı, gündəlik cap-ə çatanlar |
| | `GET /api/v1/admin/anti-cheat/signals` *(mövcud, `api-docs.json:12244`)* | `PRODUCT_ADMIN` (oxu) / `SUPER_ADMIN` | `game_fraud_signals` (`source = GAMES` / `SPEED_ANOMALY \| DUPLICATE_BURST \| CLOCK_SKEW`) siqnallarını süzüb göstərmək |
| | `PUT /api/v1/admin/anti-cheat/signals/{signalId}` *(mövcud, `api-docs.json:2664`)* | `SUPER_ADMIN` | `SHADOW_FLAGGED` və ya `CLEARED` qərarı (`reason` məcburidir) |
| | `GET/PUT /api/v1/admin/anti-cheat/users/{userId}` *(mövcud, `api-docs.json:2581`)* | `SUPER_ADMIN` | Hesaba əl ilə shadow-flag qoymaq / götürmək |
| **Audit Jurnalı** | `GET /api/v1/admin/audit?section=GAMES&actor=&userId=&page=0&size=50` *(mövcud, `api-docs.json:12094`)* | `PRODUCT_ADMIN` | `section=GAMES` (`size <= 100`), API JSON `beforeJson`/`afterJson` diff |
| **Legacy Alias** | `GET/PUT /api/v1/admin/gamification/pair-challenge` *(deprecated, `api-docs.json:2196`)* | `SUPER_ADMIN` | Köhnə UI/skriptlər üçün `PAIR_MATCH` (`LEADERBOARD_FAB`) üzərinə proxy; cavabda `Deprecation: true` header |

### 3.4. Əsas JSON Sorğu/Cavab Nümunələri

#### A) `PUT /api/v1/admin/games/catalog/PAIR_MATCH` (`PRODUCT_ADMIN`)
```json
{
  "trackId": "00000000-0000-4000-8000-000000000001",
  "trackCode": "track_mag",
  "enabled": true,
  "placements": ["LEADERBOARD_FAB", "PATH_SIDE_NODE", "PRACTICE_HUB"],
  "entranceAnimationEnabled": true,
  "minAppVersion": "0.7.0",
  "rolloutPct": 100,
  "reason": "İnformatika və Xarici dil üzrə 20+ cüt təsdiqləndi"
}
```
> *Qeyd:* `trackId` həmişə **UUID**-dir (və ya `X-Track-Id` header-indən götürülür); nümunədəki `trackCode: "track_mag"` yalnız oxunaqlı mock/seed aliasıdır.
- **Validasiya:** `enabled = true` olduqda backend `PUBLISHED` sayı `< 20` olarsa `409 CONTENT_NOT_READY` (`details: { required: 20, current: 14 }`) qaytarır.

#### B) `PUT /api/v1/admin/games/rotations/template` (`PRODUCT_ADMIN`)
```json
{
  "trackId": "00000000-0000-4000-8000-000000000001",
  "placement": "LEADERBOARD_FAB",
  "timezone": "Asia/Baku",
  "slots": [
    { "startDow": 1, "endDow": 2, "startTime": "00:00:00", "endTime": "23:59:59", "gameCode": "BLITZ" },
    { "startDow": 3, "endDow": 4, "startTime": "00:00:00", "endTime": "23:59:59", "gameCode": "TRUE_FALSE" },
    { "startDow": 5, "endDow": 7, "startTime": "00:00:00", "endTime": "23:59:59", "gameCode": "PAIR_MATCH" }
  ],
  "reason": "Defolt həftəlik rotasiya şablonu"
}
```

#### C) `PUT /api/v1/admin/games/economy/PAIR_MATCH` (`SUPER_ADMIN`)
```json
{
  "trackId": "00000000-0000-4000-8000-000000000001",
  "fabEnergyCost": 10,
  "fabTimeLimitSec": 105,
  "graceSec": 3,
  "levelXp": [15, 20, 25, 30, 35, 40, 45, 50, 60],
  "levelTargets": [15, 20, 25, 30, 35, 40, 48, 56, 65],
  "xpBoostEligibleFab": true,
  "postCapPracticeAllowed": true,
  "timeBoostEnabled": true,
  "timeBoostSec": 30,
  "timeBoostMaxPerUnit": 1,
  "timeBoostPriceDiamonds": 10,
  "minMsPerAction": 250,
  "reason": "1080 XP balanssızlığı 320 XP-yə endirildi"
}
```
- **Cavab (`200 OK`):** yenilənmiş konfiq + `"maxXpPerRun": 320`, `"effectiveFrom": "NEW_ATTEMPTS"`.

#### D) `POST /api/v1/admin/games/banks/pairs/import/dry-run` (`CONTENT_EDITOR`)
```json
{
  "importJobId": "imp-01j9f2",
  "bankType": "pairs",
  "totalRows": 40,
  "validRows": 37,
  "errorRows": 3,
  "duplicateRows": 2,
  "errors": [
    { "row": 12, "field": "leftText", "code": "MAX_LENGTH_EXCEEDED", "message": "Maksimum 48 simvol" },
    { "row": 27, "field": "topicId", "code": "UNKNOWN_TOPIC", "message": "Mövzu tapılmadı" }
  ],
  "preview": [
    {
      "row": 1,
      "subjectId": "sub_inf",
      "topicId": "topic_num_sys",
      "leftType": "TEXT",
      "leftText": "1010 (ikilik)",
      "rightType": "TEXT",
      "rightText": "10 (onluq)",
      "difficulty": "EASY",
      "status": "DRAFT"
    }
  ]
}
```

#### E) `POST /api/v1/admin/games/banks/pairs/{id}/transition`
```json
{
  "targetStatus": "PUBLISHED",
  "reason": "Redaktor yoxlamasından keçdi"
}
```

---

## 4. Admin Panel (Frontend UI) — 6 Tab Struktur

Sol menyuda **`Oyunlaşdırma → Mini-oyunlar`** səhifəsi açılır. Yuxarıda ortaq başlıq zolağında:
- **`İstiqamət` seçicisi** (default `Magistratura` / `track_mag`; `track_dq`, `track_abit`, `track_miq` admin toggle + `"Hazır deyil"` nişanı ilə).
- **Qlobal Kill-Switch** (yalnız `SUPER_ADMIN` üçün görünür; təsdiq modalı + məcburi `Səbəb`).
- **6 Tab:** `Kataloq & Qaydalar` · `Rotasiya Təqvimi` · `İqtisadiyyat & Limitlər` · `Məzmun Bankları` · `Analitika & Anti-Cheat` · `Audit Jurnalı`.

### Tab 1: `Kataloq & Qaydalar`
- **Üst xəbərdarlıq (info banner):** *"Aktivləşdirmə yalnız minimum `PUBLISHED` məzmun həddi keçildikdə mümkündür. Dəyişikliklər artıq başlamış cəhdlərə təsir etmir."*
- **Cədvəl sütunları:** `Oyun` (ikon + AZ adı + `gameCode`), `Mərhələ` (`Phase 1` / `Phase 2`), `Yerləşmələr` (`FAB`, `Yol`, `Məşq`, `Gündəlik plan`), `Məzmun hazırlığı` (proqres bar, məs. **`24 / 20 · Hazır`** yaşıl və ya **`14 / 20 · Çatmır`** narıncı), `Rollout %`, `Min versiya`, `Status` (toggle), `Redaktə et`.
- **Redaktə Drawer-i (`PRODUCT_ADMIN`+):**
  - `Aktivdir` toggle (`below threshold` olanda `disabled` + tooltip: *"Ən azı N `PUBLISHED` element lazımdır"*).
  - `Yerləşmələr` checkbox qrupu (`LEADERBOARD_FAB`, `PATH_SIDE_NODE`, `PRACTICE_HUB`, `REWARDS_QUEST`).
  - `Giriş animasiyası` toggle, `Rollout faizi` (`0–100` slider), `Min tətbiq versiyası` (məs. `0.7.0`).
  - **İstiqamət üzrə aktivlik:** `track_mag` (aktiv), `track_dq` / `track_abit` / `track_miq` (yalnız məzmun hazırdırsa açılır).
  - Məcburi `Səbəb` sahəsi + `Yadda saxla`.
- **Defolt `PAIR_MATCH` nişanı:** İlkin açılışda `Deaktiv · Hazırlıq gözlənilir` (təsadüfi boş oyun açılmasının qarşısını alır).

### Tab 2: `Rotasiya Təqvimi` (`Asia/Baku`, `UTC+4`)
- **Üst info banner:** *"Bütün saatlar Bakı vaxtı (`UTC+4`) ilə göstərilir. `LEADERBOARD_FAB`-da eyni anda yalnız 1 oyun aktiv ola bilər."*
- **Bölmə A — Həftəlik Defolt Şablon (7 gün gridi):**
  - Vizual zolaq: `B.e.–Ç.a.` **`BLITZ`** · `Ç.–C.a.` **`TRUE_FALSE`** · `Cümə–Bazar` **`PAIR_MATCH`**.
  - `Şablonu redaktə et` düyməsi (`PRODUCT_ADMIN`+) → modal (günlər, başlama/bitmə saatı, oyun seçimi, real-time üst-üstə düşmə və `readiness` validasiyası).
- **Bölmə B — Xüsusi `Override` Təqvimi (2–4 həftəlik görünüş):**
  - Mövcud override-lar şablon üzərində fərqli aksent rənglə və `"Override"` nişanı ilə görünür.
  - **`+ Override əlavə et`** modalı: `Oyun`, `Başlama (Asia/Baku)`, `Bitmə (Asia/Baku)`, məcburi `Səbəb`. Üst-üstə düşən pəncərə varsa `409 ROTATION_OVERLAP` xəbərdarlığı çıxır.
  - `Ləğv et` düyməsi → təsdiq modalı + məcburi `Səbəb`.
- **Alt kart — `PATH_SIDE_NODE` və `PRACTICE_HUB` qeydi:** Hər iki yerləşmənin rotasiyasız işlədiyini aydın göstərir; `REWARDS_QUEST` `GET /api/v1/progress/daily-plan` `MINI_GAME` kartını idarə edir.

### Tab 3: `İqtisadiyyat & Limitlər` *(Redaktə yalnız `SUPER_ADMIN`)*
- `CONTENT_EDITOR` və `PRODUCT_ADMIN` üçün bu tab **yalnız oxuma (`Read-only`)** rejimində açılır; yuxarıda kilid nişanı görünür: *"Dəyişiklik yalnız `SUPER_ADMIN` səlahiyyəti ilə mümkündür."*
- **Kart 1 — Qlobal Limitlər & Uyğunluq:**
  - `Gündəlik XP-li cəhd limiti (LEADERBOARD_FAB)`: **`5`** cəhd/gün (`dailyXpAttemptCap`).
  - `Limitdən sonra məşq rejimi (0 XP)`: toggle (`postCapPracticeAllowed`, oyun-səviyyəli `game_configs`).
  - `Məşq mərkəzi gündəlik XP limiti (PRACTICE_HUB)`: **`3`** sessiya × `10 XP` = **`30 XP`/gün** (`dailyPracticeXpCap`).
  - `Timer Boost (+30 san)`: qiymət **`10 almaz`** (`timeBoostPriceDiamonds`), müddət `30 san` (`timeBoostSec`), səviyyə/run başına maks **`1`** dəfə (`timeBoostMaxPerUnit`, `diamond_transactions.reason = 'GAME_TIME_BOOST'`).
  - `Liderlər FAB açılma şərti`: `minWeeklyLessons = 1`, `Bağlı istifadəçiyə görünüş` (`lockedVisibility` / qlobal `defaultLockedVisibility`: `LOCKED_PREVIEW` default / `HIDDEN`).
- **Kart 2 — Oyun & Yerləşmə Qiymət Cədvəli (real-time cəmi hesablama ilə):**
  - `PAIR_MATCH` (`LEADERBOARD_FAB`): enerji `10`, taymer `105 san` (`+3 san` grace), 9 səviyyə `levelTargets` `[15, 20, 25, 30, 35, 40, 48, 56, 65]`, `levelXp` `[15, 20, 25, 30, 35, 40, 45, 50, 60]` (**Maks `320 XP`**), `xpBoostEligibleFab = true`, `minMsPerAction = 250 ms/pair`.
  - `BLITZ` (`LEADERBOARD_FAB`): enerji `10`, taymer `105 san` (`+3 san`), 3 checkpoint `levelXp` `[10, 20, 40]` (**Maks `70 XP`**), `xpBoostEligibleFab = true`, `minMsPerAction = 800 ms/q`.
  - `TRUE_FALSE` (`LEADERBOARD_FAB`): enerji `8`, taymer `90 san` (`+3 san`), 3 checkpoint `levelXp` `[10, 15, 30]` (**Maks `55 XP`**), `xpBoostEligibleFab = true`, `minMsPerAction = 400 ms/stmt`.
  - `PATH_SIDE_NODE` (hamısı): enerji `5`, taymer `90 san`, 3 ulduz `pathLevelXp` `[15, 20, 30]` (ilk tamamlanma **`65 XP`**, təkrar anti-farm cap **`10 XP`**), `xpBoostEligiblePath = true`.
  - `PRACTICE_HUB` (hamısı): enerji **`0`**, taymer yoxdur, `10 XP`/sessiya, `xpBoostEligiblePractice = false`.
- Hər redaktə yadda saxlanarkən **`Səbəb` məcburidir**, əvvəlki/yeni dəyərlərin qısa müqayisəsi təsdiq modalında göstərilir.

### Tab 4: `Məzmun Bankları`
- **Yuxarı Hazırlıq Paneli (Readiness Matrix):**
  - İlk fənn sırası üzrə rəngli xülasə kartları (`track_mag`): **1) `İnformatika` (`sub_inf`) → 2) `Xarici dil` (`sub_eng`) → 3) `Məntiq` (`sub_log` + `MATH_FAST`) → 4) `Azərbaycan dili` (`sub_az`)**.
  - **İki səviyyəli readiness qaydası:**
    - **Track-səviyyəli (`LEADERBOARD_FAB` / `PRACTICE_HUB`) hədd:** `PAIR_MATCH ≥ 20`, `TRUE_FALSE ≥ 15`, `BLITZ ≥ 15`, `SEQUENCE ≥ 10`, `FLASHCARDS ≥ 10` (`PUBLISHED` element sayı). Həddən aşağıdırsa oyun avtomatik gizlədilir (`CONTENT_NOT_READY`).
    - **Mövzu-səviyyəli (`PATH_SIDE_NODE`) hədd:** konkret mövzu üçün həmin oyunun `PUBLISHED` elementləri minimum həddi ödəməlidir (əks halda yalnız həmin mövzunun yan qovşağı gizlədilir).
- **Alt-tablar (bank seçimi):**
  1. **`Cütlər (PAIR_MATCH & FLASHCARDS)`** — ortaq bank xəbərdarlığı: *"Bu bank hər iki oyun tərəfindən 100% paylaşılır."* Sahələr: `leftType`/`rightType` (`TEXT|FORMULA|IMAGE`), `leftText` (sayğac `0/48`), `rightText` (`0/48`), `subCategory` (`MATH_FAST` və s.), `exampleNote`, `explanation`.
  2. **`İfadələr (TRUE_FALSE)`** — `statementText` (`0/140`), `isTrue` (`Doğru` / `Yanlış`), `shortNote` (`0/180`).
  3. **`Ardıcıllıq (SEQUENCE · Phase 2)`** — `prompt`, `orderedSteps` (drag-and-drop ilə `3–6` addım), `explanation`.
  4. **`Sual Bankı Uyğunluğu (BLITZ & RAPID_REVIEW)`** — mövcud `Question` bankının filtirli görünüşü: `estimatedSec <= 15`, `hasImage = false`, `gameEligible` toggle-ı. *(Qeyd: mövcud `Question.difficulty = 'HARD'` dəyəri backend adapteri vasitəsilə `HIGH` kimi göstərilir — vahid `EASY | MEDIUM | HIGH`.)*
- **Ortaq filtrlər:** `Fənn`, `Mövzu`, `Çətinlik` (`EASY | MEDIUM | HIGH`), `Status` (`DRAFT | REVIEW | PUBLISHED | ARCHIVED`), `Alt-kateqoriya`, mətn axtarışı.
- **Status iş axını (düymələr RBAC-a görə):**
  - `DRAFT` → **`Yoxlamaya göndər`** (`REVIEW`, `CONTENT_EDITOR`+)
  - `REVIEW` → **`Dərc et`** (`PUBLISHED`, `PRODUCT_ADMIN`+) və ya **`Qaralamaya qaytar`** (`DRAFT`)
  - `PUBLISHED` → **`Arxivlə`** (`ARCHIVED`, `PRODUCT_ADMIN`+) — arxivləmə zamanı readiness həddin altına düşürsə canlı xəbərdarlıq modalı göstərilir!
  - Toplu seçim paneli (`PRODUCT_ADMIN`+): `Seçilmişləri dərc et` / `Seçilmişləri arxivlə`.
- **CSV / JSON Toplu Import modalı (`CONTENT_EDITOR`+):**
  1. Fayl seçimi + şablon yüklə (`sample_pairs.csv`, `sample_statements.json` və s.).
  2. **`Yoxla (Dry-run)`** → `POST .../import/dry-run`: cədvəldə `Etibarlı`, `Xətalı`, `Dublikat` sayı və sətir-sətir xəta siyahısı görünür (DB-yə heç nə yazılmır).
  3. **`Etibarlı sətirləri DRAFT kimi yüklə`** → `POST .../import/commit` (`Idempotency-Key`).
- **AI Qaralama Generasiyası modalı (opsional, `CONTENT_EDITOR`+):**
  - `Fənn`, `Mövzu`, `Çətinlik`, `Say (1–20)`.
  - Məcburi xəbərdarlıq banneri: *"AI tərəfindən yaradılan bütün elementlər `DRAFT` statusunda düşür və insan redaktor + `PRODUCT_ADMIN` təsdiqi olmadan dərc edilmir."*

### Tab 5: `Analitika & Anti-Cheat`
- **Filtrlər:** `Tarix aralığı` (`7g / 14g / 30g / xüsusi`), `Oyun`, `Yerləşmə`, `Fənn`.
- **KPI kartları (`PRODUCT_ADMIN`+):** `Başladılan cəhdlər`, `Tamamlama %`, `Orta vaxt (san)`, `Verilən XP`, `Xərclənən enerji`, `Timer Boost (+30s) satış sayı & almaz`, `Günlük 5-cəhd limitinə çatanlar`, `Mövzu / oyun üzrə ən çox səhv edilən elementlər`.
- **Anti-Cheat (`game_fraud_signals`) cədvəli (`SUPER_ADMIN` tam, `PRODUCT_ADMIN` oxu):**
  - Sütunlar: `İstifadəçi`, `Oyun`, `Səbəb` (`SPEED_ANOMALY`, `DUPLICATE_BURST`, `CLOCK_SKEW` — məs. `140ms < 250ms`), `Cəhd ID`, `Tarix`, `Status` (`OPEN | SHADOW_FLAGGED | CLEARED`), `Əməliyyat`.
  - **`Shadow-flag qoy`** / **`Təmizlə`** düymələri mövcud `PUT /api/v1/admin/anti-cheat/signals/{signalId}` endpoint-ini çağırır (təsdiq modalı + məcburi `Səbəb`).
  - İstifadəçinin profilinə kliklədikdə `GET /api/v1/admin/anti-cheat/users/{userId}` drawer-i açılır.

### Tab 6: `Audit Jurnalı`
- Mövcud `GET /api/v1/admin/audit?section=GAMES` endpoint-i ilə işləyir (`size <= 100`).
- **Filtrlər:** `Admin` (`GET /api/v1/admin/audit/actors`), `Əməliyyat` (`UPDATE_CATALOG`, `GLOBAL_KILL_SWITCH`, `TOGGLE_GAME_KILL_SWITCH`, `UPDATE_ROTATION_TEMPLATE`, `CREATE_OVERRIDE`, `DELETE_OVERRIDE`, `UPDATE_ECONOMY`, `TRANSITION_ITEM`, `BULK_TRANSITION`, `IMPORT_COMMIT`, `AI_GENERATE_DRAFTS`, `REVIEW_FRAUD_SIGNAL`), `Hədəf istiqamət / obyekt`, `Tarix aralığı`.
- **Cədvəl:** `Tarix (Asia/Baku)`, `Admin`, `Əməliyyat`, `Hədəf`, `Səbəb`, `Fərqə bax`.
- **Diff Drawer:** yan-yana `beforeJson` vs `afterJson` (DB sütunları: `before_json`, `after_json`; rəngli əlavə/silinmə fərqləri, read-only).

---

## 5. Qəbul Meyarları (Acceptance Criteria)

### Backend
1. `CONTENT_EDITOR` `/catalog/{gameCode}` və ya `/economy/*` endpoint-lərini çağırdıqda, yaxud elementi `PUBLISHED` etməyə çalışdıqda `403 INSUFFICIENT_ROLE` qayıdır.
2. `PRODUCT_ADMIN` `/economy/*`, `/global-kill-switch`, `/catalog/{gameCode}/kill-switch` və ya `/anti-cheat/signals/{id}` yazma sorğusu göndərdikdə `403 INSUFFICIENT_ROLE` qayıdır.
3. `PUBLISHED` element sayı minimum həddən (`PAIR_MATCH < 20`, `TRUE_FALSE < 15`, `BLITZ < 15`, `SEQUENCE < 10`, `FLASHCARDS < 10`) aşağı olduqda oyunu aktivləşdirmə cəhdi `409 CONTENT_NOT_READY` qaytarır; sonradan arxivləmə nəticəsində say düşərsə oyun mobil cavabdan avtomatik gizlədilir.
4. `LEADERBOARD_FAB` rotasiyasında üst-üstə düşən `override` yaradıldıqda `409 ROTATION_OVERLAP` qayıdır; defolt şablon Bakı vaxtı (`UTC+4`) üzrə B.e.–Ç.a. `BLITZ`, Ç.–C.a. `TRUE_FALSE`, Cümə–Bazar `PAIR_MATCH` olaraq həll edilir.
5. `PAIR_MATCH` `energyCost = 10` və `levelXp = [15,20,25,30,35,40,45,50,60]` (cəmi `320 XP`), `BLITZ` `10` enerji / `70 XP`, `TRUE_FALSE` `8` enerji / `55 XP`, `PATH_SIDE_NODE` `5` enerji / `65 XP` (təkrar cap `10 XP`), `PRACTICE_HUB` `0` enerji / `10 XP` (cap `30 XP/gün`), `Timer Boost` `10` almaz limitləri validasiya olunur və mənfi/aralıqdan kənar dəyər `400 VALIDATION_ERROR` qaytarır.
6. Admin iqtisadiyyat və ya katalog dəyişikliyi etdikdə artıq başlamış cəhdlərin `config_snapshot_json`-u dəyişmir; köhnə qiymətlə yeni cəhd açan klient `409 PRICE_CHANGED` alır; Redis keşi `<= 30 san` içində yenilənir.
7. `POST .../import/dry-run` DB-yə heç bir sətir yazmır; `import/commit` və `ai-generate-drafts` yalnız `DRAFT` statuslu elementlər yaradır (`PUBLISHED` heç vaxt avtomatik yaranmır).
8. `PUT /api/v1/admin/games/*` və `POST` mutasiyalarının hamısı `reason` boş olduqda `400` qaytarır və uğurlu olduqda `GET /api/v1/admin/audit?section=GAMES` siyahısında `beforeJson` / `afterJson` (DB `before_json` / `after_json`) ilə görünür.
9. Köhnə `GET/PUT /api/v1/admin/gamification/pair-challenge` endpoint-i `Deprecation: true` header ilə `PAIR_MATCH` (`LEADERBOARD_FAB`) üzərinə işləməyə davam edir.

### Admin Panel (Frontend)
10. `Oyunlaşdırma → Mini-oyunlar` altında 6 tabın hamısı (`Kataloq & Qaydalar`, `Rotasiya Təqvimi`, `İqtisadiyyat & Limitlər`, `Məzmun Bankları`, `Analitika & Anti-Cheat`, `Audit Jurnalı`) boş/yüklənmə/xəta halları ilə işləyir.
11. RBAC UI-də tətbiq olunur: `CONTENT_EDITOR` `Dərc et` / `Arxivlə` / `İqtisadiyyat` redaktəsini, `PRODUCT_ADMIN` isə `İqtisadiyyat` / `Global kill-switch` / `Anti-cheat` əməliyyatlarını icra edə bilmir.
12. `Məzmun Bankları` tabında sahə uzunluq sayğacları (`leftText/rightText ≤ 48`, `statementText ≤ 140`, `shortNote ≤ 180`, `orderedSteps 3–6`), readiness indikatorları və CSV/JSON dry-run önizləməsi işləyir; `AI DRAFT` xəbərdarlığı aydın görünür.
13. `İqtisadiyyat & Limitlər` tabında `levelXp` / `pathLevelXp` redaktə edildikdə maksimum XP avtomatik hesablanır (`320`, `70`, `55`, `65`).
14. `Rotasiya Təqvimi` saatları açıq şəkildə `Asia/Baku (UTC+4)` etiketi ilə göstərir və üst-üstə düşən pəncərələrdə yadda saxlamağa icazə vermir.
15. `Audit Jurnalı` tabında `beforeJson` vs `afterJson` diff drawer-i açılır və `Köhnə Liqalar → Cütünü tap` kartı bu səhifəyə yönləndirmə göstərir.
