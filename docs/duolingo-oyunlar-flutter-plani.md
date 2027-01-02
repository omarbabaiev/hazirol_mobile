# HazırOl · Duolingo Tipli Mini-Oyunlar Sistemi (Flutter Memarlıq və İcra Planı)

**Tarix:** 2 yanvar 2027  
**Status:** İcraya hazır texniki plan (kod dəyişikliyi hələ tətbiq edilməyib)  
**Əlaqəli sənədlər:** `docs/duolingo-oyunlar-backend-spec.md`, `docs/duolingo-oyunlar-admin-panel-spec.md`, `docs/duolingo-liderler-backend-spec.md`, `docs/duolingo-liderler-admin-panel-spec.md`  
**Əhatə dairəsi:** `hazirol_mobile` (Flutter mobil tətbiqi — `PAIR_MATCH`, `BLITZ`, `TRUE_FALSE` MVP; `SEQUENCE`, `FLASHCARDS`, `RAPID_REVIEW` Phase 2)  
**API Prefiksi:** `/api/v1`  
**Vaxt qurşağı:** Bakı vaxtı (`Asia/Baku`, `UTC+4`)

> [!NOTE]
> Status işarələri: `✅ MÖVCUD` (repoda var), `🔧 GENİŞLƏNDİR` (mövcud fayl/servis refaktor olunur), `🆕 YENİ` (yeni modul/ekran/model yaradılır). Bu sənəddəki bütün rəqəmlər, enum-lar, XP cədvəlləri, enerji/almaz qiymətləri, taymerlər və minimum kontent hədləri kanonik qərarlarla 100% eynidir.

---

## 1. Məqsəd və Mövcud `pair_challenge.dart` Auditi

Hazırda mobil tətbiqdə yalnız tək mini-oyun (`PairChallengeButton` — “Cütünü tap”, `lib/features/leaderboard/pair_challenge.dart`) mövcuddur və o, `Liderlər` tabına sərt bağlanmış vurma cədvəli prototipidir. Məqsəd onu server-idarəolunan, multi-oyunlu, yüksək responsiv və Duolingo səviyyəsində audio/haptik/motion təcrübəli vahid **`lib/features/games/`** arxitekturasına çevirməkdir.

### 1.1. Mövcud `pair_challenge.dart` və bağlı fayllarda tapılan konkret problemlər / bug-lar

| # | Fayl və sətir | Mövcud davranış / Bug | Təsir | Planlaşdırılan düzəliş |
|---|---|---|---|---|
| 1 | `lib/features/leaderboard/pair_challenge.dart:19-20,37` | `_red = Color(0xFFFF4545)`, inline qırmızı/sarı rənglər, `_practiceRewards = [60..180]` (cəmi `1080 XP`), lokal `cost = 15` sərt yazılıb. | Dizayn sistemi və balans pozulur; `1080 XP` həftəlik liqanı şişirdir. | Rəngləri `AppColors` / `AppPalette` tokenlərindən və per-game mövzu palitrasından al; XP və qiyməti server `GameConfig`-dən oxu (`PAIR_MATCH` max `320 XP`, `energyCost = 10`). |
| 2 | `lib/features/leaderboard/pair_challenge.dart:424-472` | 5 cütlük vurma cədvəli (`problems = 2..6`, `factor = level + 1`, `'$factor × $n'` / `'${factor * n}'`) sərt kodlanıb. | Server `round.cards` içindəki real `face` məzmunu ignorlanır (`:430-436`, `faces![n - 2]`). | Vurma cədvəlini əsas rejimdən çıxar (yalnız Məntiq üçün `game_pair_items.subCategory = 'MATH_FAST'` optional). UI birbaşa `PairCardItem` (`type: TEXT|FORMULA|IMAGE`, `text`, `imageUrl`) göstərir (`pairId` klientə sızmır). |
| 3 | `lib/features/leaderboard/pair_challenge.dart:480-496` | **Yalnız sol-birinci seçim:** istifadəçi əvvəl sağ düyməyə toxunsa, `selected == null` olduğu üçün dərhal `wrong = n` (“Bir də yoxla”) verir. | Mobil oyunçularda tez-tez saxta səhv yaradır. | **2-tərəfli seçim** (`selectedLeftId` + `selectedRightId`): istifadəçi istər soldan, istər sağdan başlaya bilər. |
| 4 | `lib/features/leaderboard/pair_challenge.dart:51` | `if (tab != null && tab != 2) return const SizedBox.shrink();` — düymə yalnız `Liderlər` tabına (indeks `2`) bağlanıb. | `Fənlər`, `Tapşırıqlar` və `Daha çox → Məşq` ekranlarında təkrar istifadə edilə bilmir. | `FeaturedGameFab` vidcetini tab-indeksindən ayır; `placement` parametri və `AppShellScope` görünürlük parametri (`visible`) ilə idarə et. |
| 5 | `lib/features/leaderboard/pair_challenge.dart:354` | `trailing: level == 1 && localId == null && !blocked` — canlı (API) rejimdə `localId` həmişə `null` olduğu üçün artıq enerji çıxılmış server `round`-unu davam etdirərkən `10` / `15` enerji çipini **yenidən** göstərir. | İstifadəçi enerjinin ikinci dəfə çıxılacağını zənn edir. | Şərti `level == 1 && activeAttempt == null && !blocked` et; davam edən cəhddə enerji çipi gizlədilsin. |
| 6 | `lib/features/leaderboard/pair_challenge.dart:367` | Əsas `TactileButton` `busy == true` olanda disable olmur və yüklənmə indikatoru göstərmir (yalnız `_play` daxilində guard var). | Şəbəkə gecikməsində “donmuş düymə” hissi yaradır. | `onPressed: busy ? null : ...` + loading spinner / progress state əlavə et. |
| 7 | `lib/data/api/api_pair_challenge.dart:17-34,82-103` | `PairRound._cards` yalnız 10 kart / 5 cüt qəbul edir; `complete` sorğusunda `Idempotency-Key` göndərilmir. | Dinamik 5-sətir refill, 15–65 cütlük səviyyələr və retry təhlükəsizliyi dəstəklənmir. | `start`, `batch`, `steps/{stepNo}/complete`, `time-boost`, `finish` və `abandon` sorğularının **hamısında** persisted `Idempotency-Key` + (`start`/`time-boost`-da `expectedEnergyCost` / `expectedPriceDiamonds`) göndər. |
| 8 | `lib/data/api/api_leaderboard_repository.dart:114` vs `lib/features/leaderboard/pair_challenge.dart:44` | Repozitoriya `maxXp > 0` tələb edir, UI isə `maximum >= 0` qəbul edir. | `0 XP` məşq / limitdən sonrakı rejim konfiqi səhvən gizlənə bilər. | `GameConfig` validasiyasında `maxXp >= 0` qəbul et; `dailyXpAttemptCap` bitəndə “`0 XP` məşq” nişanı göstər. |
| 9 | `lib/data/mock/local_progress_repository.dart:388-401` | `awardPairLevel` yalnız tək `(pairAttempt, pairLevel)` saxlayır və `_multiplier` (`XP_BOOST`) tətbiq etmir (`claimFeedXp` `:403-416`-dan fərqli). | Multi-oyun lokal tarixçəsi və `2×` XP boost simulyasiyası işləmir. | `LocalProgressRepository`-yə ümumi `recordGameStep(...)` (per-game key, idempotency set, `xpBoostEligible` bayrağı) əlavə et. |
| 10 | `lib/features/leaderboard/pair_challenge.dart` (bütün fayl) | `Sfx`, `AppHaptics`, `RewardMotion`, `confetti` ümumiyyətlə istifadə olunmur; səhv/düzgün animasiya, taymer və shake yoxdur. | Oyun “ölü” və Duolingo standartından uzaq görünür. | §5-dəki tam FX xəritəsini, shake + 300 ms cooldown-u və server `expiresAt` taymerini inteqrasiya et. |

---

## 2. Kanonik Qərarlar Matrisi (Mobil Tətbiq Görünüşü)

### 2.1. Oyun Kataloqu (`gameCode`) və Mərhələlər

| `gameCode` | Azərbaycan adı | Mərhələ | Məzmun bankı | `LEADERBOARD_FAB` | `PATH_SIDE_NODE` | `PRACTICE_HUB` | `REWARDS_QUEST` (`MINI_GAME`) |
|---|---|---|---|---|---|---|---|
| `PAIR_MATCH` | Cütünü tap | **Phase 1 (MVP)** | `game_pair_items` (+ optional `MATH_FAST`) | ✅ 9 səviyyə, `105 san`, max `320 XP` | ✅ 3 ulduz, `90 san`, `65 XP` (təkrar `10 XP`) | ✅ Taymersiz sərbəst cütlər | ✅ |
| `BLITZ` | Sürətli Blitz | **Phase 1 (MVP)** | Mövcud `Question` (`estimatedSec <= 15`, şəkilsiz, `gameEligible = true`) | ✅ 3 checkpoint, `105 san`, max `70 XP` | ✅ 3 ulduz, `90 san`, `65 XP` (təkrar `10 XP`) | — (`RAPID_REVIEW` Phase 2) | ✅ |
| `TRUE_FALSE` | Doğru / Yanlış Sprint | **Phase 1 (MVP)** | `game_statement_items` | ✅ 3 checkpoint, `90 san`, max `55 XP` | ✅ 3 ulduz, `90 san`, `65 XP` (təkrar `10 XP`) | — | ✅ |
| `SEQUENCE` | Ardıcıllıq / Sıralama | Phase 2 | `game_sequence_items` (3–6 addım) | Opsional rotasiya | Opsional | Opsional | Opsional |
| `FLASHCARDS` | Kartlar | Phase 2 | `game_pair_items` (100% paylaşır) | — (taymersiz) | — | ✅ Sakit təkrar (`10 XP`/sessiya) | Opsional |
| `RAPID_REVIEW` | Mövzu Təkrarı | Phase 2 | Mövcud `Question` | — | Opsional | ✅ Mövzu/səhv təkrarı | Opsional |

