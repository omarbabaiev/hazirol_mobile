# HazırOl • Duolingo Tipli Profil — Backend & Admin Panel Texniki Sənədi

29 dekabr 2026 · API prefiksi: `/api/v1` · Saat qurşağı: `Asia/Baku` (UTC+4)

Bu sənəd HazırOl-un Profil ekranını Duolingo-nun aktual profil modelinə çatdırmaq üçün **Backend** və **Admin Panel** tərəfində edilməli dəyişiklikləri əhatə edir. Mövcud profil təməli (`GET /users/me`, `GET /gamification/profile`, dostlar, şəxsi rekordlar, medallar) saxlanılır; bura yalnız çatışmayan Duolingo funksiyaları və liqa uyğunlaşdırması əlavə olunur.

---

## 1. Həftəlik Liqa Sinxronizasiyası (`GET /gamification/profile`)

Mobil tətbiq artıq köhnə `totalXp`-dən liqa hesablamağı dayandırıb (`ProfileScreen` birbaşa serverdən gələn həftəlik liqa dərəcəsini oxuyur, yoxdursa `BRONZE` göstərir).

### Tələb olunan cavab sahələri
```json
{
  "userId": "uuid",
  "totalXp": 1450,
  "currentStreak": 12,
  "longestStreak": 28,
  "rankTier": "GOLD",
  "rankLabel": "Qızıl liqası",
  "top3Finishes": 4
}
```
- `rankTier` (`BRONZE | SILVER | GOLD | EMERALD | DIAMOND | RUBY | SAPPHIRE | AMETHYST | OBSIDIAN | IZI`): İstifadəçinin aktiv həftəlik koqort liqası (bax: [duolingo-liderler-backend-spec.md](duolingo-liderler-backend-spec.md)).
- `nextThreshold` sahəsi artıq liqa yüksəlişi üçün istifadə olunmur (geriyə uyğunluq üçün `null` qaytarıla bilər).
- `top3Finishes`: İstifadəçinin həftəlik liqalarda ilk 3-lükdə bitirdiyi həftələrin sayı (profil statistikası üçün).

---

## 2. Ortaq Seriya (Friend Streaks + Nudge)

