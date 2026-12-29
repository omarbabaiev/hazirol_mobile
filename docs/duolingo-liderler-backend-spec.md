# HazırOl · Duolingo Tipli Liderlər Cədvəli (Backend Texniki Sənədi)

**Tarix:** 29 dekabr 2026  
**Status:** Tətbiqə hazır (Mobil tətbiq bu sənədə uyğun yenilənib)  
**API Prefiksi:** `/api/v1`  
**Vaxt qurşağı:** Bakı vaxtı (`Asia/Baku`, `UTC+4`)

---

## 1. Məqsəd və Köhnə Sistemin Tam Ləğvi

Bu sənəd HazırOl tətbiqindəki liderlər cədvəli (Leaderboard) sisteminin **tamamilə Duolingo modelinə** keçirilməsini müəyyən edir.

### Silinməli / Ləğv edilməli köhnə məntiq
1. **Ümumi XP (`totalXp`) əsaslı liqa hesablanması silinir.** İstifadəçinin liqası artıq ümumi XP hədlərindən (0, 250, 500...) asılı olmamalıdır. Liqa **yalnız həftəlik qrup yarışının nəticəsinə görə** (yüksəlmə / qalma / düşmə) dəyişir.
2. **Aşağıdakı köhnə endpoint-lər ləğv edilir (silinir):**
   - `GET /api/v1/gamification/leaderboard/daily`
   - `GET /api/v1/gamification/leaderboard/weekly`
   - `GET /api/v1/gamification/leaderboard/monthly`
   - `GET /api/v1/gamification/leaderboard/yearly`
   - `GET /api/v1/gamification/leaderboard/all-time`
3. **`rankDivision` və `nextThreshold` sahələri silinir.** Liqa daxilində alt bölmə (məs. "Qızıl II") və növbəti liqa üçün sabit XP həddi artıq mövcud deyil.
4. **Ümumi qlobal siyahı ləğv edilir.** İstifadəçilər bütün platforma ilə yox, öz liqasındakı **maksimum 30 nəfərlik həftəlik qrup (cohort)** daxilində yarışırlar.

---

## 2. Liqalar və Zonalar (10 Pilləli Nərdivan)

HazırOl-da 10 liqa pilləsi saxlanılır. Hər yeni istifadəçi qoşulma şərtini ödədikdə **`BRONZE`** liqasından başlayır.

| Sıra | Kod (`tier`) | Adı (AZ) | Qrup ölçüsü | Yüksəlmə zonası (`promotionZoneSize`) | Düşmə zonası (`demotionZoneSize`) | Top-3 Almaz Mükafatı (1 / 2 / 3) |
| ---: | :--- | :--- | ---: | ---: | ---: | :--- |
| 1 | `BRONZE` | Bürünc | 30 | İlk 15 | 0 (düşmə yoxdur) | 20 / 15 / 10 |
| 2 | `SILVER` | Gümüş | 30 | İlk 12 | Son 5 | 30 / 20 / 15 |
| 3 | `GOLD` | Qızıl | 30 | İlk 10 | Son 5 | 40 / 30 / 20 |
| 4 | `EMERALD` | Zümrüd | 30 | İlk 7 | Son 5 | 50 / 35 / 25 |
| 5 | `DIAMOND` | Almaz | 30 | İlk 7 | Son 5 | 60 / 40 / 30 |
| 6 | `RUBY` | Yaqut | 30 | İlk 7 | Son 5 | 70 / 50 / 35 |
| 7 | `SAPPHIRE` | Safir | 30 | İlk 7 | Son 5 | 80 / 60 / 40 |
| 8 | `AMETHYST` | Ametist | 30 | İlk 7 | Son 5 | 100 / 70 / 50 |
| 9 | `OBSIDIAN` | Obsidian | 30 | İlk 5 | Son 5 | 120 / 85 / 60 |
| 10 | `IZI` | İzi | 30 | 0 (ən yüksək liqa) | Son 5 | 150 / 100 / 75 |

