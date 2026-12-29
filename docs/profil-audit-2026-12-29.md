# HazırOl • Profil üzrə Duo komissiyasının rəyi

29 dekabr 2026 · Mobil tətbiq, biznes məntiqi və API müqaviləsi

**Qərar — buraxılışdan əvvəl üç kritik axını düzəltmək lazımdır.** Hesabın silinməsi və dəvət mükafatı barədə bildirişlər serverin təsdiqinə əsaslanmalıdır. Nailiyyət ekranındakı məşq düyməsi istifadəçini Fənlərə qaytarmalıdır.

## 1. Ümumi qiymət

| Meyar | Bal / 100 | Əsas müşahidə |
|---|---:|---|
| Naviqasiya | 76 | Profil ayrıca açıldıqda məşq keçidi itir |
| Öyrənmə yolu | 60 | Həftəlik nəticədən növbəti addım aydın deyil |
| Məşq | 56 | Kilidli nailiyyətdən məşqə qayıtmaq alınmır |
| Oyunlaşdırma | 80 | Nailiyyətlər aydındır, bonusun şərtləri görünmür |
| Dizayn və əlçatanlıq | 84 | Dar ekran sınağı keçdi, statistik kartların davranışı fərqlidir |
| Sosial funksiyalar | 85 | İzləmə və paylaşım var, gizlətmə müvəqqətidir |
| Məlumatın bütövlüyü | 70 | Oflayn dəyişiklik son seçimi geri qaytara bilir |
| **Sadə orta** | **73** | |

Ballar kod və sınaqlar əsasında ekspert qiymətləndirməsidir. İstifadəçi davranışı ölçülməyib. Duo sütunu müqayisə üçün dizayn meyarını göstərir.

## 2. Saxlanmalı güclü tərəflər

- Avatarın əlçatanlıq üçün təsviri, fərdiləşdirilməsi və paylaşım imkanları.
- Bakı vaxtı ilə hesablanan həftəlik nəticə və dəyişikliklərin müqayisəsi.
- İzləyənlər və izlənilənlər siyahıları, QR dəvəti və xəta zamanı yenidən cəhd.
- 🔵 İmtahan hazırlığı üçün fənn və test nəticələri profilin əsas hissəsində qalmalıdır. Təkrar cəhdləri ayrıca göstərmək bu göstəricilərin faydasını artırar.

## 3. Fərqlər cədvəli

Profil faylları üçün qısa yolların başlanğıcı `lib/features/profile/` qovluğudur.

| Sahə | HazırOl/İzi | Duolingo meyarı | Status | Sübut |
|---|---|---|---|---|
| Nailiyyət | Detal bağlanır, profil qalır | Məşqə birbaşa keçid | 🔴 | `profile_achievements.dart:199–218` |
| Nəticələr | Yeniləmə yalnız balansı sorğulayır | Bütün göstəricilər uzlaşır | 🟡 | `profile_screen.dart:154–156` |
| Həftə | Boş nəticədə istiqamət yoxdur | Növbəti məşq təklif edilir | 🟡 | `weekly_report.dart:245–265,317–328` |
| Dəvət | Bonus şərtsiz görünür | Şərt və nəticə aydındır | 🔴 | `profile_invite.dart:163–186`, `lib/app/hazirol_app.dart:114–120` |
| Sosial | Gizlətmə yaddaşda qalır | İstifadəçinin seçimi qorunur | 🟢 | `profile_friends.dart:175–201,349–351` |
| İmtahan | Test statistikası var | Təlim irəliləyişi görünür | 🔵 | `profile_screen.dart:103–110,258,278` |

## 4. Hadisələrin gedişatı

### Təcrid olunmuş sınaqlarda təkrarlanan dörd xəta

Sübutlar [əlavə audit sınaqlarındadır](../test/profile_audit_test.dart). HTTP cavabları lokaldır.

| Addımlar | Faktiki nəticə | Qəbul meyarı | Sətir |
|---|---|---|---:|
| Hesabı sil → DELETE 200 və boş JSON obyekti | Tətbiq silinməni uğurlu sayır və sessiyanı təmizləyir | Yalnız açıq təsdiqlə uğur göstərilsin. Natamam cavabda status yoxlanılsın | 21 |
| Seriyanı söndür → şəbəkə xətası → aktivləşdir → uğurlu cavab → növbəni göndər | Sorğuların ardıcıllığı false, true, false olur | Serverə son göndərilən seçim true qalsın | 46 |
| Profil redaktəsi → abc!123 → formanı yoxla | Forma nida işarəsini qəbul edir | Sənədləşdirilmiş simvol dəsti tətbiq edilsin | 62 |
| Profili ayrıca aç → profil kontekstindən kilidli nailiyyət detalını göstər → Məşqə başla | Detal bağlanır, Fənlər görünmür | Profil bağlansın və Fənlər açılsın | 74 |