> **Vurma cədvəli (`2×2..10×6`):** Əsas rejimdən tam çıxarılır. Yalnız `sub_log` (Məntiq) daxilində `game_pair_items.subCategory = 'MATH_FAST'` kimi opsional məzmun ola bilər.

### 2.2. İqtisadiyyat, Taymer, XP və Limitlər (Server-hesablanan)

Bütün mini-oyunlar **enerji** ilə qiymətlənir (`PRO` limitsiz enerji = `0` enerji). Almazla satılan sınaqlardan fərqli olaraq, enerji ilə girilən `LEADERBOARD_FAB` və `PATH_SIDE_NODE` XP-si `league_cohort_members.weekly_xp`-ə yazılır (join-on-first-XP işləyir). **1 dəfəlik atomik giriş çıxılması tətbiq edilir; oyun daxilində sual-başı `-1` enerji YOXDUR.**

| Yerləşmə (`placement`) | Oyun | Giriş enerjisi | Taymer (`grace`) | Struktur / Hədəf | XP Cədvəli (`levelXp` / `checkpointXp`) | Max XP | `XP_BOOST` (`2×`) |
|---|---|---|---|---|---|---|---|
| `LEADERBOARD_FAB` | `PAIR_MATCH` | `10` (`0..25`) | `105 san` (`+3 san`) | 9 səviyyə; hədəf cüt: `[15, 20, 25, 30, 35, 40, 48, 56, 65]` | `[15, 20, 25, 30, 35, 40, 45, 50, 60]` | **`320 XP`** | ✅ (`xpBoostEligible = true`) |
| `LEADERBOARD_FAB` | `BLITZ` | `10` (`0..25`) | `105 san` (`+3 san`) | 3 checkpoint (qısa suallar `estimatedSec <= 15`, şəkilsiz) | `[10, 20, 40]` (vaxt bitsə də keçilən checkpoint qorunur) | **`70 XP`/run** | ✅ |
| `LEADERBOARD_FAB` | `TRUE_FALSE` | `8` (`0..25`) | `90 san` (`+3 san`) | 3 checkpoint | `[10, 15, 30]` | **`55 XP`/run** | ✅ |
| `PATH_SIDE_NODE` | MVP oyunları | `5` | `90 san` (`+3 san`) | 3 ulduz (mövzu-scoped) | `[15, 20, 30]` | **`65 XP`** ilk / **`10 XP`** təkrar | ✅ |
| `PRACTICE_HUB` | `Səhvlərimi təmizlə`, `FLASHCARDS`, sərbəst `PAIR_MATCH` | `0` (pulsuz) | Taymersiz | Sakit təkrar sessiyası | `10 XP`/sessiya | **`30 XP/gün`** (`dailyPracticeXpCap = 3`) | ❌ (`false`) |

Əlavə qaydalar:
- **`Timer Boost` (`+30 san`):** Yalnız vaxtlı rejimlərdə (`LEADERBOARD_FAB`, `PATH_SIDE_NODE`), səviyyə/run başına **maksimum 1 dəfə**, default **`10 almaz`**. `expectedPriceDiamonds` + `Idempotency-Key` göndərilir; qiymət dəyişibsə `409 PRICE_CHANGED` alınır və qiymət yenilənir (`diamond_transactions.reason = 'GAME_TIME_BOOST'`).
- **Gündəlik limit:** `dailyXpAttemptCap = 5` (bütün `LEADERBOARD_FAB` XP-li cəhdləri cəmi / gün). Limitdən sonra admin toggle aktivdirsə `0 XP` məşq rejimi açılır; söndürülübsə cəhd bloklanır.
- **Anti-cheat (`minMsPerAction`):** `PAIR_MATCH = 250 ms/pair`, `TRUE_FALSE = 400 ms/stmt`, `BLITZ = 800 ms/q`. Bu limit pozulsa server `fraud_signals` shadow-flag yazır — Flutter UI ədalətli oyunçu üçün heç vaxt saxta xəta göstərmir, server cavabını normal emal edir.
- **`XpReason`:** `GAME_COMPLETED` (köhnə `PAIR_CHALLENGE` geriyə uyğun saxlanılır).
- **Default bayraq:** `PAIR_MATCH.enabled = false` (content readiness `>= 20` `PUBLISHED` və aktiv rotasiya olduqda admin açır).
- **İstiqamət & fənn sırası (`track_mag` MVP):** 1) `sub_inf` (İnformatika), 2) `sub_eng` (Xarici dil / İngilis dili), 3) `sub_log` (Məntiq + `MATH_FAST`), 4) `sub_az` (Azərbaycan dili). Sxem multi-track hazırdır (`track_dq`, `track_abit`, `track_miq` — `lib/data/mock/mock_seed_data.dart:59-99`).
- **Minimum `PUBLISHED` həddi (aşağıdırsa server oyunu/mövzunu gizlədir):** `PAIR_MATCH >= 20`, `TRUE_FALSE >= 15`, `BLITZ >= 15`, `SEQUENCE >= 10`, `FLASHCARDS >= 10`.
- **Səhv təkrarı bağlantısı:** Səhv edilən `BLITZ` / `RAPID_REVIEW` sualları backend siyasətinə görə opsional `exam_mistakes`-ə düşür və `PRACTICE_HUB`-da `Səhvlərimi təmizlə` axınında görünür.

### 2.3. Default Həftəlik Rotasiya (`LEADERBOARD_FAB`, `Asia/Baku`, `UTC+4`)

| Gün aralığı (`UTC+4`) | Aktiv oyun | Qeyd |
|---|---|---|
| Bazar ertəsi `00:00` – Çərşənbə axşamı `23:59` | `BLITZ` | Həftə başı sürətli isinmə |
| Çərşənbə `00:00` – Cümə axşamı `23:59` | `TRUE_FALSE` | Həftəortası qısa sprint |
| Cümə `00:00` – Bazar `23:59` | `PAIR_MATCH` | Həftəsonu flaqman |

Eyni anda `LEADERBOARD_FAB`-da yalnız **1 aktiv oyun** göstərilir. Admin override mümkündür; Flutter heç vaxt günü özü hesablayıb oyunu dəyişmir — həmişə serverin qaytardığı `leaderboardFab.gameCode`, `windowStartsAt` və `windowEndsAt` dəyərlərinə tabe olur.

---

## 3. Yerləşmə (Placement) İnteqrasiya Nöqtələri

### 3.1. `LEADERBOARD_FAB` — Liderlər Tabı
- **Mövcud nöqtə:** `lib/features/leaderboard/leaderboard_screen.dart:623-632` (`Positioned(right: 6, bottom: 10)`).
- **Dəyişiklik:** `PairChallengeButton` yerinə `FeaturedGameFab` (`leaderboardFab`, `onRefresh`, `visible: selectedTab == 2`).
- **Açılma şərti:** həmin həftə `minWeeklyLessons = 1` + `rankings` seçimi aktiv.
  - `HIDDEN`: düymə ümumiyyətlə render olunmur.
  - `LOCKED_PREVIEW` (default): solğun/kilidli kart nişanı + qısa mesaj: `"1 dərs bitir → oyunu aç"` (basıldıqda `AppShellScope.selectTab(0)` ilə `Fənlər` tabına yönləndirir).
  - `AVAILABLE`: oyun rəngi/ikonu + `"+320 XP"` / `"+70 XP"` / `"+55 XP"` + qalan vaxt (`windowEndsAt`) badge-i.
  - `CONTENT_NOT_READY`: düymə gizlədilir (admin analitikasında xəbərdarlıq; lokal/start sorğusu bloklanır).
  - `DAILY_CAP_PRACTICE_ONLY`: düymə `"0 XP · Məşq"` nişanı ilə göstərilir (`dailyXpAttemptCap = 5` bitib, `postCapPracticeAllowed = true`).
- **Geriyə uyğunluq:** Backend `GET /api/v1/games/catalog` əlçatan deyilsə və ya `FEATURE_DISABLED` qaytarırsa, `GET /api/v1/gamification/leagues/current` içindəki köhnə `pairChallenge` aliası (`lib/data/api/api_leaderboard_repository.dart:39,108-115,153-157`) fallback kimi oxuna bilər (bax §8).

### 3.2. `PATH_SIDE_NODE` — Fənlər İlanvari Yolu
- **Mövcud nöqtələr:**
  - `lib/features/subjects/widgets/subjects_path_widgets.dart:210-214`: `DuoPathChestNode` hər `i > 0 && i % 2 == 0` mövzusundan əvvəl yerləşdirilir.
  - `lib/features/subjects/widgets/subjects_path_widgets.dart:255`: `DuoSideMascot` yalnız `i.isOdd` mövzularının qarşısında görünür (`i.isEven` qarşısı **boşdur**!).
  - `lib/features/subjects/subjects_screen.dart:702-703`: `HomeQuestBadges` sol yuxarıda (`top: 12, left: 10`).
  - `lib/features/subjects/subjects_screen.dart:719`: `_JumpToActiveButton` sağ aşağıda (`right: 16, bottom: 16`).