### Zonaların hesablanması qaydaları
- **Sıçrayış (double promotion) yoxdur:** İstifadəçi bir həftədə maksimum 1 pillə yuxarı qalxa və ya maksimum 1 pillə aşağı düşə bilər.
- **Kiçik qrup (30 nəfərdən az) qaydası:** Həftənin sonunda qrupda `N < 30` nəfər varsa, yüksəlmə və düşmə zonaları üst-üstə düşməməlidir:
  - `effectivePromotion = min(promotionZoneSize, ceil(N * (promotionZoneSize / 30)))` (əgər `promotionZoneSize > 0` və `N >= 2`, minimum `1`).
  - `effectiveDemotion = (demotionZoneSize == 0 || N <= 5) ? 0 : min(demotionZoneSize, max(0, N - effectivePromotion - 1))`.
  - Beləliklə, qrupda az iştirakçı olsa belə yüksəlmə və düşmə zonaları heç vaxt kəsişmir.
- **Hər iştirakçının zonası (`zone`):**
  - `position <= effectivePromotion` → `PROMOTION`
  - `effectiveDemotion > 0 && position > N - effectiveDemotion` → `DEMOTION`
  - Qalanlar → `SAFE`

---

## 3. Həftəlik Qruplaşdırma (Cohort Matchmaking) Məntiqi

1. **Həftə sərhədi:** Hər həftə **Bakı vaxtı (UTC+4) ilə Bazar ertəsi 00:00:00**-da başlayır və növbəti **Bazar ertəsi 00:00:00**-da bitir. Həftə identifikatoru ISO formatdadır: `weekId` (məs. `"2026-W53"`).
2. **İstiqamət (`X-Track-Id`):** Hər təhsil istiqaməti (Magistratura, Dövlət qulluğu və s.) üzrə liqa və qruplar ayrı saxlanır.
3. **Qoşulma şərti (Eligibility Gate):**
   - İstifadəçi həmin istiqamətdə minimum `requiredQuizzesForEligibility` (default: `2`) fərqli test tamamlamayıbsa, statusu `LOCKED` olur.
   - Şərti ödədiyi anda `user_league_state` yaranır (`currentTier = BRONZE`).
4. **Gecikmiş qoşulma (Join-on-First-XP):**
   - Yeni həftə başlayanda heç kim avtomatik qrupa salınmır.
   - İstifadəçi cari həftədə **ilk dəfə `>= 1 XP` qazandığı anda** (test, sınaq və ya Cütünü tap) aşağıdakı qayda ilə qrupa daxil edilir:
     - Eyni `trackId`, eyni `weekId`, eyni `tier` və eyni **aktivlik səviyyəsi (activity bucket)** üzrə açıq (`member_count < 30`, `is_locked = false`) qrup axtarılır.
     - **Aktivlik səviyyəsi (Matchmaking Bucket):** İstifadəçinin əvvəlki həftəki XP-sinə görə 3 qrupa bölünür: `LOW` (0–200 XP), `MEDIUM` (201–800 XP), `HIGH` (801+ XP). İlk həftə üçün default `LOW`.
     - Açıq qrup tapılmazsa, yeni qrup yaradılır. Qrup 30 nəfərə çatan kimi `is_full = true` olur.
   - Həftə boyu **0 XP** qazanan istifadəçi qrupa girmir (`status = NOT_JOINED`), həmin həftə nə yüksəlir, nə düşür — növbəti aktiv olduğu həftədə eyni liqadan davam edir.
5. **Yalnız cari həftənin XP-si:** Hər kəs yeni həftəyə `0 XP` ilə başlayır. Test, gündəlik tapşırıq və `PairChallenge` XP-ləri `cohort_members.weekly_xp` sahəsinə əlavə olunur.
6. **Bərabər XP (Tie-Breaker) qaydası:**
   - Sıralama qəti deterministik olmalıdır:
     1. `weekly_xp DESC`
     2. `last_xp_at ASC` (həmin xala daha tez çatan üstündür)
     3. `user_id ASC`
7. **Gizlilik / Opt-out:**
   - İstifadəçi tənzimləmələrdə reytinqi söndürərsə (`PUT /api/v1/users/me/preferences` → `{ "rankingsEnabled": false }`), `status = OPTED_OUT` qayıdır, cari qrupdan gizlədilir və həftəsonu hesablamasında iştirak etmir. Yenidən aktiv etdikdə ilk XP ilə yeni qrupa qoşulur.
8. **Bloklanmış istifadəçilər:** Server cavabında bloklanmış istifadəçilər siyahıdan çıxarılmalı və ya gizlədilməlidir.

---

## 4. Həftəsonu Yekunlaşdırma (Weekly Settlement Cron)

