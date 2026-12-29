# HazırOl • Başqa İstifadəçi Profili (Public Profile) — Backend & Admin Panel Texniki Sənədi

29 dekabr 2026 · API prefiksi: `/api/v1` · Saat qurşağı: `Asia/Baku` (UTC+4)

Bu sənəd HazırOl-da başqa istifadəçinin ikonuna (Liderlər cədvəli, Lent, Bildirişlər, Dost axtarışı) kliklədikdə açılan **İctimai Profil (`_PublicProfileScreen`)** ekranını Duolingo standartına çatdırmaq üçün **Backend** və **Admin Panel** tərəfində edilməli dəyişiklikləri əhatə edir.

Mövcud `GET /api/v1/gamification/users/{userId}/public` endpoint-i (`PublicProfileView`) artıq `username`, `registeredAt`, `avatar`, `photoFileId`, `rankTier`, `rankLabel`, `totalXp`, `currentStreak`, `longestStreak`, `followerCount`, `followingCount`, `isFollowing`, `stats`, `achievements` və `medals` sahələrini qaytarır. Bu sənəd yalnız **çatışmayan** backend sahələrini, server səviyyəli moderasiya axınlarını və admin panel idarəetməsini müəyyən edir.

Əlaqəli sənədlər:
- [duolingo-profil-backend-admin-spec.md](duolingo-profil-backend-admin-spec.md) (nailiyyət kataloqu, aylıq nişanlar, ortaq seriya)
- [duolingo-liderler-backend-spec.md](duolingo-liderler-backend-spec.md) (həftəlik liqa dərəcələri)

## 1. İctimai Profil Cavabının Genişləndirilməsi (`GET /gamification/users/{userId}/public`)

Mövcud `PublicProfileView` sxeminə aşağıdakı yeni sahələr əlavə olunmalıdır (geriyə uyğunluq qorunur):

```json
{
  "userId": "uuid",
  "username": "kamila94",
  "displayName": "Kamila Ahmetova",
  "registeredAt": "2026-01-12T10:00:00Z",
  "isFollowing": false,
  "followsMe": true,
  "isBlocked": false,
  "profileVisibility": "PUBLIC",
  "sharePath": "/u/kamila94",
  "activeTracks": [
    {
      "trackId": "uuid",
      "code": "MAGISTRATURA",
      "name": "Magistratura",
      "iconKey": "graduation",
      "accentKey": "general",
      "isActive": true,
      "readinessScore": 74
    }
  ],
  "weeklyProgress": {
    "timezone": "Asia/Baku",
    "days": [
      "2026-12-23",
      "2026-12-24",
      "2026-12-25",
      "2026-12-26",
      "2026-12-27",
      "2026-12-28",
      "2026-12-29"
    ],
    "target": {
      "totalXp": 168,
      "dailyXp": [38, 40, 41, 0, 15, 34, 0]
    },
    "viewer": {
      "totalXp": 80,
      "dailyXp": [60, 0, 0, 0, 5, 15, 0]
    }
  }
}
```

### Yeni sahələrin qaydaları

| Sahə | Tip | İzah |
|---|---|---|
| `followsMe` | `boolean` | Hədəf istifadəçi sorğu göndərəni izləyirmi (Liderlər cədvəlindən profil açanda "Qarşılıqlı izlə" düyməsi üçün vacibdir) |
| `isBlocked` | `boolean` | Sorğu göndərən hədəf istifadəçini bloklayıbmı |
| `profileVisibility` | `PUBLIC \| PRIVATE` | İstifadəçi gizlilik seçimi; `PRIVATE` olarsa (və baxan özü deyilsə) `weeklyProgress`, `stats`, `achievements`, `medals` boş/`null` qaytarılır |
| `sharePath` | `string \| null` | Profilin QR kodu üçün paylaşım yolu (`/u/{username}` və ya tətbiq deep-link yolu); gizli profillərdə `null` |
| `activeTracks` | `array` | İstifadəçinin qoşulduğu imtahan istiqamətləri (Duolingo-dakı kurs bayraqları + kurs xalı ekvivalenti). `readinessScore` (0–100) istiqamət üzrə ümumi hazırlıq göstəricisidir |
| `weeklyProgress` | `object \| null` | Son 7 təqvim günü (`Asia/Baku`, bu gün daxil geriyə 7 gün) üzrə **O vs Sən** gündəlik XP massivləri (`dailyXp.length == 7`). Baxan öz profilinə baxırsa və ya feature flag söndürülübsə `null` qaytarıla bilər |