- **İnteqrasiya qaydası:**
  - Yeni `PathGameSideNode` yalnız `i.isEven` mövzularında (maskot olmayan tərəfdə) render edilir.
  - Görünmə şərtləri: (a) mövzu açıqdır və `>= 1` quiz tamamlanıb, (b) server `contentReadiness` keçilib, (c) `space >= 48` logical px (`lib/features/topics/widgets/duo_path_decor.dart:173-174` prinsipinə uyğun) və `MediaQuery.textScalerOf(context).scale(16) <= 20` (`lib/features/topics/widgets/topic_path_node.dart:142`).
  - **Zonaları qoru:** İlk mövzunun (`u == 0 && i == 0`) sol tərəfində `HomeQuestBadges`-la toqquşmamaq üçün yan qovşaq həmin mövzuda ya gizlədilir, ya da `pathAlignment <= 0` olan sağ tərəfə qoyulur (`subjects_screen.dart:541` padding-i nəzərə alınır). Sağ aşağı `_JumpToActiveButton` yalnız `Positioned` üzərində olduğu üçün scroll məzmunundakı `bottom: 120` boşluğu saxlanılır.
  - Ulduz göstəricisi: 0–3 ulduz (`StarRatingRow`), ilk tamamlanmada `65 XP`, təkrarda `10 XP` (enerji `5`).

### 3.3. `PRACTICE_HUB` — `Daha çox → Məşq`
- **Mövcud nöqtələr:**
  - `lib/app/hazirol_app.dart:709-716`: `AppShell.moreItems` hazırda **yalnız** `ShopScreen` (`'Mağaza'`) saxlayır.
  - `lib/core/navigation/app_shell.dart:78-89,105-112,288-358`: `moreItems`-ə yeni `AppDestination` əlavə edildikdə `Daha çox` sheet-i avtomatik açılır və ekranı `AppShellScope` ilə bükərək `MaterialPageRoute` ilə push edir.
- **Dəyişiklik:** `moreItems`-in başına/sonuna `AppDestination(id: 'practice', label: 'Məşq', ...)` → `PracticeHubScreen` əlavə et.
- **Görünmə və kontent:** Reytinqi gizlədən və liqası açılmamış istifadəçilər üçün **həmişə açıqdır**. `0` enerji, taymersiz, sakit UX:
  1. `Səhvlərimi təmizlə` (mövcud `ApiQuizRepository.startMistakeReplay()` / `LocalProgressRepository` təkrar axınına bağlanır — `subjects_path_widgets.dart:49-56`),
  2. `Sərbəst Cütünü tap` (`PAIR_MATCH`, taymersiz, yalnız açılmış/keçilmiş mövzulardan),
  3. `Kartlar` (`FLASHCARDS`, Phase 2 — `game_pair_items`-i 100% paylaşır).
- Gündəlik `XP` indikatoru: `X / 3` sessiya (`10 XP`/sessiya, maks `30 XP/gün`, sonra `0 XP`, `XP_BOOST` tətbiq olunmur).

### 3.4. `REWARDS_QUEST` — Tapşırıqlar Tabı və `daily-plan`
- **Mövcud nöqtələr:**
  - `lib/core/network/api_constants.dart:146`: `progressDailyPlan = '$_v1/progress/daily-plan'` **artıq elan olunub**, lakin `lib/` daxilində hələ istifadə edilmir!
  - `lib/features/rewards/rewards_screen.dart:154,173,186`: hazırda cəmi 2 `_Quest` kartı var (`$goal suala cavab ver` `:154`, `Gündəlik sandığı aç` `:173`), sonra `Divider` (`:186`), həftəlik seriya və `SABAH` (`:253`).
  - `lib/app/hazirol_app.dart:607-612,686-688`: `rewards` tabının qırmızı `showBadge` nöqtəsi.
- **İnteqrasiya:** Ayrı ağır `/quests` servisi MVP-də yaradılmır. `RewardsScreen` `GET /api/v1/progress/daily-plan` cavabındakı `items[]` içindən `type == 'MINI_GAME'` (`gameCode`, `placement`, `title`, `count`, `done`) elementlərini oxuyub `SliverList`-də 2 əsas `_Quest` kartından dərhal sonra (`rewards_screen.dart:186`-dən əvvəl) `MiniGameQuestCard` kimi göstərir. Tamamlanmamış `MINI_GAME` tapşırığı varsa, `showBadge`-ə opsional birləşdirilə bilər (UX səs-küyü yaratmamaq üçün feature flag ilə).

---

## 4. Oyun Mexanikaları, Taymer, Shake və `Timer Boost`

### 4.1. `PAIR_MATCH` — Dinamik 5-sətir Refill və 2-tərəfli Seçim

```mermaid
flowchart LR
  Start["Oyun başla (POST /games/{gameCode}/attempts)"] --> Batch["5 sətir göstər (leftCards / rightCards)"]
  Batch --> Pick["2-tərəfli seçim (sol və ya sağ)"]
  Pick --> Verify["POST .../batch (Idempotency-Key)"]
  Verify -->|"acceptedPairs"| Match["Yaşıl flash + Sfx + Haptic"]
  Match --> Fade["180 ms fade-out (digər sətirlər yerində qalır)"]
  Fade --> Refill["Yalnız həmin sətirə refillLeft/RightCards"]
  Refill -->|"Hədəf tamamlandı"| Complete["POST .../steps/{stepNo}/complete"]
  Verify -->|"wrongPairs"| Shake["300 ms shake + error haptic + 300 ms cooldown"]
  Shake --> Pick
  Batch -->|"Taymer <= 15s"| Boost["Timer Boost (+30 san, 10 almaz, 1x)"]
  Boost --> Batch
```

- **2-tərəfli seçim:** State-də `{String? selectedLeftId, String? selectedRightId}` saxlanılır. İstifadəçi əvvəl sol, sonra sağ — və ya əvvəl sağ, sonra sol — seçə bilər. Eyni sütunda başqa karta toxunsa seçim yerini dəyişir; seçili karta yenidən toxunsa seçim ləğv olunur (`deselect`).
- **Təhlükəsiz server yoxlaması (`pairId` sızmır):** Server `leftCards[]` və `rightCards[]` cavabında **heç vaxt** eşləşmə açarı (`pairId`) göndərmir. Hər iki tərəf seçildikdə klient `POST /api/v1/games/attempts/{attemptId}/batch` (`stepNo`, `batchSeq`, `matchedPairs`) göndərir; UX gecikməsini gizlətmək üçün gözləmə zamanı qısa pending pulse göstərilir, cavabda `acceptedPairs` gəldikdə təsdiqlənir, `wrongPairs` gəldikdə `300 ms` shake + rollback olur. (Kiçik batch-lərdə bütün `pairs[]` birbaşa `steps/{stepNo}/complete`-də də göndərilə bilər.)
- **Dinamik 5-sətir refill:** Ekranda hər zaman **5 sol + 5 sağ** sabit slot (`0..4`) var. Cüt təsdiqləndikdə:
  - Dərhal `matchedCount++`, cüt hüceyrələri `matched` animasiyasına (`180 ms` scale `0.94` + opacity `0`) keçir.
  - Digər 4 sətir **tərpənmir** (layout shift yoxdur, təsadüfi səhv toxunuşların qarşısını alır).
  - Cavabdakı `refillLeftCards` / `refillRightCards` yalnız boşalan `(leftSlot, rightSlot)` mövqelərini qarışdırılmış sıra ilə doldurur (`200 ms` scale-in).
  - Queue bitəndə qalan sətirlər tamamlanana qədər disabled boş yer saxlanılır (`matchedCount == targetCount` olduqda `steps/{stepNo}/complete` çağırılır).
- **Məzmun tipləri (`ItemContentType`):** `TEXT` (max 48 simvol), `FORMULA` (mono/riyazi font fallback, `maxLines: 2`, `FittedBox`), `IMAGE` (cache-li `NetworkImageView`, `48px` kvadrat).
- **Səhv effekti:** Hər iki seçilmiş karta `300 ms` horizontal `shake` (`sin(t * pi * 6) * 6px`; `disableAnimations` aktivdirsə yalnız `error` sərhəd rəngi), `AppHaptics.error()`, `Sfx.quizWrong` və **bütün lövhədə `300 ms` input cooldown** (tap spam-i bloklayır).