Duolingo məlumatına görə ən azı 1 ortaq seriyası olan istifadəçilər gündəlik məşqi tamamlamağa [22% daha meyillidir](https://blog.duolingo.com/friend-streak/).

### Qaydalar
- Eyni anda maksimum **5 aktiv ortaq seriya** (admin paneldən tənzimlənə bilər).
- Yalnız **qarşılıqlı izləyən** (mutual follow) istifadəçilər bir-birinə dəvət göndərə bilər.
- Hər iki tərəf həmin gün (`Asia/Baku` 00:00–23:59) ən azı 1 məşq tamamladıqda ortaq seriya `+1` artır.
- Tərəflərdən biri həmin gün məşq etməyibsə, digər tərəf gündə **1 dəfə "Dürtmə" (Nudge)** push bildirişi göndərə bilər.
- Hər hansı tərəf günü buraxarsa (və aktiv seriya dondurucusu yoxdursa), ortaq seriya sıfırlanır.

### Verilənlər bazası (`friend_streaks`)
| Sütun | Tip | İzah |
|---|---|---|
| `id` | `UUID PK` | Unikal ID |
| `user_a_id` | `UUID NOT NULL` | Kiçik UUID (`user_a_id < user_b_id` — dublikatın qarşısını alır) |
| `user_b_id` | `UUID NOT NULL` | Böyük UUID |
| `status` | `VARCHAR(16)` | `PENDING`, `ACTIVE`, `ENDED` |
| `invited_by` | `UUID NOT NULL` | Dəvəti göndərən |
| `current_streak` | `INT DEFAULT 0` | Aktiv ortaq gün sayı |
| `longest_streak` | `INT DEFAULT 0` | Maksimum ortaq seriya |
| `last_completed_date` | `DATE` | Hər iki tərəfin tamamladığı son `Asia/Baku` tarixi |
| `user_a_done_date` | `DATE` | A-nın son məşq tarixi |
| `user_b_done_date` | `DATE` | B-nin son məşq tarixi |
| `last_nudge_at` | `TIMESTAMPTZ` | Son dürtmə vaxtı (spam qoruması) |

**İndeks:** `UNIQUE (user_a_id, user_b_id)`, `INDEX (user_a_id, status)`, `INDEX (user_b_id, status)`.

### API Endpoint-ləri
| Metod | Yol | İzah |
|---|---|---|
| `GET` | `/social/friend-streaks` | Aktiv ortaq seriyalar + gözləyən dəvətlər + günün tamamlanma statusu (`meDoneToday`, `friendDoneToday`, `canNudge`) |
| `POST` | `/social/friend-streaks/invite` | `{ "targetUserId": "uuid" }` — qarşılıqlı dostluq və max 5 limiti yoxlanılır |
| `POST` | `/social/friend-streaks/{id}/respond` | `{ "accept": true | false }` |
| `POST` | `/social/friend-streaks/{id}/nudge` | Gündə 1 dəfə limitlə push bildiriş göndərir (`429` təkrar cəhddə) |
| `DELETE` | `/social/friend-streaks/{id}` | Ortaq seriyanı sonlandırır |

### Performans (Backende yük düşməməsi üçün)
- Məşq bitəndə (`attempt_completed` event-i) yalnız həmin istifadəçinin maksimum 5 `ACTIVE` sətiri yenilənir (`O(1)` — ən çox 5 sətir).
- Gecəyarısı (`Asia/Baku` 00:05) tək batch SQL sorğusu `last_completed_date < yesterday` olan aktiv seriyaları sıfırlayır.

---

## 3. Aylıq Çağırış Nişanları (Monthly Challenge Badges)

Duolingo 2025-ci ildən [Aylıq Çağırış Nişanlarını](https://duolingo.fandom.com/wiki/Challenges) ayrıca tabdan çıxarıb birbaşa **Profil** ekranına (kolleksiya rəfi kimi) köçürüb.

### Qaydalar
- Hər təqvim ayı (`YYYY-MM`, `Asia/Baku`) üçün 1 aylıq nişan olur (məs: *"Yanvar Çağırışı"*, *"Fevral Çağırışı"*).
- İstifadəçi ay ərzində gündəlik tapşırıqları / məşq xallarını toplayaraq hədəfə çatdıqda (məs: **30 tapşırıq xalı**) nişan kiliddən açılır və profildə daimi kolleksiyada qalır.
- Gündəlik tapşırıq 1 xal, həftəlik dost tapşırığı 5 xal verə bilər (admin paneldən tənzimlənir).

### Verilənlər bazası
1. **`monthly_challenges`**: `id`, `year_month` (`UNIQUE`, məs. `2027-01`), `title`, `description`, `icon_key` (istəyə bağlı lokal fallback), `image_url` (CDN URL — SVG/PNG/WebP), `accent_color`, `target_points` (defolt `30`), `reward_diamonds` (defolt `50`), `is_active`.
2. **`user_monthly_badges`**: `user_id`, `challenge_id`, `progress_points`, `unlocked_at`, `reward_claimed` — `PRIMARY KEY (user_id, challenge_id)`.

### API Endpoint-ləri
| Metod | Yol | İzah |
|---|---|---|
| `GET` | `/gamification/monthly-badges` | Cari ayın gedişatı (`progressPoints`, `targetPoints`, `imageUrl`, `iconKey`) + qazanılmış bütün aylıq nişanların siyahısı |
| `POST` | `/gamification/monthly-badges/{challengeId}/claim` | Kilidi açılmış nişanın almaz mükafatını idempotent şəkildə götürmək |

---

## 4. Server Əsaslı Nailiyyət Kataloqu və Görsel Strategiyası (`GET /gamification/achievements`)

Hazırda [profil-backend-2026-12-29.md](profil-backend-2026-12-29.md) sənədində qeyd olunduğu kimi, mobil tətbiq nailiyyətləri lokal kataloqdan qurur. Server əsaslı pilləli kataloqa keçid üçün:

```json
{
  "unlockedCount": 6,
  "totalCount": 14,
  "items": [
    {
      "code": "STREAK_MASTER",
      "title": "Seriya ustası",
      "iconKey": "ach_streak",
      "imageUrl": null,
      "currentTier": 2,
      "maxTier": 5,
      "currentValue": 14,
      "nextTierTarget": 30,
      "rewardDiamonds": 25,
      "unlockedAt": "2026-12-15T10:20:00Z"
    }
  ]
}
```
- `code` dəyişməz açar olur; yeni nailiyyət və ya pillə həddi mobil yenilənmədən admin paneldən dəyişdirilə bilər.
- **Hibrid görsel qaydası (`iconKey` + `imageUrl` fallback):**
  - **Əsas nailiyyətlər və şəxsi rekordlar (lokal):** Mobil tətbiqdəki 47 əsas SVG (`assets/icons/achievements/`) cəmi ~65 KB-dır, oflayn açılır və light/dark temaya dinamik uyğunlaşır. Bunlar üçün backend yalnız `iconKey` qaytarır (`imageUrl: null`).
  - **Aylıq nişanlar və sonradan əlavə olunan yeni nailiyyətlər (CDN):** App Store / Play Store yeniləməsi gözləmədən yeni dizayn əlavə etmək üçün backend CDN `imageUrl` (SVG/PNG/WebP, `Cache-Control: public, max-age=31536000, immutable`) qaytarır. Mobil tətbiq əvvəl `iconKey` lokalda varmı yoxlayır, yoxdursa `imageUrl`-i yükləyib cihazda keşləyir.
- Cavab Redis-də `user:{id}:achievements` açarı ilə **5 dəqiqə** keşlənir və yalnız nailiyyət yenilənəndə invalidasiya olunur.

---

## 5. Profildaxili Dostlar Sıralaması (Friends Ranking)

Duolingo profilində dostlar arasında ayrıca XP sıralaması var ([Friends ranking](https://duolingo.fandom.com/wiki/Friends_ranking)).
- **Endpoint:** `GET /social/friends/ranking?period=WEEKLY|ALL_TIME&limit=20`
- Yalnız istifadəçinin izlədiyi şəxslər + özü qaytarılır (maksimum 50 nəfər, 2 dəqiqəlik Redis keşi ilə).
- Hər sətirdə: `userId`, `displayName`, `username`, `avatar`, `photoFileId`, `rankTier`, `xp`, `position`.

---

## 6. Admin Panel İdarəetməsi

Admin paneldə **"Profil & Oyunlaşdırma"** bölməsi altında aşağıdakı idarəetmələr əlavə olunmalıdır:

| Bölmə | İdarə olunan parametrlər |
|---|---|
| **Aylıq Nişanlar** | Yeni ay üçün nişan yaratmaq/redaktə etmək (`year_month`, ad, CDN görsel yükləməsi `imageUrl` + fallback `iconKey`, rəng, hədəf xal, almaz mükafatı), aktiv/deaktiv etmək, qazanan istifadəçi sayını görmək |
| **Ortaq Seriya Ayarları** | Feature flag (`enabled`), maksimum aktiv dost seriyası limiti (defolt `5`), gündəlik dürtmə limiti (defolt `1`), push şablon mətni |
| **Nailiyyət Kataloqu** | Nailiyyət pillələrinin hədlərini (`targets[]`), almaz mükafatlarını, `iconKey` / yeni nailiyyətlər üçün CDN `imageUrl` görselini və görünürlüğünü redaktə etmək |
| **İstifadəçi Profili (Dəstək)** | İstifadəçinin `rankTier`, `top3Finishes`, aktiv ortaq seriyalarını və aylıq nişan proqresini görmək; texniki xəta halında audit loqu ilə əl ilə nişan/seriya bərpası etmək |

### Admin API-ləri (`/api/v1/admin/...`)
- `GET/POST/PUT /admin/gamification/monthly-challenges` — Aylıq nişanların CRUD idarəsi
- `GET/PUT /admin/gamification/achievements/{code}` — Nailiyyət pillə hədləri və mükafatları
- `GET/PUT /admin/social/friend-streaks/config` — Ortaq seriya limitləri və feature flag
- `GET /admin/users/{userId}/gamification-audit` — İstifadəçinin liqa, nişan və ortaq seriya vəziyyəti