### Performans və Keşləmə
- `weeklyProgress` üçün hər profil açılışında bütün `attempts` cədvəli scan olunmamalıdır.
- Gündəlik XP məbləği `user_daily_xp (user_id, activity_date, xp_total)` aqreqat cədvəlində (`PRIMARY KEY (user_id, activity_date)`) XP qazanıldıqca artırılmalıdır (`UPSERT`).
- Profil cavabının `target` hissəsi Redis-də `public_profile:{targetUserId}` açarı ilə **2–5 dəqiqə** keşlənə bilər; `viewer` hissəsi (`isFollowing`, `followsMe`, `isBlocked`, `viewer.dailyXp`) yüngül sorğu ilə birləşdirilir.

### Liderlər Cədvəli Uyğunluğu (`GET /gamification/leagues/current`)
- `entries[]` daxilindəki hər real istifadəçi üçün stabil `userId` (`UUID`) mütləq qaytarılmalıdır (artıq mövcuddur).
- Əgər gələcəkdə bot/demo sətir olarsa, `isBot: true` (və ya `publicProfileEnabled: false`) işarəsi əlavə edilməlidir ki, mobil tətbiq kliklənməni bağlasın və `404` almasın.

## 2. Server Səviyyəli İstifadəçi Bloklama (User Block)

Hazırda mobil tətbiqdə (`social_preferences.dart`) bloklama yalnız **lokal cihazda** saxlanılır və qarşı tərəfin sənin profilini görməsinə mane olmur. Duolingo modelinə uyğun olaraq bloklama serverdə saxlanmalıdır.

### Verilənlər bazası (`user_blocks`)

| Sütun | Tip | İzah |
|---|---|---|
| `blocker_id` | `UUID NOT NULL` | Bloklayan istifadəçi |
| `blocked_id` | `UUID NOT NULL` | Bloklanan istifadəçi |
| `created_at` | `TIMESTAMPTZ NOT NULL` | Bloklanma vaxtı |

**Constraint & İndeks:** `PRIMARY KEY (blocker_id, blocked_id)`, `CHECK (blocker_id <> blocked_id)`, `INDEX (blocked_id)`.

### API Endpoint-ləri

| Metod | Yol | İzah |
|---|---|---|
| `POST` | `/social/users/{userId}/block` | İstifadəçini bloklayır (idempotent). Avtomatik olaraq hər iki istiqamətdə `follow` əlaqəsini silir və aktiv ortaq seriyanı (`friend_streaks`) `ENDED` edir |
| `DELETE` | `/social/users/{userId}/block` | Bloku açır (idempotent) |
| `GET` | `/social/blocks` | Bloklanmış istifadəçilərin siyahısı (`userId`, `displayName`, `username`, `avatar`, `blockedAt`) — cihazlararası sinxronizasiya üçün |

### Bloklamanın Sistem Təsiri
- **İctimai profil:** Əgər `target` `viewer`-i bloklayıbsa, `GET /gamification/users/{targetId}/public` sorğusu `404 Not Found` (məxfilik üçün bloklandığını ifşa etmədən) qaytarır.
- **Follow:** Hər iki istiqamətdə `POST /social/users/{userId}/follow` sorğusu `403 Forbidden` qaytarır.
- **Lent, Hekayə, Axtarış, Tövsiyələr:** Blok əlaqəsi olan istifadəçilər bir-birinin lentində, hekayəsində, dost tövsiyələrində və axtarış nəticələrində görünmür.
- **Liderlər cədvəli:** Koqort ədaləti qorunmaqla, bloklanmış şəxsin sətiri UI-da gizlədilə və ya kliklənməz edilə bilər.