Hər **Bazar ertəsi 00:00 (Asia/Baku)** zamanı atomik və idempotent background job işə düşür:

1. Köhnə həftənin (`weekId`) bütün `OPEN` qruplarını `SETTLING` statusuna keçirir (bu zaman `GET /leagues/current` müvəqqəti `status: "SETTLING"` qaytara bilər).
2. Hər qrup üzrə üzvləri `weekly_xp DESC, last_xp_at ASC, user_id ASC` ilə sıralayır və `effectivePromotion` / `effectiveDemotion` hesablayır.
3. Hər üzv üçün `weekly_league_results` cədvəlinə yekun nəticə yazılır:
   - `outcome`: `PROMOTED` | `STAYED` | `DEMOTED`
   - `fromTier`, `toTier`
   - `finalPosition`, `finalXp`, `cohortMemberCount`
   - `rewardDiamonds`: 1-ci, 2-ci, 3-cü yerlər üçün cədvəldəki almaz mükafatı (digərləri `0`)
   - `podiumSnapshot`: Qrupun final Top-3 istifadəçiləri (JSON)
   - `acknowledgedAt`: `NULL` (istifadəçi tətbiqdə nəticə ekranını bağlayana qədər)
4. `user_league_state.current_tier` dəyəri `toTier` ilə yenilənir.
5. **İdempotentlik:** `UNIQUE (user_id, track_id, week_id)` constraint-i təmin edir ki, job təkrar işə düşsə belə heç kim iki dəfə yüksəlmir, düşmür və iki dəfə almaz almır.
6. **Gecikən XP qaydası:** Bazar ertəsi 00:00:00-dan sonra bitən testin XP-si **yeni həftəyə** yazılır (köhnə bağlanmış həftəyə heç vaxt əlavə olunmur).

---

## 5. Tövsiyə Olunan DB Sxemi

```sql
-- 1. İstifadəçinin aktiv liqa vəziyyəti (ümumi XP-dən müstəqil)
CREATE TABLE user_league_state (
    user_id            UUID NOT NULL,
    track_id           UUID NOT NULL,
    current_tier       VARCHAR(20) NOT NULL DEFAULT 'BRONZE',
    highest_tier       VARCHAR(20) NOT NULL DEFAULT 'BRONZE',
    last_week_xp       INT NOT NULL DEFAULT 0,
    rankings_enabled   BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, track_id)
);

-- 2. Həftəlik 30 nəfərlik qruplar (Cohorts)
CREATE TABLE league_cohorts (
    id                 UUID PRIMARY KEY,
    track_id           UUID NOT NULL,
    week_id            VARCHAR(10) NOT NULL, -- məs. '2026-W53'
    tier               VARCHAR(20) NOT NULL,
    activity_bucket    VARCHAR(10) NOT NULL, -- LOW | MEDIUM | HIGH
    starts_at          TIMESTAMPTZ NOT NULL,
    ends_at            TIMESTAMPTZ NOT NULL,
    max_members        INT NOT NULL DEFAULT 30,
    member_count       INT NOT NULL DEFAULT 0,
    status             VARCHAR(16) NOT NULL DEFAULT 'OPEN', -- OPEN | SETTLING | SETTLED
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_cohorts_matchmaking ON league_cohorts (track_id, week_id, tier, activity_bucket, status, member_count);

-- 3. Qrup üzvləri və həftəlik XP
CREATE TABLE league_cohort_members (
    cohort_id          UUID NOT NULL REFERENCES league_cohorts(id) ON DELETE CASCADE,
    user_id            UUID NOT NULL,
    track_id           UUID NOT NULL,
    week_id            VARCHAR(10) NOT NULL,
    weekly_xp          INT NOT NULL DEFAULT 0,
    last_xp_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    previous_position  INT NULL,
    best_position      INT NULL,
    joined_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (cohort_id, user_id),
    UNIQUE (user_id, track_id, week_id)
);
CREATE INDEX idx_cohort_members_rank ON league_cohort_members (cohort_id, weekly_xp DESC, last_xp_at ASC, user_id ASC);

-- 4. Həftəsonu yekun nəticələri və arxiv podiumu
CREATE TABLE weekly_league_results (
    id                  UUID PRIMARY KEY,
    user_id             UUID NOT NULL,
    track_id            UUID NOT NULL,
    week_id             VARCHAR(10) NOT NULL,
    cohort_id           UUID NOT NULL,
    from_tier           VARCHAR(20) NOT NULL,
    to_tier             VARCHAR(20) NOT NULL,
    outcome             VARCHAR(16) NOT NULL, -- PROMOTED | STAYED | DEMOTED
    final_position      INT NOT NULL,
    final_xp            INT NOT NULL,
    cohort_member_count INT NOT NULL,
    reward_diamonds     INT NOT NULL DEFAULT 0,
    podium_json         JSONB NOT NULL,
    acknowledged_at     TIMESTAMPTZ NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, track_id, week_id)
);
```