### 4.2. `BLITZ` və `TRUE_FALSE` Axını
- **`BLITZ`:** Mövcud `TactileOptionCard` və `QuestionSlideTransition` vidcetlərini yenidən istifadə edir. Yalnız `estimatedSec <= 15` və şəkilsiz (`imageUrl == null`) qısa suallar gəlir. 3 checkpoint (`checkpointXp = [10, 20, 40]`, `105 san`). Vaxt bitsə də keçilən checkpoint-in XP-si qorunur! Səhv cavab qısa izah flash-ı (`~450 ms`) verir və backend siyasətinə görə `exam_mistakes`-ə düşür.
- **`TRUE_FALSE`:** Böyük ifadə kartı (`statementText`, max 140 simvol) + aşağıda 2 iri düymə: **“YANLIŞ”** (`AppColors.error`) və **“DOĞRU”** (`AppColors.success`). 3 checkpoint (`checkpointXp = [10, 15, 30]`, `90 san`). İstəsəniz Phase 1.5-də sola/sağa swipe əlavə oluna bilər, amma MVP-də əsas idarəetmə **böyük düymələr**dir (a11y + tək əl istifadəsi üçün).
- **`SEQUENCE` (Phase 2):** 3–6 kartı `ReorderableListView` (drag handle ilə + keyboard/a11y yuxarı/aşağı düymələri) sıralamaq, `TactileButton("Yoxla")`.
- **`FLASHCARDS` (Phase 2):** `game_pair_items`-i 3D flip kart (`leftText ↔ rightText` + `exampleNote` + `explanation`) ilə göstərən taymersiz `PRACTICE_HUB` rejimi; “Bildim” / “Yenidən göstər”.

### 4.3. Server-əsaslı `expiresAt` Taymeri və Arxa Plan Davranışı
- **Saat sürüşməsi (clock skew) korreksiyası:** Server `catalog` cavabında `serverTime`, `start` cavabında `startedAt` / `expiresAt` (UTC/ISO-8601 `+04:00`) qaytarır. Client `serverOffset = serverTime.difference(DateTime.now().toUtc())` hesablayır və qalan vaxtı `expiresAt.difference(DateTime.now().toUtc().add(serverOffset))` ilə göstərir (`100 ms` `Ticker`/`Timer` yalnız bar/label yeniləyir).
- **`grace = 3 san`:** UI əsas sayğacı `timeLimitSec + boostSec` üzrə göstərir (`00:00`-da dərhal input kilidlənir); `+3 san` yalnız son in-flight `batch`/`complete` sorğusunun şəbəkə gecikməsinə görə düşməməsi üçündür — heç vaxt istifadəçiyə əlavə oyun vaxtı kimi verilmir.
- **Arxa plan (`WidgetsBindingObserver`):** Tətbiq `paused` / `inactive` olanda lokal sayğac dayandırılmır (server vaxtı axmağa davam edir!). `resumed` olanda `remaining` yenidən hesablanır; `<= 0` isə dərhal `GET /api/v1/games/attempts/{attemptId}` ilə final status sinxronizasiya edilir (`410 ATTEMPT_EXPIRED` olduqda keçilən checkpoint/səviyyə XP-si qorunur).
- **Taymer vizual halları:**
  - `> 30%`: `AppColors.info` (və ya oyunun aksent rəngi),
  - `<= 30%`: `AppColors.primary` (kəhrəba),
  - `<= 15 san`: `AppColors.error` + yüngül pulse (motion açıqdırsa) + son `5 san`da `countdown_tick.wav` (fallback: `Sfx.uiButtonTap` — bax §5.2).

### 4.4. `Timer Boost` (`+30 san`, `10 almaz`)
- Yalnız `LEADERBOARD_FAB` və `PATH_SIDE_NODE` vaxtlı rejimlərində, `PAIR_MATCH`-da səviyyə başına (`stepNo = 1..9`), `BLITZ` / `TRUE_FALSE` / `PATH_SIDE_NODE`-da run başına (`stepNo = 0`) **maks 1 dəfə** (`timeBoostUsedForUnit == false`).
- Görünmə anı: Taymer `<= 15 san` olanda (və ya vaxt bitəndə `grace` öncəsi / modal pəncərədə) kompakt pill düymə: `"+30 san · 10 almaz"`.
- Təsdiq axını:
  1. `expectedPriceDiamonds` = serverdən gələn cari qiymət (`10`).
  2. `Idempotency-Key` (attempt + `stepNo` + `'boost'` üzrə sabit saxlanır).
  3. `POST /api/v1/games/attempts/{attemptId}/time-boost`.
  4. Uğurlu → `expiresAt` yenilənir, `timeBoostUsedForUnit = true`, `deps.rewards.refreshDiamonds()`, `Sfx.energyCharge` + `AppHaptics.reward()`.
  5. `409 PRICE_CHANGED` → UI yeni qiyməti oxuyub təsdiq dialoqunu yeniləyir (pul avtomatik çıxılmır!).
  6. `409 TIME_BOOST_ALREADY_USED` → pill düyməni gizlət və `GET /attempts/{id}` ilə sinxronlaş.
  7. `409 INSUFFICIENT_DIAMONDS` → `showDiamondSheet(context)` açılır (mövcud almaz axını — `lib/features/subjects/widgets/subjects_path_widgets.dart:460`).

### 4.5. Enerji Çatışmazlığı Axını
- `lib/data/api/api_energy_controller.dart:349-353`: `ApiEnergyController.consume()` serverdə **heç nə çıxmayan** refresh no-op-dur. Buna görə bütün canlı mini-oyunlarda enerji yalnız `POST /api/v1/games/{gameCode}/attempts` sorğusu ilə **atomik** çıxılır.
- Əgər `409 INSUFFICIENT_ENERGY` gələrsə (və ya mock rejimdə `current < entryCost`): mövcud `showChallengeEnergySheet(context, minimum: config.energyCost)` (`lib/features/energy/challenge_energy_sheet.dart:11-26`) çağırılır.
- `PRO` (`energy.state.unlimited == true`) istifadəçidə giriş enerjisi badge-i `"PRO · 0"` kimi göstərilir.

---

## 5. Audio (`Sfx`), Haptik (`AppHaptics`) və Motion / Lottie Xəritəsi

### 5.1. Mövcud `Sfx` (43 `.wav`, `lib/core/sounds.dart:6-50`) İstifadə Xəritəsi

> [!IMPORTANT]
> `Sfx.enabled` (`lib/core/sounds.dart:55`) və `AppHaptics.enabled` (`lib/core/app_haptics.dart:9`) `init()` çağırılana qədər `false` başlayır və yalnız `lifecycleState == AppLifecycleState.resumed` olanda çalır (`sounds.dart:114-120`, `app_haptics.dart:31-33`). Desktop/test mühitində `MissingPluginException` səssiz udulur (`sounds.dart:78-86`). Oyun ekranı açılarkən `Sfx.preload(...)` çağırılmalıdır.

| Oyun hadisəsi | `Sfx` (`lib/core/sounds.dart`) | `AppHaptics` (`lib/core/app_haptics.dart`) |
|---|---|---|
| Düymə / kart seçimi | `Sfx.uiOptionSelect` | `AppHaptics.select()` |
| Seçimin ləğvi / CTA tap | `Sfx.uiButtonTap` | `AppHaptics.tap()` |
| Oyun ekranının / modalın açılması | `Sfx.lessonLaunch` / `Sfx.uiPopupOpen` | `AppHaptics.light()` |
| Düzgün cüt / cavab (run < 3) | `Sfx.quizCorrect` | `AppHaptics.success()` |
| Kombo 3 | `Sfx.combo3` | `AppHaptics.reward()` |
| Kombo 5 | `Sfx.combo5` | `AppHaptics.reward()` |
| Kombo 10, 15, ... | `Sfx.streakFire` | `AppHaptics.reward()` |
| Checkpoint (5/10/20 addım) | `Sfx.checkpoint5` / `checkpoint10` / `checkpoint20` | `AppHaptics.reward()` |
| Səhv cüt / cavab | `Sfx.quizWrong` | `AppHaptics.error()` |
| `Timer Boost` (`+30 san`) | `Sfx.energyCharge` | `AppHaptics.reward()` |
| Səviyyə / checkpoint tamamlandı | `Sfx.quizNext` | `AppHaptics.success()` |
| Bütün run tamamlandı (normal) | `Sfx.lessonComplete` | `AppHaptics.reward()` |
| Mükəmməl run (0 səhv) | `Sfx.lessonPerfect` | `AppHaptics.reward()` |
| XP sayımı + qazanc | `Sfx.xpCount` (3×), `Sfx.xpGain` | `AppHaptics.light()` |
| 1–3 ulduz (`PATH_SIDE_NODE`) | `Sfx.star1`, `Sfx.star2`, `Sfx.star3` | `AppHaptics.select()` |
| Mükafat sandığı / almaz | `Sfx.chestOpen`, `Sfx.diamondCollect`, `Sfx.gemNotes` (`List<Sfx>`, `sounds.dart:95`) | `AppHaptics.reward()` |
| Həftəlik liderlik irəliləyişi | `Sfx.podium` | `AppHaptics.reward()` |
| İzi qısa ipucu / salam | `Sfx.iziHello`, `Sfx.iziWink`, `Sfx.quizHint` | `AppHaptics.light()` |
| Qırılmış / bərpa olunmuş proqres | `Sfx.progressBreak`, `Sfx.progressRestore` | `AppHaptics.refresh()` |

*Preload paketi (`gamesPreload`):* `uiOptionSelect`, `uiButtonTap`, `lessonLaunch`, `quizCorrect`, `quizWrong`, `quizNext`, `combo3`, `combo5`, `streakFire`, `energyCharge`, `lessonComplete`, `lessonPerfect`, `xpCount`, `xpGain`, `star1`, `star2`, `star3`.

### 5.2. Çatışmayan 4 Səs Effekti (Design / Audio Backlog)