## 3. Strukturlaşdırılmış İstifadəçi Şikayəti (User Reports)

Hazırda `social_controls.dart` şikayətləri ümumi `POST /support/messages` dəstək qutusuna adi mətn kimi göndərir. Bu yanaşma spam qoruması, şikayət statistikası və sürətli moderasiya üçün yetərli deyil.

### Verilənlər bazası (`user_reports`)

| Sütun | Tip | İzah |
|---|---|---|
| `id` | `UUID PK` | Şikayət ID |
| `reporter_id` | `UUID NOT NULL` | Şikayət edən |
| `target_user_id` | `UUID NOT NULL` | Şikayət olunan istifadəçi |
| `target_post_id` | `UUID NULL` | Şikayət konkret lent paylaşımından gəlibsə |
| `source` | `VARCHAR(24)` | `PUBLIC_PROFILE`, `FEED_POST`, `LEADERBOARD` |
| `reason_code` | `VARCHAR(32)` | `SPAM`, `HARASSMENT`, `INAPPROPRIATE_PROFILE`, `CHEATING`, `FAKE_ACCOUNT`, `OTHER` |
| `note` | `TEXT NULL` | İstəyə bağlı qısa izah (max 500 simvol) |
| `status` | `VARCHAR(24)` | `OPEN`, `IN_REVIEW`, `ACTION_TAKEN`, `DISMISSED` |
| `resolution_action` | `VARCHAR(32) NULL` | `NONE`, `RESET_IDENTITY`, `HIDE_POST`, `SOCIAL_RESTRICT`, `BAN_USER` |
| `reviewed_by` | `UUID NULL` | Baxan admin ID |
| `reviewed_at` | `TIMESTAMPTZ NULL` | Baxılma vaxtı |
| `resolution_note` | `TEXT NULL` | Admin qeydi |
| `created_at` | `TIMESTAMPTZ NOT NULL` | Yaranma vaxtı |

**İndekslər:** `INDEX (status, created_at DESC)`, `INDEX (target_user_id, created_at DESC)`, `INDEX (reporter_id, target_user_id, created_at DESC)`.

### API Endpoint-i
- **`POST /social/users/{userId}/report`**
  ```json
  {
    "reasonCode": "INAPPROPRIATE_PROFILE",
    "source": "PUBLIC_PROFILE",
    "targetPostId": null,
    "note": "Uyğunsuz istifadəçi adı"
  }
  ```
- **Qaydalar:**
  - Özünü şikayət etmək qadağandır (`400 Bad Request`).
  - Eyni `reporter_id` eyni `target_user_id`-ni 24 saat ərzində təkrar şikayət edə bilməz (`409 Conflict` — *"Bu profil barədə şikayətin artıq qeydə alınıb"*).
  - Son 24 saatda fərqli istifadəçilərdən gələn şikayət sayı admin paneldə təyin olunan həddi (məs. `5`) keçərsə, şikayət qrupu avtomatik **Yüksək Prioritet (`HIGH`)** kimi işarələnir.

## 4. Admin Panel İdarəetməsi — Nələr İdarə Olunmalıdır?

Mövcud admin paneldə istifadəçi bloklama (`/admin/users/{userId}/block`), post gizlətmə (`/admin/social/posts/{postId}/hidden`), nailiyyət/medal qaydaları (`/admin/gamification/rules/...`) və anti-cheat (`/admin/anti-cheat/...`) artıq var. Başqa istifadəçi profili və sosial təhlükəsizlik üçün əlavə olaraq **3 konkret idarəetmə bloku** lazımdır:

### A. Sosial Moderasiya → İstifadəçi Şikayətləri Növbəsi (Ən vacib)
Şikayətlər ümumi `support/messages` bölməsinə qarışmamalıdır. Ayrı moderasiya siyahısı olmalıdır:
- **Filtrlər:** `status` (`OPEN`, `IN_REVIEW`, `ACTION_TAKEN`, `DISMISSED`), `reasonCode`, `prioritet` (çox şikayət alanlar yuxarıda), tarix aralığı.
- **Şikayət detal kartı:** Hədəf istifadəçinin profil önizləməsi (ad, `@username`, avatar/foto, qeydiyyat tarixi, ümumi şikayət sayı, onu neçə nəfərin blokladığı) + şikayət edənin səbəbi və qeydi.
- **Bir kliklə moderasiya tədbirləri (hamısı `/admin/audit` loquna yazılır):**
  1. **Rədd et (`DISMISS`)** — qayda pozuntusu yoxdur.
  2. **Ad / İstifadəçi adı / Profil fotosunu sıfırla (`RESET_IDENTITY`)** — təhqiramiz ad və ya foto aşkarlandıqda istifadəçinin adını neytral dəyərə qaytarır, fotosunu silir və istifadəçiyə bildiriş göndərir.
  3. **Sosial məhdudiyyət (`SOCIAL_RESTRICT`)** — istifadəçi dərs oxumağa davam edə bilər, amma profili ictimai axtarışda/lentdə gizlədilir.
  4. **Hesabı blokla (`BAN_USER`)** — mövcud `POST /admin/users/{userId}/block` axınını işə salır.

### B. İstifadəçi Detal Kartı (`/admin/users/{userId}`) Əlavələri
- **Sosial Təhlükəsizlik xülasəsi:** Alınmış açıq/ümumi şikayət sayı, neçə istifadəçi tərəfindən bloklandığı (spam/təqib siqnalı), izləyici/izlədikləri sayı.
- **Profil kimliyini sıfırlama düyməsi:** Ad, `@username` və ya yüklənmiş profil şəklini təcili sıfırlamaq imkanı.

### C. İctimai Profil Konfiqurasiyası (Feature Flags & Limitlər)
Admin paneldə **"Sosial & Profil Ayarları"** bölməsində idarə olunan parametrlər:

| Parametr | Defolt | İzah |
|---|---|---|
| `publicProfileEnabled` | `true` | Başqa istifadəçi profillərinin açılmasını idarə edən əsas bayraq |
| `weeklyComparisonChartEnabled` | `true` | 7 günlük **O vs Sən** XP müqayisə qrafikini göstər/gizlət |
| `publicProfileQrEnabled` | `true` | Başqa istifadəçinin profilində QR kod paylaşım düyməsini aç/bağla |
| `autoEscalateReportThreshold` | `5` | 24 saatda neçə fərqli şikayət gəldikdə profilin yüksək prioritetə qaldırılması |
| `reportCooldownHours` | `24` | Eyni istifadəçinin eyni profilə təkrar şikayət fasiləsi |

### Yeni Admin API Endpoint-ləri

| Metod | Yol | İzah |
|---|---|---|
| `GET` | `/admin/social/reports` | Şikayətlər növbəsi (`status`, `reasonCode`, `targetUserId`, `priority`, `page`, `size`) |
| `PUT` | `/admin/social/reports/{reportId}` | Şikayəti bağlamaq və ya tədbir seçmək (`status`, `resolutionAction`, `resolutionNote`) |
| `POST` | `/admin/users/{userId}/reset-public-identity` | Uyğunsuz `displayName`, `username` və ya `photoFileId` sahələrini sıfırlamaq |
| `GET` | `/admin/social/public-profile-config` | İctimai profil feature flag və moderasiya limitlərini oxumaq |
| `PUT` | `/admin/social/public-profile-config` | İctimai profil parametrlərini yeniləmək |

## 5. İcra Ardıcıllığı (Tövsiyə olunan Mərhələlər)

1. **Mərhələ 1 (Profil tamamlanması):** `PublicProfileView`-ə `followsMe`, `activeTracks`, `weeklyProgress` (7 günlük XP aqreqatı) və `sharePath` əlavə etmək.
2. **Mərhələ 2 (Real Bloklama & Şikayət):** `user_blocks` və `user_reports` cədvəllərini və `/social/users/{userId}/block|report` endpoint-lərini açmaq.
3. **Mərhələ 3 (Admin Moderasiya):** Admin paneldə **İstifadəçi Şikayətləri** növbəsi, **Kimlik sıfırlama** və **İctimai Profil Ayarları** ekranlarını qoşmaq.