---

## 6. API Müqaviləsi (Mobil Tətbiqin Gözlədiyi Format)

Bütün sorğularda standart başlıqlar göndərilir:
- `Authorization: Bearer <accessToken>`
- `X-Track-Id: <trackUuid>`

### 6.1. Cari həftənin liqası
`GET /api/v1/gamification/leagues/current`

#### Cavab nümunəsi (`200 OK`, `status = "ACTIVE"`)
```json
{
  "weekId": "2026-W53",
  "startsAt": "2026-12-28T20:00:00Z",
  "endsAt": "2027-01-04T20:00:00Z",
  "status": "ACTIVE",
  "tier": "GOLD",
  "cohortId": "a1b2c3d4-0000-4000-8000-000000000001",
  "cohortSize": 30,
  "promotionZoneSize": 10,
  "demotionZoneSize": 5,
  "entries": [
    {
      "userId": "u-101",
      "displayName": "Aysel Məmmədova",
      "username": "aysel_m",
      "position": 1,
      "weeklyXp": 940,
      "streakDays": 14,
      "zone": "PROMOTION",
      "isMe": false,
      "photoFileId": "file-123",
      "avatar": null
    },
    {
      "userId": "u-me",
      "displayName": "Ömər Babayev",
      "username": "omar",
      "position": 8,
      "weeklyXp": 520,
      "streakDays": 5,
      "zone": "PROMOTION",
      "isMe": true,
      "photoFileId": null,
      "avatar": { "bg": "#1CB0F6" }
    }
  ],
  "me": {
    "userId": "u-me",
    "eligible": true,
    "completedDistinctQuizzes": 6,
    "requiredQuizzesForEligibility": 2,
    "tier": "GOLD",
    "position": 8,
    "previousPosition": 11,
    "bestPositionThisWeek": 8,
    "weeklyXp": 520,
    "zone": "PROMOTION",
    "streakDays": 5,
    "photoFileId": null,
    "avatar": { "bg": "#1CB0F6" }
  },
  "pendingResult": {
    "resultId": "res-2026-w52-u-me",
    "weekId": "2026-W52",
    "fromTier": "SILVER",
    "toTier": "GOLD",
    "outcome": "PROMOTED",
    "finalPosition": 4,
    "finalXp": 780,
    "cohortMemberCount": 30,
    "rewardDiamonds": 0,
    "podium": [
      { "rank": 1, "userId": "u-1", "displayName": "Aysel", "xp": 1240, "isMe": false },
      { "rank": 2, "userId": "u-2", "displayName": "Tural", "xp": 1105, "isMe": false },
      { "rank": 3, "userId": "u-3", "displayName": "Nigar", "xp": 980, "isMe": false }
    ]
  },
  "previousPodium": {
    "weekId": "2026-W52",
    "tier": "SILVER",
    "finalizedAt": "2026-12-28T20:00:00Z",
    "myPosition": 4,
    "myXp": 780,
    "top": [
      { "rank": 1, "userId": "u-1", "displayName": "Aysel", "xp": 1240, "isMe": false },
      { "rank": 2, "userId": "u-2", "displayName": "Tural", "xp": 1105, "isMe": false },
      { "rank": 3, "userId": "u-3", "displayName": "Nigar", "xp": 980, "isMe": false }
    ]
  },
  "pairChallenge": {
    "enabled": true,
    "energyCost": 15,
    "maxXp": 1080,
    "levelXp": [60, 75, 90, 105, 120, 135, 150, 165, 180],
    "entranceAnimationEnabled": true
  }
}
```