Mövcud `assets/sounds/` (43 `.wav`) daxilində bu 4 oyun səsi **yoxdur**:

| Yeni fayl yolu (`assets/sounds/...`) | Enum adı | İstifadə yeri | Hazır olana qədər fallback |
|---|---|---|---|
| `assets/sounds/game/countdown_tick.wav` | `Sfx.countdownTick` | Taymer `<= 5 san` olduqda hər saniyə | `Sfx.uiButtonTap` (aşağı həcm/yumşaq) və ya səssiz + yalnız vizual/haptik pulse |
| `assets/sounds/game/time_up_buzzer.wav` | `Sfx.timeUpBuzzer` | `00:00` vaxt bitməsi | `Sfx.progressBreak` + `AppHaptics.error()` |
| `assets/sounds/game/card_flip.wav` | `Sfx.cardFlip` | `FLASHCARDS` 3D çevirmə / `PAIR_MATCH` açılış | `Sfx.uiOptionSelect` |
| `assets/sounds/game/tile_shuffle.wav` | `Sfx.tileShuffle` | Dinamik refill / `SEQUENCE` qarışdırma | `Sfx.quizNext` |

### 5.3. Lottie Animasiyaları (`assets/animations/` — 67 JSON) və Mövcud Vidcetlər

`pubspec.yaml:12,18,24`-də `confetti: ^0.8.0`, `flutter_svg: ^2.2.0`, `lottie: ^3.3.1` artıq quraşdırılıb. `RewardMotion` enumu (`lib/core/design_system/widgets/reward_motion.dart:4-40`) 67 fayldan **36**-nı xəritələyir; 31 əlavə JSON hazırda istifadəsini gözləyir:

| Məqsəd | Mövcud `RewardMotion` | Unmapped Lottie (`RewardMotion`-a əlavə edilə bilər) | Əlavə UI/Motion |
|---|---|---|---|
| Giriş / gözləmə | `RewardMotion.loading`, `RewardMotion.lessonStart` | `izi_focus.json`, `izi_thinking.json`, `izi_exam_ready.json` | `HazirolMascot` |
| Düzgün / Kombo | `RewardMotion.correct`, `comboFive`, `comboTen` | `izi_clapping.json`, `izi_high_five.json`, `izi_proud.json` | `SuccessGleam` |
| Səhv / Təşviq | `RewardMotion.encourage` | `izi_hint.json`, `izi_pleading.json` | `300 ms` horizontal shake |
| Bitirmə / Rekord | `RewardMotion.celebration`, `xp`, `level`, `topicMastered` | `perfect_quiz.json`, `personal_best.json`, `izi_discovery.json` | `confetti ^0.8.0` + `StarRatingRow` |
| Sakit `PRACTICE_HUB` | `RewardMotion.refresh`, `mistakeFixed` | `izi_reading.json`, `izi_review.json`, `izi_take_break.json` | `ChunkyProgressBar` |
| Boş / Offline | `RewardMotion.empty` | `izi_offline.json`, `izi_maintenance.json` | `LoadStateIllustration` |

**A11y / `disableAnimations`:** `MediaQuery.disableAnimationsOf(context) == true` olduqda shake, pulse, confetti və uzun transition-lar `Duration.zero`/statik kadrla əvəz olunur (`RewardAnimation`, `reward_motion.dart:62-79`), `AppHaptics` isə çox-impulslu ardıcıllığı 1 impulsa endirir (`app_haptics.dart:71-74`).

**Təkrar istifadə ediləcək dizayn sistemi vidcetləri:** `TactileButton`, `TactileOptionCard`, `TactilePressListener`, `ChunkyProgressBar`, `QuestionSlideTransition`, `StarRatingRow`, `SuccessGleam`, `RewardAnimation`, `RewardReveal`, `HazirolMascot`, `DiamondCount`, `EnergyTopBarBadge`, `showChallengeEnergySheet`.

---

## 6. `Transform.scale(1.1)` Kompakt Ekran Qaydaları

`lib/app/hazirol_app.dart:628-655` bütün tətbiqi xarici `Transform.scale(scale: 1.1)` ilə böyüdür və `MediaQuery.size` ölçüsünü `1.1`-ə bölür. Bu səbəbdən mini-oyun grid-ləri real cihazdan **~9% dar** məntiqi genişliyə sığmalıdır:

| Fiziki ekran (en × hün, dp) | Məntiqi ekran (`÷ 1.1`) | Grid daxili en (`padding: 14×2`) | 2-sütunlu kart eni (`gap: 10`) |
|---|---|---|---|
| `360 × 690` | **`327.3 × 627.3`** | `299.3` px | **`144.6` px** |
| `375 × 812` | **`340.9 × 738.2`** | `312.9` px | **`151.4` px** |
| `390 × 844` | **`354.5 × 767.3`** | `326.5` px | **`158.2` px** |
| `412 × 915` | **`374.5 × 831.8`** | `346.5` px | **`168.2` px** |

**Məcburi layout qaydaları:**
1. Horizontal padding maksimum `14` logical px (`16`+ dar telefonlarda `PAIR_MATCH` düymələrini sıxır); sütunlararası boşluq `10–12` logical px.
2. `PAIR_MATCH` 5 sətir **həmişə scroll-suz** `360 × 690` (`327 × 627` məntiqi) ekrana sığmalıdır:
   - Header (`Close`, progress/target, taymer, enerji): `<= 56 px`.
   - Title / combo banner: `<= 44 px`.
   - 5 sətir × (`64–74 px` kart + `8–10 px` gap) = `~370–410 px`.
   - Bottom `Timer Boost` / status zolağı: `<= 52 px`.
   - Cəmi: `~522–562 px` < `627 px` (safe area çıxılandan sonra da sığır!).
3. Minimum toxunma sahəsi: **`>= 48 × 48` logical px** (bütün düymə, kart, `Close`, `Timer Boost`).
4. Mətn miqyası: `maxLines: 2` + `overflow: TextOverflow.ellipsis` və ya `FittedBox(fit: BoxFit.scaleDown)`; `textScaler.scale(16) > 20` olduqda `SingleChildScrollView` fallback aktivləşir (overflow yoxdur).
5. `SafeArea` + `AnnotatedRegion<SystemUiOverlayStyle.light>` istifadə edilir; `AppColors.onAccent(bg)` (`lib/core/design_system/app_palette.dart:6-12`) ilə kontrast `>= 4.5:1` təmin olunur.
6. **Oyun palitrası (sərt `_red` əvəzinə):**
   - `PAIR_MATCH`: `AppColors.streakAccent` / `#FF4545` təhlükəsiz aksenti + dark canvas üstündə yüksək kontrastlı kartlar (və ya `AppColors.error` tonu),
   - `BLITZ`: `AppColors.primary` / `AppColors.iziOrange` (`onAccent` dark text),
   - `TRUE_FALSE`: `AppColors.info` + `AppColors.success` (Doğru) / `AppColors.error` (Yanlış),
   - `PRACTICE_HUB`: `AppColors.secondary` (sakit firuzəyi, `RewardsScreen` başlığına uyğun).

---

## 7. Dart Modelləri, Repozitoriya İnterfeysləri və Qovluq Strukturu

### 7.1. Qovluq Strukturu (`lib/`)

```text
lib/
  data/
    models/
      game_models.dart          # 🆕 GameCatalog, GameConfig, GameAttempt, PairCardItem, FlashcardItem, StatementItem, SequenceItem, PlanItemType
    repositories/
      games_repository.dart     # 🆕 abstract interface class GamesRepository
    api/
      api_games_repository.dart # 🆕 /api/v1/games/* + persisted Idempotency-Key + serverTime clock skew
      api_pair_challenge.dart   # 🔧 deprecated fallback olaraq saxlanır, Phase 3-də silinir
    mock/
      mock_games_repository.dart # 🆕 offline/mock bank + rotation + energy/dailyCap simulyasiyası
      local_progress_repository.dart # 🔧 recordGameStep() + XP boost support
  features/
    games/
      widgets/
        featured_game_fab.dart      # 🆕 Leaderboard FAB (LOCKED_PREVIEW / AVAILABLE / HIDDEN)
        path_game_side_node.dart    # 🆕 Fənlər yolu i.isEven yan qovşaq (3 ulduz)
        mini_game_quest_card.dart   # 🆕 Tapşırıqlar / daily-plan MINI_GAME kartı
        game_top_bar.dart           # 🆕 Close, progress/checkpoint, server taymer, enerji/PRO badge
        game_timer_boost_pill.dart  # 🆕 +30 san · 10 almaz (409 PRICE_CHANGED axını)
        game_result_sheet.dart      # 🆕 XP, ulduz, kombo, confetti, Lottie, replay/exit
        shake_wrapper.dart          # 🆕 300 ms shake + disableAnimations guard
      engines/
        pair_match_view.dart        # 🆕 2-tərəfli seçim + dinamik 5-sətir refill + 300 ms cooldown
        blitz_view.dart             # 🆕 Qısa Question + 3 checkpoint
        true_false_view.dart        # 🆕 Statement + 2 iri düymə + 3 checkpoint
        sequence_view.dart          # 🆕 Phase 2: ReorderableListView + a11y ok düymələri
        flashcards_view.dart        # 🆕 Phase 2: 3D flip kart (game_pair_items paylaşır)
      game_session_controller.dart  # 🆕 ChangeNotifier: lifecycle, timer, idempotency, FX dispatch
      game_shell_screen.dart        # 🆕 Intro → Active Engine → Result orkestratoru
      practice_hub_screen.dart      # 🆕 Daha çox → Məşq (0 enerji, taymersiz)
      game_fx.dart                  # 🆕 Sfx + AppHaptics + RewardMotion event adapteri
```

