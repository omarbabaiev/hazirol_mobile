# HazırOl • Profil üzrə təkrar Duo komissiyası

29 dekabr 2026 · [İlkin audit](profil-audit-2026-12-29.md) · [Backend komandası üçün ayrıca sənəd](profil-backend-2026-12-29.md)

## 1. Qərar və qiymətləndirmə

**Mobil axınlar üzrə ilkin üç kritik problem düzəldildi.** Silinmənin açıq təsdiqi, dəvət statusları və məşqə keçid avtomatlaşdırılmış sınaqlarla yoxlandı. Real serverdə ödəniş, abunəlik və hesab silinməsi üçün ayrıca inteqrasiya yoxlaması qalır.

| Duo meyarı | Əvvəl | Sonra | Qiymətin əsası |
|---|---:|---:|---|
| Naviqasiya | 76 | 92 | Profil, həftəlik hesabat və nailiyyətlərdən Fənlərə dönüş |
| Öyrənmə yolu | 60 | 86 | Həftəlik nəticədən məşqə keçid, boş həftə üçün başlanğıc |
| Məşq | 56 | 88 | Kilidli nailiyyət və test xülasəsindən məşqə dönüş |
| Oyunlaşdırma | 80 | 89 | Mükafatın təsdiqi, liqa həddi, medal xətasında təkrar cəhd |
| Dizayn və əlçatanlıq | 84 | 87 | Statistik kartlarda ən azı 48 məntiqi piksel hündürlük və böyük mətn testi |
| Sosial funksiyalar | 85 | 92 | Dostun açıq profili, istifadəçi adı və yadda qalan seçimlər |
| Məlumatın bütövlüyü | 70 | 89 | Versiyalı oflayn növbə, hesablar üzrə ayrılma və təkrar cəhdlərin hesablanması |
| **Sadə orta** | **73** | **89** | **+16 bal** |

Ballar kod, API sxemi və avtomatlaşdırılmış sınaqlar üzrə ekspert rəyidir. Real istifadəçilərin uğur faizi ölçülməyib.

## 2. Güclü tərəflər

Həftəlik nəticə sosial təkliflərdən əvvəl görünür. İstifadəçi yanlış bonus vədi almır. Test sayını, təkrarları və liqa hədəfini ayrıca aça bilir. İxracdan əvvəl hansı məlumatların paylaşılacağı bildirilir.

## 3. Uyğunluq cədvəli

Qısa profil yolları `lib/features/profile/` qovluğuna aiddir.

| Sahə | HazırOl | Duo meyarı | Status | Sübut |
|---|---|---|---|---|
| Məşq | Əlavə ekranlar bağlanır, Fənlər seçilir | Aydın davam addımı | ✅ | `lib/core/navigation/app_shell.dart:370–383`, `weekly_report.dart:337–350` |
| Profil | Ad, XP, tarixçə, balans, dostlar yenilənir | Uyğun göstəricilər | ✅ | `profile_screen.dart:58–83`, `lib/data/api/api_auth_repository.dart:982–1036` |
| Dəvət | Şərt, qalıq, saylar, status | Təsdiqlənən mükafat | ✅ | `profile_invite.dart:25–47`, `referral_result.dart:1–25` |
| Sosial | İstifadəçi adı, açıq profil və gizlətmə | İstifadəçi seçiminə hörmət | 🟢 cihaz üzrə | `profile_friends.dart:200–227,277–280,398–414` |
| Nailiyyətlər | Lokal kolleksiya saxlanır, fərqlənən server sayı ayrıca göstərilir | Eyni kataloq | 🟡 API sxemi | `profile_achievements.dart:110–135,269–275,302–314` |
| İmtahan | Fərqli testlər, təkrar və tam düzgün nəticələr | Təlim məqsədi görünür | 🔵 məqsədli fərq | `profile_screen.dart:184–207,338–408` |

## 4. Hadisə axınlarının yoxlanması