Beşinci sınaqda 320 × 568 ölçüdə, tünd mövzuda və ikiqat mətn miqyasında əsas profil ekranı xəta vermədi. Məşq sınağı detalı birbaşa açır. Hər iki nailiyyət siyahısından tam keçid cihazda ayrıca yoxlanmalıdır.

### Kod və API müqaviləsindən görünən risklər

- Dəvət kodu → tətbiq sorğusu → PENDING və ya EXPIRED → mükafat verildiyi deyilir. Faktiki ödəniş yoxlanmayıb.
- Profil → aşağı çək → balans sorğusu gedir → digər statistikalar köhnə qala bilər.
- Ayarlar → bütün bildirişləri söndür → təkliflər ayrıca qalır → istifadəçi gözləmədiyi bildiriş ala bilər.
- Həftəlik hesabat → məlumat yüklənmir → təkrar yükləmə yolu çatışmır. Uğurlu, boş cavab üçün də ayrıca məşq keçidi lazımdır.

### Backend uyğunluğu

[Canlı OpenAPI](https://api.hazirol.az/v3/api-docs) HTTP 200 qaytardı. Canlı sənəddə 233, lokal `api-docs.json` faylında 205 yol var. Müqayisə edilən yeddi sxem eynidir — AvatarConfig, UpdateUserRequest, MyProfileView, ProfileView, PublicProfileView, PreferencesRequest və PreferenceRequest.

Profilin oxunması və silinməsi (`GET/DELETE /api/v1/users/me`), redaktə (`PUT /api/v1/users/update`), istifadəçi və bildiriş seçimlərinin oxunması/yazılması, avatar PNG və konfiqurasiya formatları müqavilə səviyyəsində uyğun görünür. Təkrar yoxlamada dəqiqləşdirildi ki, `/api/v1/billing/referral/apply` hər iki sənəddə var idi. Lokal ReferralApplicationView sxemində status sahəsi çatışmırdı. Lokal müqaviləni yeniləyib statuslar üzrə avtomatik yoxlama əlavə etmək lazımdır.

Canlı serverdə autentifikasiyalı əməliyyat, real hesab silinməsi, ödəniş və fiziki cihaz sınağı aparılmayıb. Serverin faktiki davranışını təsdiqləmək üçün test hesabı ilə dəyişiklikdən sonra yenidən oxuma, hesab dəyişmə və iki cihazda sinxronlaşma ssenariləri qalır.

## 5. Düzəlişlərin ardıcıllığı

### 🔴 P0 — buraxılışdan əvvəl

1. **Hesabın silinməsi.** `lib/data/api/api_auth_repository.dart:1109–1126,1906–1923`, `settings/profile_settings.dart:95–117`. Silinmə üçün `deleted == true` tələb et. Gecikmiş cavab yeni sessiyanı bağlamasın. Aktiv abunə barədə təsdiqdən əvvəl xəbərdarlıq et, uyğun platforma və yoxlanılmış `manageUrl` istifadə et. Çıxış zamanı itə bilən bildirişi giriş ekranında da göstər. Təsdiqdən sonra köhnə hesabın avatar, sosial və məşq seçimlərinin təmizlənməsini yoxla — `avatar/avatar_style.dart:167`, `lib/data/api/social_preferences.dart:32,58–70`, `lib/data/models/study_preferences.dart:33`.
2. **Dəvət bonusu.** `lib/app/hazirol_app.dart:114–120`. Yalnız REWARDED üçün təsdiqlənmiş məbləği göstər. Standart 50 almazı çıxar. PENDING üçün gözləmə, EXPIRED üçün müddətin bitməsi, REJECTED üçün məlum səbəb və ya ümumi imtina mətni göstər. Boş və naməlum cavabda uğur göstərmə. Hər statusu ayrıca sına.
3. **Məşqə keçid.** `lib/features/subjects/widgets/subjects_path_widgets.dart:381–395` → `profile_achievements.dart:199–218` → `lib/features/achievements/widgets/achievement_detail_sheet.dart:26–31,105–106`. Ayrı açılan profilə naviqasiya funksiyasını ötür. Detalı və profili bağlayıb Fənləri seç. Qısa və tam nailiyyət siyahılarından keçidi sına.

### 🟡 P1 — məlumatların düzgünlüyü və əsas funksiyalar

| Sahə və sübut | Dəyişiklik |
|---|---|
| Oflayn seçimlər · `lib/data/models/study_preferences.dart:43–57,98–128,149–156` | Hər hesab və seçim üzrə son versiyanı saxla. Təsdiq gələndə yalnız həmin versiyanı növbədən sil. |
| Bildirişlər · `settings/notification_settings.dart:36–50,65–91,143–175`, `lib/core/network/push_notifications.dart:149–178,346–367` | Ümumi açar study, streak və offers sahələrini idarə etsin. Təkliflərə ayrıca seçim ver. Xatırlatma vaxtını hesab üzrə saxla, serverlə reminderTime formatını HH:mm kimi razılaşdır. |
| Profil forması · `settings/profile_settings.dart:179–191,269–272` | Ad və soyad üçün mobil hədd 2–50, API hədləri 1–60 və 0–60-dır. İstifadəçi adı təsvirində 3–30 latın hərfi, rəqəm, nöqtə və alt xətt göstərilir, sxemdə 0–60 var. Backend komandası vahid qaydanı sxemdə təsdiqləsin, mobil forma sərhədləri eyni yoxlasın. |
| Profil yeniləməsi · `profile_screen.dart:154–156`, `profile_achievements.dart:100–112,151–169` | Balansla birlikdə profil, XP, tarixçə və sosial sayları yenilə. fetchAchievements nəticəsini ekranda istifadə et, medal xətasını göstər və yenidən cəhd ver. |
| Statistika · `lib/data/api/api_progress_repository.dart:691–710,728–765`, `profile_screen.dart:103–110,258,278` | 10 × 100 həddindən köhnə tarixçə və quizId olmayan qeydlər sayları təhrif edə bilər. Serverdən totalAttempts, distinctQuizCount və repeatCount yekunlarını istə. Lokal League.forXp ilə rankLabel uyğunluğunu yoxla. |
| Dəvət ekranı · `profile_invite.dart:82–89,163–186`, `lib/data/api/api_extras_repository.dart:5–36` | QR ekranından şəxsi balansı çıxar. requiredTests, rewardsRemaining, dəvət edilənlərin və bonus qazandıranların sayını göstər. Linkin açılmasını balans sorğusundan ayır. |
| Həftəlik hesabat · `weekly_report.dart:42–45,63–76,245–265,317–328` | Xətada yenidən cəhd, boş həftədə ilk məşq, hesabatın sonunda növbəti məşq düyməsi əlavə et. |
| Şifrə və ixrac · `settings/profile_settings.dart:72–89,292–296` | Bərpa, şifrə təyini və dəyişdirməni ayır. Mövcud change-password və set-password əməliyyatlarını uyğun hesab növünə bağla. İxracın yalnız profil, test xülasəsi və balansı əhatə etdiyini bildir, paylaşmadan əvvəl məxfilik xəbərdarlığı göstər. |

### 🟢 P2 — rahatlıq

- `profile_screen.dart:251–313` — almaz kimi seriya, liqa və test göstəricilərini də uyğun detallara bağla. Toxunma sahəsi ən azı 48 × 48 məntiqi piksel olsun. Sosial təklifləri həftəlik nəticədən aşağı yerləşdir.
- `profile_friends.dart:175–201,349–351` — gizlədilən təklifləri hesab üzrə saxla. Ad və avatardan açıq profilə keçid ver, eyni adlı istifadəçilər üçün @istifadəçi adını göstər.

## Təkrar yoxlama

Flutter 3.44.0 ilə seçilmiş 15 faylda **232/232** sınaq keçdi. Əlavə audit faylında **1/5** keçdi. İlkin audit zamanı bu fayl standart test qovluğundan kənarda idi. Düzəlişlərdən sonra əsas dəstə köçürüldü. Profil analizində `animated_avatar.dart:41` üçün köhnəlmiş TickerMode.of istifadəsi barədə bir məlumat qeydi var.

```sh
flutter test --no-pub -r expanded test/{profile_screen,profile_social,settings_flow,animated_avatar,avatar_editor,achievement_detail,achievements_system,weekly_changes,weekly_report,api_repositories,social_contract,onboarding_auth_flow,push_notifications,token_refresh,learning_integrity}_test.dart
flutter test --no-pub -r expanded test/profile_audit_test.dart
dart analyze lib/features/profile
```

Düzəlişlərdən sonra beş ssenarini standart test dəstinə daxil etmək, dörd dəvət statusunu, natamam cavabları, 1000-dən çox cəhdi və hesab keçidini yoxlamaq tövsiyə olunur.