### 7.2. Əsas Dart Modelləri (`lib/data/models/game_models.dart`)

```dart
enum GameCode { pairMatch, blitz, trueFalse, sequence, flashcards, rapidReview }
enum GamePlacement { leaderboardFab, pathSideNode, practiceHub, rewardsQuest }
enum GameSessionMode { rankedFab, pathBonus, freePractice }
enum GameAttemptStatus { inProgress, completed, expired, abandoned }
enum GameDifficulty { easy, medium, high } // Backend adapteri Question.difficulty='HARD' -> GameDifficulty.high çevirir
enum ItemContentType { text, formula, image }
enum EligibilityState {
  hidden,
  lockedPreview,
  available,
  contentNotReady,
  dailyCapPracticeOnly,
}
enum PlanItemType {
  reviewDue,
  weakTopicQuiz,
  nextTopicQuiz,
  subjectMock,
  generalMock,
  mistakeReplay,
  miniGame, // 🆕 GET /api/v1/progress/daily-plan
}

class GameCatalog {
  const GameCatalog({
    required this.trackId,
    required this.timezone,
    required this.serverTime,
    required this.globalKillSwitch,
    required this.fabXpAttemptsUsed,
    required this.fabXpAttemptsCap,
    required this.fabXpAttemptsRemaining,
    required this.practiceXpSessionsUsed,
    required this.practiceXpSessionsCap,
    required this.postCapPracticeAllowed,
    required this.xpBoostActive,
    this.xpBoostUntil,
    this.leaderboardFab,
    this.practiceHub = const [],
    this.pathNodes = const [],
  });
  final String trackId, timezone;
  final DateTime serverTime;
  final DateTime? xpBoostUntil;
  final bool globalKillSwitch, postCapPracticeAllowed, xpBoostActive;
  final int fabXpAttemptsUsed, fabXpAttemptsCap, fabXpAttemptsRemaining;
  final int practiceXpSessionsUsed, practiceXpSessionsCap;
  final GameConfig? leaderboardFab;
  final List<PracticeHubEntry> practiceHub;
  final List<PathNodeGame> pathNodes;
}

class GameConfig {
  const GameConfig({
    required this.gameCode,
    required this.title,
    required this.placement,
    required this.eligibilityState,
    required this.energyCost,
    required this.timeLimitSec,
    required this.graceSec,
    required this.levelCount,
    required this.levelTargets,
    required this.levelXp,
    required this.maxXp,
    required this.xpBoostEligible,
    required this.entranceAnimationEnabled,
    required this.timeBoostEnabled,
    required this.timeBoostAddSec,
    required this.timeBoostPriceDiamonds,
    required this.contentReady,
    required this.publishedCount,
    required this.minRequired,
    this.minWeeklyLessons = 1,
    this.completedWeeklyLessons = 0,
    this.lockReason,
    this.windowStartsAt,
    this.windowEndsAt,
    this.inProgressAttemptId,
  });

  final GameCode gameCode;
  final String title;
  final GamePlacement placement;
  final EligibilityState eligibilityState;
  final int energyCost;
  final int? timeLimitSec; // null = taymersiz (PRACTICE_HUB)
  final int graceSec; // default 3
  final int levelCount;
  final List<int> levelTargets; // PAIR_MATCH: [15,20,25,30,35,40,48,56,65]
  final List<int> levelXp; // səviyyə və ya checkpoint XP
  final int maxXp; // >= 0 (0 XP məşq dəstəklənir)
  final bool xpBoostEligible;
  final bool entranceAnimationEnabled;
  final bool timeBoostEnabled;
  final int timeBoostAddSec; // 30
  final int timeBoostPriceDiamonds; // 10
  final bool contentReady;
  final int publishedCount, minRequired;
  final int minWeeklyLessons, completedWeeklyLessons;
  final String? lockReason, inProgressAttemptId;
  final DateTime? windowStartsAt, windowEndsAt;
}

class PracticeHubEntry {
  const PracticeHubEntry({
    required this.gameCode,
    required this.title,
    required this.energyCost,
    required this.timed,
    required this.sessionXp,
    required this.xpBoostEligible,
    required this.available,
    this.readyTopicCount = 0,
    this.reason,
  });
  final GameCode gameCode;
  final String title;
  final int energyCost, sessionXp, readyTopicCount;
  final bool timed, xpBoostEligible, available;
  final String? reason;
}

class PathNodeGame {
  const PathNodeGame({
    required this.topicId,
    required this.subjectId,
    required this.gameCode,
    required this.title,
    required this.energyCost,
    required this.timeLimitSec,
    required this.levelXp,
    required this.replayXpCap,
    required this.bestStars,
    required this.xpBoostEligible,
    required this.available,
  });
  final String topicId, subjectId, title;
  final GameCode gameCode;
  final int energyCost, timeLimitSec, replayXpCap, bestStars;
  final List<int> levelXp;
  final bool xpBoostEligible, available;
}

/// Server heç vaxt `pairId` sızdırmır; `leftCards` və `rightCards` ayrıdır.
class PairCardItem {
  const PairCardItem({
    required this.id,
    required this.type,
    required this.text,
    this.imageUrl,
  });
  final String id, text;
  final ItemContentType type;
  final String? imageUrl;
}

/// `FLASHCARDS` (Phase 2) üçün `game_pair_items` birbaşa ön/arxa tərəfi paylaşır.
class FlashcardItem {
  const FlashcardItem({
    required this.id,
    required this.frontText,
    required this.backText,
    this.exampleNote,
    this.explanation,
  });
  final String id, frontText, backText;
  final String? exampleNote, explanation;
}

class StatementItem {
  const StatementItem({
    required this.id,
    required this.statementText,
    this.shortNote,
  });
  final String id;
  final String statementText;
  final String? shortNote;
}

class SequenceItem { // Phase 2
  const SequenceItem({
    required this.id,
    required this.prompt,
    required this.steps,
  });
  final String id, prompt;
  final List<({String id, String text})> steps;
}

class GameBatchResult {
  const GameBatchResult({
    required this.acceptedPairs,
    required this.wrongPairs,
    required this.matchedCount,
    required this.targetCount,
    required this.nextBatchSeq,
    required this.refillLeftCards,
    required this.refillRightCards,
    this.expiresAt,
  });
  final List<({String leftId, String rightId, bool correct})> acceptedPairs;
  final List<({String leftId, String rightId})> wrongPairs;
  final int matchedCount, targetCount, nextBatchSeq;
  final List<PairCardItem> refillLeftCards, refillRightCards;
  final DateTime? expiresAt;
}

class GameAttempt {
  const GameAttempt({
    required this.attemptId,
    required this.gameCode,
    required this.placement,
    required this.sessionMode,
    required this.status,
    required this.xpEligible,
    required this.xpMultiplier,
    required this.chargedEnergy,
    required this.currentStep,
    required this.totalSteps,
    required this.stepTarget,
    required this.startedAt,
    required this.timeBoostUsedForUnit,
    required this.timeBoostPriceDiamonds,
    required this.timeBoostAddSec,
    this.timeLimitSec,
    this.graceSec = 3,
    this.expiresAt,
    this.batchSeq = 1,
    this.leftCards = const [],
    this.rightCards = const [],
    this.statements = const [],
    this.questions = const [],
    this.sequences = const [],
  });
  final String attemptId;
  final GameCode gameCode;
  final GamePlacement placement;
  final GameSessionMode sessionMode;
  final GameAttemptStatus status;
  final bool xpEligible, timeBoostUsedForUnit;
  final int xpMultiplier, chargedEnergy, currentStep, totalSteps, stepTarget;
  final int? timeLimitSec;
  final int graceSec, timeBoostPriceDiamonds, timeBoostAddSec, batchSeq;
  final DateTime startedAt;
  final DateTime? expiresAt;
  final List<PairCardItem> leftCards, rightCards;
  final List<StatementItem> statements;
  final List<Question> questions; // mövcud lib/data/models/question.dart (correctOptionId boş)
  final List<SequenceItem> sequences;
}

class GameStepResult {
  const GameStepResult({
    required this.attemptId,
    required this.stepNo,
    required this.passed,
    required this.correctCount,
    required this.wrongCount,
    required this.baseXp,
    required this.xpMultiplier,
    required this.awardedXp,
    required this.attemptXp,
    required this.weeklyXp,
    required this.totalXp,
    required this.mistakesLogged,
    required this.attemptStatus,
    required this.leagueJoinedNow,
    this.starsEarned,
    this.nextStep,
    this.nextStepTarget,
    this.nextExpiresAt,
    this.nextPayload,
  });
  final String attemptId;
  final int stepNo, correctCount, wrongCount, baseXp, xpMultiplier;
  final int awardedXp, attemptXp, weeklyXp, totalXp, mistakesLogged;
  final bool passed, leagueJoinedNow;
  final GameAttemptStatus attemptStatus;
  final int? starsEarned, nextStep, nextStepTarget;
  final DateTime? nextExpiresAt;
  final Map<String, dynamic>? nextPayload;
}

class TimeBoostResult {
  const TimeBoostResult({
    required this.attemptId,
    required this.stepNo,
    required this.addedSec,
    required this.chargedDiamonds,
    required this.newDiamondBalance,
    required this.expiresAt,
    required this.timeBoostUsedForUnit,
  });
  final String attemptId;
  final int stepNo, addedSec, chargedDiamonds, newDiamondBalance;
  final DateTime expiresAt;
  final bool timeBoostUsedForUnit;
}

/// `POST /api/v1/games/attempts/{attemptId}/finish` cavabı (`GameAttemptSummaryResponse`).
class GameAttemptSummary {
  const GameAttemptSummary({
    required this.attemptId,
    required this.status,
    required this.bestCombo,
    required this.correctCount,
    required this.wrongCount,
    required this.totalXpAwarded,
  });
  final String attemptId;
  final GameAttemptStatus status; // completed | expired
  final int bestCombo, correctCount, wrongCount, totalXpAwarded;
}
```