#### Mümkün `status` dəyərləri
| `status` | Mənası | Mobil tətbiqin davranışı |
| :--- | :--- | :--- |
| `LOCKED` | İstifadəçi hələ `requiredQuizzesForEligibility` sayda test bitirməyib | Kilidli ekran + "Məşqə başla" düyməsi |
| `NOT_JOINED` | Yeni həftə başlayıb, istifadəçi hələ 1 dərs bitirib XP qazanmayıb | Cari liqa başlığı + "Bu həftənin liqasına qoşulmaq üçün 1 test tamamla" çağırışı |
| `ACTIVE` | İstifadəçi cari həftənin 30 nəfərlik qrupundadır | Tam liderlər cədvəli + Yüksəlmə / Təhlükəsiz / Düşmə zonaları |
| `SETTLING` | Bazar ertəsi 00:00 hesablaması gedir | "Həftənin nəticələri hesablanır..." ekranı + yeniləmə düyməsi |
| `OPTED_OUT` | İstifadəçi profil parametrlərində reytinqi söndürüb | "Reytinqlər gizlidir" + tənzimləmələrə keçid |

### 6.2. Həftəsonu nəticəsini təsdiqləmə (Acknowledge & Claim)
`POST /api/v1/gamification/leagues/results/{resultId}/acknowledge`

- İstifadəçi `pendingResult` ekranında "Davam et" düyməsinə basdıqda çağırılır.
- Server `acknowledged_at = NOW()` yazır və əgər `rewardDiamonds > 0` varsa (və hələ verilməyibsə) istifadəçinin almaz balansına əlavə edir (idempotent).
- **Cavab (`200 OK`):**
```json
{
  "resultId": "res-2026-w52-u-me",
  "acknowledged": true,
  "awardedDiamonds": 40,
  "newDiamondBalance": 340
}
```

### 6.3. Keçmiş həftələrin nəticələri (İstəyə bağlı / Arxiv)
`GET /api/v1/gamification/leagues/results/history?limit=10`
- İstifadəçinin son `limit` həftəlik nəticələrini (`weekly_league_results`) tarix sırası ilə qaytarır.

### 6.4. Profil və Gamification sinxronizasiyası
- `GET /api/v1/gamification/profile` cavabında `leagueTier` (`BRONZE`..`IZI`) dəyəri **birbaşa `user_league_state.current_tier`** cədvəlindən oxunmalıdır (ümumi XP-dən hesablanmamalıdır).

### 6.5. “Cütünü tap” (`PairChallenge`) mini-oyunu
Mövcud iki endpoint olduğu kimi saxlanır, lakin qazanılan XP birbaşa cari həftənin `league_cohort_members.weekly_xp` dəyərinə əlavə olunur (əgər istifadəçi `NOT_JOINED` idisə, qrupa qoşulmasını da tetikləyir):
- `POST /api/v1/gamification/pair-challenge/attempts` (`Idempotency-Key`, `expectedEnergyCost`)
- `POST /api/v1/gamification/pair-challenge/attempts/{attemptId}/levels/{level}/complete`

---

## 7. Qəbul Meyarları (Acceptance Criteria)

Backend komandası deploy etməzdən əvvəl aşağıdakı ssenariləri test etməlidir:
1. Yeni istifadəçi 2 fərqli test bitirmədən `status: LOCKED` alır; 2-ci testdən sonra `BRONZE` liqasına düşür.
2. Yeni həftədə hələ dərs etməyən istifadəçi `status: NOT_JOINED` alır; ilk 1 XP qazandıqda eyni liqadakı açıq 30 nəfərlik qrupa salınır.
3. 31-ci istifadəçi eyni liqada yeni qrup açır.
4. Bazar ertəsi 00:00 (UTC+4) settlement job-u 2 dəfə ardıcıl işləsə belə heç kim 2 dəfə yüksəlmir və 2 dəfə almaz almır.
5. `BRONZE`-da heç kim düşmür (`demotionZoneSize = 0`); `IZI`-də heç kim yuxarı qalxmır (`promotionZoneSize = 0`), son 5 `OBSIDIAN`-a düşür.
6. 5 nəfərlik kiçik qrupda yüksəlmə və düşmə zonaları üst-üstə düşmür.
7. İstifadəçi `pendingResult` təsdiqlədikdə (`acknowledge`) ikinci cihazda eyni nəticə ekranı bir daha açılmır.
8. Köhnə `/gamification/leaderboard/{daily|weekly|monthly|yearly|all-time}` endpoint-ləri tamamilə silinib.