1. **Fənlər → avatar → Nailiyyətlər → İlk test → Məşqə başla.** Tam siyahıdan geri dönüş dar ekran testinə əlavə edildi. Ayrı açılan detal da yoxlandı. Sübut — `test/profile_screen_test.dart`, `test/profile_audit_test.dart:158`.
2. **Həftəlik hesabat → boş həftə → məşq.** Məlumat yoxdursa yenidən yükləmə, həftə boşdursa ilk məşq, aktivlik varsa davam düyməsi göstərilir. Bildirişdən açılan hesabat da Fənlərə keçid sorğusu göndərir. Sübut — `test/profile_audit_test.dart:77`, `lib/app/hazirol_app.dart:196–215`.
3. **Profil → yenilə → gecikən cavab.** Profil və XP ardıcıl oxunur. Profil sorğusu uğursuz olsa da XP sorğusu işləyir. Dost sayları xətada saxlanılır. Təkrar cəhd mümkündür. Sübut — `lib/data/api/api_auth_repository.dart:982–1036,1835–1901`, `profile_friends.dart:59–63,302–318`.
4. **Tarixçə → 1001 cəhd → təkrar səhifə → eyni cəhdin yenidən saxlanması.** Təkrar ID ikinci dəfə sayılmır, quizId olmayan sətir təkrar kimi göstərilmir, səhifələmə xətası əvvəlki nəticəni silmir. Sübut — `lib/data/api/api_progress_repository.dart:470–487,695–824`, `test/profile_audit_test.dart:25–76`.
5. **Ayarlar → oflayn seçim → yeni seçim → şəbəkə bərpası.** Son dəyişiklik qorunur. Bildirişlərdə təkliflər də idarə olunur. Xatırlatma vaxtı hesaba bağlıdır. Sübut — `lib/data/models/study_preferences.dart:55–189`, `settings/notification_settings.dart:40–103`, `test/profile_preferences_sync_test.dart`.
6. **Profil redaktəsi → şifrə → ixrac → silinmə.** Ad, soyad və istifadəçi adı sərhədləri, şifrə təyini, dəyişdirilməsi, ixracdan imtina, natamam DELETE cavabı, gecikmiş sessiya və yaddaş xətası yoxlandı. Aktiv abunəlik üçün mağaza keçidi ayrıca yoxlanır. Sübut — `test/profile_account_test.dart:58–179`, `test/profile_audit_test.dart:105,146`.
7. **Dəvət → hesab dəyişməsi və ya ikinci link.** Gözləyən kod hesab üzrə saxlanılır. Köhnə cavab yeni kodu silmir. Yalnız REWARDED mükafat təsdiqi sayılır. Sübut — `lib/app/hazirol_app.dart:96–168`, `test/profile_referral_test.dart`, `test/api_repositories_test.dart:2853`.

## 5. Qalan prioritetlər

- 🔴 **P0 inteqrasiya yoxlaması.** Test hesabında silinmənin həqiqətən tamamlanmasını və təkrar dəvətin ikiqat ödəniş yaratmamasını yoxlayın. Mobil testlər serverin daxili əməliyyatını təsdiqləmir. Müqavilə — `lib/data/api/api_auth_repository.dart:1251–1275`, `referral_result.dart:1–25`.
- 🟡 **P1 backend.** İstifadəçi adı və şifrə məhdudiyyətlərini, hasPassword və nailiyyət elementlərinin sxemini dəqiqləşdirin. Hazırda tam nailiyyət siyahısı lokal kataloqdan qurulur. Sübut — `settings/profile_settings.dart:203–217`, `settings/password_settings.dart:60–85`, `profile_achievements.dart:302–354`.
- 🟢 **P2 genişləndirmə.** Böyük tarixçələr üçün server yekunları, cihazlararası gizlətmə və tam ixrac ayrıca API dəstəyi tələb edir. Mobil ixrac profil, test xülasələri və balansı əhatə edir. Sübut — `settings/profile_settings.dart:94–116`, `profile_friends.dart:277,398`, `lib/data/api/api_progress_repository.dart:695–724`.

## Sınaq sərhədləri

Flutter 3.44.0. Profil üzrə əvvəlki dörd uğursuz ssenari əsas test qovluğuna köçürüldü. HTTP sınaqları lokal cavablardan istifadə edir. OpenAPI canlı serverdən oxundu və lokal nüsxə 233 yola yeniləndi. Fiziki cihazda push, mağaza keçidi, iki cihazda real hesab sinxronizasiyası və abunəlik əməliyyatı icra edilməyib.

**Yekun nəticə — 570/570 test keçdi.** Təkrar auditdə aşkar edilən əlavə risklər düzəldildikdən sonra `flutter test --no-pub -r expanded` tam dəsti 59 saniyədə tamamladı. `dart analyze lib test` xəta və xəbərdarlıq göstərmədi. Profil qovluğundan kənarda köhnəlmiş API istifadəsinə dair 14 məlumat qeydi qaldı.