> **Qeyd:** `PAIR_MATCH` cavabında `pairId` ümumiyyətlə yoxdur — server yalnız qarışdırılmış `leftCards[]` və `rightCards[]` qaytarır və uyğunluğu `/batch` / `steps/{stepNo}/complete` daxilində yoxlayır. `BLITZ` üçün `correctOptionId` boş, `TRUE_FALSE` üçün `isTrue` yoxdur, `SEQUENCE` üçün `steps[]` qarışdırılmışdır.

### 7.3. Repozitoriya İnterfeysi (`lib/data/repositories/games_repository.dart`)

```dart
abstract interface class GamesRepository {
  Future<GameCatalog> getCatalog();
  Future<List<GameAttempt>> getInProgressAttempts();
  Future<GameAttempt> startAttempt({
    required GameCode gameCode,
    required GamePlacement placement,
    required int expectedEnergyCost,
    required String idempotencyKey,
    String? subjectId,
    String? topicId,
  });
  Future<GameAttempt> getAttempt(String attemptId);
  Future<GameBatchResult> submitPairBatch({
    required String attemptId,
    required int stepNo,
    required int batchSeq,
    required List<({String leftId, String rightId})> matchedPairs,
    required String idempotencyKey,
  });
  Future<GameStepResult> completeStep({
    required String attemptId,
    required int stepNo,
    required Map<String, dynamic> answerPayload,
    required String idempotencyKey,
  });
  Future<TimeBoostResult> purchaseTimeBoost({
    required String attemptId,
    required int stepNo, // PAIR_MATCH: 1..9, digər vaxtlı oyunlar: 0
    required int expectedPriceDiamonds,
    required String idempotencyKey,
  });
  Future<GameAttemptSummary> finishAttempt({
    required String attemptId,
    required String idempotencyKey,
  });
  Future<void> abandonAttempt({
    required String attemptId,
    required String idempotencyKey,
  });
}
```

`AppDependencies` (`lib/app/app_scope.dart:25-49`) daxilinə `final GamesRepository gamesRepository;` əlavə edilir (`ApiGamesRepository` və ya `MockGamesRepository`).

### 7.4. İstehlak Ediləcək Endpoint-lər (`lib/core/network/api_constants.dart`)

- `GET /api/v1/games/catalog` (aktiv `leaderboardFab`, `practiceHub`, `pathNodes`, `dailyLimits`, `serverTime`)
- `POST /api/v1/games/{gameCode}/attempts` (`Idempotency-Key` **məcburi**, `expectedEnergyCost`, `X-Track-Id`)
- `GET /api/v1/games/attempts/in-progress` (aktiv cəhdlər siyahısı)
- `GET /api/v1/games/attempts/{attemptId}` (resume / background sinxronizasiyası)
- `POST /api/v1/games/attempts/{attemptId}/batch` (`Idempotency-Key` **məcburi**, `PAIR_MATCH` 5-sətir refill + cüt doğrulaması)
- `POST /api/v1/games/attempts/{attemptId}/steps/{stepNo}/complete` (`Idempotency-Key` **məcburi**, `pairs` / `answers` / `orders`)
- `POST /api/v1/games/attempts/{attemptId}/time-boost` (`Idempotency-Key` **məcburi**, `stepNo`, `expectedPriceDiamonds`)
- `POST /api/v1/games/attempts/{attemptId}/finish` (`Idempotency-Key` **məcburi**)
- `POST /api/v1/games/attempts/{attemptId}/abandon` (`Idempotency-Key` **məcburi**)
- `GET /api/v1/progress/daily-plan` (mövcud `ApiConstants.progressDailyPlan`, `:146` — `PlanItemType.MINI_GAME`, `gameCode`, `placement`)
- **Deprecated alias (yalnız geriyə uyğun fallback):** `GET /api/v1/gamification/leagues/current` içindəki `pairChallenge` (`api_leaderboard_repository.dart:39`) və `/api/v1/gamification/pair-challenge/*` (`api_constants.dart:158-160`).

> **Xəta kodlarının emalı:**
> - `401 SESSION_REPLACED` → qlobal sessiya dialoqu (`hazirol_app.dart`).
> - `403 FEATURE_DISABLED | CHALLENGE_DISABLED | PAYWALL_REQUIRED` → düyməni gizlət / kataloqu yenilə.
> - `409 PRICE_CHANGED` → qiyməti/enerjini yenidən oxu, istifadəçiyə təsdiq yenidən göstər (avtomatik ödəniş yoxdur).
> - `409 INSUFFICIENT_ENERGY` → `showChallengeEnergySheet(context, minimum: config.energyCost)`.
> - `409 INSUFFICIENT_DIAMONDS` → `showDiamondSheet(context)`.
> - `409 TIME_BOOST_ALREADY_USED | ATTEMPT_NOT_ACTIVE` → UI-ı sinxronlaşdır (`GET /attempts/{id}`).
> - `409 ATTEMPT_ALREADY_IN_PROGRESS | CHALLENGE_ALREADY_STARTED` → `GET /attempts/{id}` / `in-progress` ilə mövcud cəhdi bərpa et.
> - `410 ATTEMPT_EXPIRED` → input-u kilidlə, keçilmiş checkpoint XP-si ilə nəticə ekranını aç.
> - `422 IDEMPOTENCY_KEY_REUSED` → köhnə key-i təmizlə, xəta bildir.
> - `429 RATE_LIMITED | DAILY_GAME_CAP_REACHED` → retry backoff / limit bildirişi (əgər `postCapPracticeAllowed` isə `0 XP` rejimini göstər).

---

## 8. Mock / Offline Fallback və Köhnə API Uyğunluğu

1. **Mock / Offline rejim (`MockGamesRepository`):**
   - Mövcud `lib/data/mock/mock_seed_data.dart` cəmi 1 aktiv istiqamət (`track_mag`), 4 fənn (`sub_inf`, `sub_log`, `sub_az`, `sub_eng`), 12 mövzu (`13` `SeedTopic(` — sətir 25 konstruktor), 13 quiz (`14` `SeedQuiz(` — sətir 43 konstruktor) və 77 `Question(` saxlayır.
   - `mock_game_seed_data.dart` ayrıca yaradılır: fənn-başı 20 pair, 15 true/false (mock rahatlığı üçün; `sub_log`-da opsional `MATH_FAST` daxil). Real backend-də track-level `PUBLISHED` həddi `PAIR_MATCH >= 20`, `TRUE_FALSE >= 15`, `BLITZ >= 15`, `SEQUENCE >= 10`, `FLASHCARDS >= 10`-dur; `PATH_SIDE_NODE` isə **mövzu-başı (per-topic)** readiness yoxlayır.
   - Lokal enerji: `EnergyController.consume(cost)` (`lib/features/energy/energy_controller.dart:285-305`) mock rejimdə real çıxılır.
   - Lokal gündəlik limit: `profileStore`-da `games.dailyAttempts.$accountKey.$dayOrdinal` (`<= 5`) və `games.practiceXp.$accountKey.$dayOrdinal` (`<= 30`) saxlanılır.
   - Hesab/istiqamət dəyişdikdə (`_scope = '${user?.id}|${user?.activeTrackId}'`) bütün in-flight cavablar ignorlanır (`pair_challenge.dart:147-152` naxışı).
2. **İstifadə ediləcək `Idempotency-Key` saxlama açarları:**
   - `games.startKey.$scope.$gameCode.$placement` (uğurda və ya `403`/`409`-da silinir)
   - `games.batchKey.$scope.$attemptId.$stepNo.$batchSeq` (uğurda silinir)
   - `games.stepKey.$scope.$attemptId.$stepNo` (uğurda silinir)
   - `games.boostKey.$scope.$attemptId.$stepNo` (uğurda silinir)
   - `games.finishKey.$scope.$attemptId` və `games.abandonKey.$scope.$attemptId` (uğurda silinir)
3. **Legacy fallback:** Əgər backend `/api/v1/games/catalog` sorğusuna `404` qaytarırsa, `ApiGamesRepository` müvəqqəti olaraq `leagues/current` içindəki `pairChallenge` obyektinə fallback edə bilər (lakin yeni `PAIR_MATCH` `10` enerji / `320 XP` konfiqi aktivləşdirildikdə `pair_challenge.dart` deaktiv edilir).

---

## 9. Mərhələli Yol Xəritəsi (Phase 1 / 2 / 3)

| Mərhələ | Əhatə dairəsi | Çıxış (Exit) kriteriyası | Feature Flag / Rollout |
|---|---|---|---|
| **Phase 1 (MVP)** | `lib/features/games/` özəyi (`GamesRepository`, `GameSessionController`, `GameFx`, `ShakeWrapper`, `GameTimerBoostPill`); bug-ları düzəldilmiş `PAIR_MATCH` (2-tərəfli seçim + 5-sətir refill + `105 san`, max `320 XP`); `BLITZ` (`105 san`, max `70 XP`); `TRUE_FALSE` (`90 san`, max `55 XP`); `LEADERBOARD_FAB` (`LOCKED_PREVIEW` + rotasiya); `PATH_SIDE_NODE` (`i.isEven`, 3 ulduz); `PRACTICE_HUB` (`Daha çox → Məşq`: Səhvlər + sərbəst `PAIR_MATCH`); `REWARDS_QUEST` (`daily-plan` `MINI_GAME`). Fənn sırası: `sub_inf → sub_eng → sub_log → sub_az`. | Bütün Phase 1 testləri yaşıl, `360×690` & `textScaler 1.3` overflow-suz, backend readiness `>= 20 / 15 / 15` keçilmiş, `PAIR_MATCH.enabled` admin paneldən açılıb. | Server `enabled` + `eligibilityState` (`HIDDEN \| LOCKED_PREVIEW \| AVAILABLE \| CONTENT_NOT_READY \| DAILY_CAP_PRACTICE_ONLY`) |
| **Phase 2** | `SEQUENCE` (`ReorderableListView` + a11y), `FLASHCARDS` (`game_pair_items` flip kartı), `RAPID_REVIEW` (`PRACTICE_HUB`), çatışmayan 4 `.wav` səsin əlavə olunması, `RewardMotion`-a unmapped Lottie-lərin bağlanması, opsional `TRUE_FALSE` swipe jesti, yeni track-lər (`track_dq`, `track_abit`, `track_miq`). | `SEQUENCE >= 10`, `FLASHCARDS >= 10` `PUBLISHED`, Audio QA tamamlanıb, multi-track switcher test olunub. | Per-game & per-track `enabled` |
| **Phase 3** | Legacy `pair_challenge.dart` və `api_pair_challenge.dart`-ın tam silinməsi, `leagues/current.pairChallenge` fallback-inin çıxarılması, performans/frame-budget optimizasiyası (`60 fps` aşağı-seqment Android), analitika funnel hadisələrinin yekun təmizliyi. | Köhnə `pair_challenge` referansı `0` (migrasiya bitib), crash-free `>= 99.8%`. | Köhnə endpoint deprecation bitdikdə |

---

## 10. Test Matrisi

Mövcud test bazasına (`test/pair_challenge_test.dart`, `test/leaderboard_contract_test.dart`, `test/sounds_test.dart`, `test/app_haptics_test.dart`, `test/energy_screen_test.dart`, `test/reward_motion_test.dart`) əlavə olunacaq testlər:

| Səviyyə | Test faylı | Yoxlanılan ssenarilər |
|---|---|---|
| Contract | `test/games_contract_test.dart` | `GameCatalog` / `GameConfig` (`maxXp == 0` qəbul edilir), `GameAttempt` (`serverTime`, `expiresAt`, `timeBoostUsedForUnit`, `pairId` sızmır), `GameBatchResult`, `PAIR_MATCH` / `BLITZ` / `TRUE_FALSE` JSON parse, `403`/`409`/`410`/`429` `ApiError` kodları (`PRICE_CHANGED`, `INSUFFICIENT_ENERGY`, `INSUFFICIENT_DIAMONDS`, `TIME_BOOST_ALREADY_USED`, `ATTEMPT_ALREADY_IN_PROGRESS`, `ATTEMPT_EXPIRED`, `DAILY_GAME_CAP_REACHED`), `PlanItemType.MINI_GAME` parse. |
| Unit | `test/game_session_controller_test.dart` | `Idempotency-Key` retry saxlanması və təmizlənməsi; `clock skew` hesablanması; `paused → resumed` vaxt yenilənməsi; `grace = 3s` input kilidi; hesab/track dəyişəndə köhnə cavabın atılması; `dailyXpAttemptCap = 5` və `dailyPracticeXpCap = 3` (`30 XP`). |
| Unit | `test/pair_match_logic_test.dart` | 2-tərəfli seçim (sol→sağ, sağ→sol, deselect, sütun dəyişmə); dinamik 5-sətir refill (qalan 4 sətir indeksini dəyişmir); `300 ms` cooldown ərzində kliklərin bloklanması; queue bitəndə `complete` trigger. |
| Widget | `test/games_ui_test.dart` | `360×690` (`327×627` məntiqi), `390×844` və `textScaler 1.3` — overflow yoxdur; `busy == true` zamanı CTA disable + spinner; level 1 resume zamanı enerji çipinin gizlənməsi; `LOCKED_PREVIEW` / `HIDDEN` / `AVAILABLE` FAB halları; `PATH_SIDE_NODE` `i.isEven` və `HomeQuestBadges` ilə kəsişməməsi; `PRACTICE_HUB` `Daha çox` menyusunda açılması; `Timer Boost` `409 PRICE_CHANGED` təsdiq yeniləməsi. |
| A11y / Motion | `test/games_a11y_motion_test.dart` | `disableAnimations: true` olduqda shake/confetti/pulse söndürülür; `Semantics` düymə etiketləri; min `48×48` touch target; `Sfx` & `AppHaptics` `lifecycleState` və `enabled` guard-ları. |
| Integration (mock) | `test/games_flow_test.dart` | `PAIR_MATCH` / `BLITZ` / `TRUE_FALSE` tam start → error shake → boost → complete → `daily-plan` yenilənməsi → `rewards` almaz/XP yenilənməsi. |

---

## 11. Qəbul Kriteriyaları (Flutter Frontend)

1. `pair_challenge.dart`-ın bütün 10 qüsuru (§1.1) aradan qaldırılır: vurma cədvəli əsas rejimdən çıxır, `2-tərəfli` seçim və `dinamik 5-sətir refill` işləyir, `busy` disable və `level 1` resume çipi düzəlir, `Idempotency-Key` bütün mutasiya endpoint-lərində (`start`, `batch`, `steps/{stepNo}/complete`, `time-boost`, `finish`, `abandon`) göndərilir.
2. `LEADERBOARD_FAB` yalnız 1 aktiv rotasiya oyununu (`BLITZ` / `TRUE_FALSE` / `PAIR_MATCH`) göstərir və `HIDDEN | LOCKED_PREVIEW | AVAILABLE | CONTENT_NOT_READY | DAILY_CAP_PRACTICE_ONLY` hallarını düzgün render edir.
3. `PATH_SIDE_NODE` `Fənlər` yolunda yalnız `i.isEven` mövzularında, `HomeQuestBadges` və `_JumpToActiveButton` zonalarına toxunmadan, `space >= 48` və `textScaler.scale(16) <= 20` şərtləri ilə görünür və 0–3 ulduz göstərir.
4. `PRACTICE_HUB` `AppShell.moreItems` daxilində `Daha çox → Məşq` kimi əlavə edilir, `0` enerji və taymersiz işləyir, reytinqi gizlədən user-lər üçün açıqdır və yalnız açılmış mövzuların məzmununu göstərir.
5. `RewardsScreen` `GET /api/v1/progress/daily-plan` (`PlanItemType.MINI_GAME`) elementlərini ayrıca `/quests` servisi olmadan göstərir.
6. Bütün `LEADERBOARD_FAB` və `PATH_SIDE_NODE` oyunlarında giriş enerjisi (`10/10/8/5`) server tərəfindən 1 dəfəlik atomik çıxılır (sual-başı `-1` yoxdur), `PRO` istifadəçilər `0` enerji ilə oynayır.
7. `Timer Boost` (`+30 san`, default `10 almaz`, maks `1×`/səviyyə və ya run) `expectedPriceDiamonds` + `Idempotency-Key` göndərir və `409 PRICE_CHANGED` / `409 INSUFFICIENT_DIAMONDS` hallarını düzgün idarə edir.
8. Taymer `serverTime` / `expiresAt` sürüşmə korreksiyası ilə işləyir, background/resume-dan sonra düzgün qalan vaxtı göstərir və `00:00`-da input-u kilidləyir (`grace = 3s` yalnız şəbəkə buferidir).
9. `Transform.scale(1.1)` altında `360×690` (`327.3×627.3` məntiqi) ekranda `PAIR_MATCH` 5 sətir scroll-suz sığır, bütün touch target-lər `>= 48×48` logical px-dir və `disableAnimations` tam dəstəklənir.
10. Bütün audio/haptik/Lottie hadisələri §5 xəritəsi ilə işləyir; çatışmayan 4 `.wav` səs hazır olana qədər graceful fallback istifadə olunur və desktop/test mühitində xəta atılmır.
11. `MockGamesRepository` offline rejimdə bütün limitləri (`dailyXpAttemptCap = 5`, `dailyPracticeXpCap = 3`) və `XP_BOOST` (`PRACTICE_HUB`-a tətbiq olunmur) qaydalarını düzgün simulyasiya edir.
12. `dart analyze` sıfır xəta verir və §10-dakı bütün testlər uğurla keçir.
