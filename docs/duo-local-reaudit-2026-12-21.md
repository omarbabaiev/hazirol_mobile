# Duo Komissiyası — İzi tətbiqinin təkrar lokal auditi

21 dekabr 2026 · HazırOl / İzi · hazirol_mobile

**Əsas qərar** — Nəticə ekranına keçid və hesabın silinməsi üzrə iki P0 açıqdır. Hər ikisi əlavə lokal sınaqda təkrarlandı. Əvvəlki auditdəki sıfır enerji ilə təkrar, OTP dalanı və keçid balı problemləri lokal axında aradan qalxıb.

## 1. Yeddi bölmə üzrə qiymətləndirmə

| Bölmə | Əvvəl | İndi | Qiymətə əsas təsir |
|---|---:|---:|---|
| Açılış, onboarding və naviqasiya | 68 | 82 | Qonaq girişi və bərpa var. Sosial hesab seçimləri sıfırlanır. |
| Öyrənmə yolu | 70 | 82 | Vahid keçid qaydası var. Fənlərarası tövsiyə səhvdir. |
| Dərs və nəticə | 72 | 80 | Təkrar və ötürmə işləyir. Nailiyyət yazısı keçidi kəsə bilir. |
| Oyunlaşdırma | 62 | 78 | Seriya və liqa təkmilləşib. Enerji yazıları toqquşa bilir. |
| Dizayn və əlçatanlıq | 80 | 88 | İki kontrast düzəlişi və kiçik ekran sınağı müsbətdir. |
| Sosial lent və profil | 66 | 76 | Profil əlçatandır. Silinmə natamamdır. |
| Məlumat bütövlüyü | 52 | 67 | Lokal yaddaş ayrılıb. Hesab və əməliyyat sərhədlərində boşluqlar qalır. |
| **Bərabər çəkili orta** | **67,1** | **79,0** | **553 / 7** |

Bunlar komissiyanın ekspert ballarıdır. Əvvəlki 470/7 bal həm lokal, həm API hissəsini əhatə edirdi. +11,9 bal fərqini sırf düzəlişlərin effekti kimi ölçmək olmur. Müqayisə üçün ən etibarlı göstərici aşağıdakı eyni axınların vəziyyətidir. Duolingo sütunu əvvəlki audit və komissiya meyarlarındakı nümunəni göstərir.

**Sərhəd və yoxlama** — lib/main_local.dart:21–70 üzrə lokal asılılıqlar, izi_local yaddaşı və mock məlumatları yoxlanıldı. API, push, real giriş, ödəniş, fiziki cihaz və canlı xidmətlər yoxlanılmadı. Tam tətbiq başladılmadan lokal Flutter testləri istifadə edildi. Fayl istinadları layihənin lib/ qovluğuna nisbidir.

- 32 test faylında 164 test keçdi. Flutter 3.27.3, flutter test --no-pub. API və push testləri seçimə daxil edilmədi.
- dart analyze üzrə main_local.dart, features, data/mock, core/design_system, core/navigation, app və data/models sahələrində problem aşkarlanmadı.
- Əlavə müvəqqəti sınaqlarda yaddaş, sessiya, kataloq, enerji və xəta emalı yoxlanıldı. Bunlar 164 testə daxil deyil. Qəsdən yaradılan yazma xətası ayrıca widget testini uğursuz etdi. Sınaq faylları layihədən çıxarıldı.

## 2. Güclü tərəflər və əvvəlki planın vəziyyəti

| Əvvəlki prioritet | Hazırkı lokal nəticə | Sübut |
|---|---|---|
| P0 · Son enerji və təkrar | Düzəlib. Enerji yazısı gözlənilir, təkrar növbəsi açıq qalır. | features/quiz/quiz_screen.dart:130–148,457–485 |
| P0 · Enerji alışı | Qismən. Dolu enerji yoxlanır, xəta zamanı balans geri qaytarılır. Proses dayanması ayrıca riskdir. | data/mock/local_reward_repository.dart:368–389 |
| P0 · Keçid və ulduz | Lokal 50/70/90 hədləri uyğunlaşıb. Mövzunu keçmək üçün bütün testlər keçilməlidir. | data/models/quiz_result.dart:67–70,106 · data/models/topic.dart:54–65 |
| P0 · Fənn sonu və hesab dəyişikliyi | Yanlış təbrik məhdudlaşdırılıb, hesab keçiddən əvvəl yoxlanır. Səhvlə keçənlər üçün mətn boşluğu qalır. | features/quiz/quiz_result_screen.dart:360–377 · features/quiz/quiz_screen.dart:594–596 |
| P0 · Liqa və tarix | Həftəlik XP ayrılıb, həftə dəyişməsi və Bakı vaxtı əsas axınlara tətbiq edilib. | features/leaderboard/leaderboard_screen.dart:76–116 · data/mock/local_progress_repository.dart:32,78 · features/streak/streak_screen.dart:75 |
| P0 · Açılış, giriş, profil | Şəkil xətası emal olunur, OTP-dən girişə yol var, Apple mock seçimi və fərdi QR mövcuddur. Silinmə qisməndir. | app/izi_launch.dart:43 · features/auth/verify_otp_screen.dart:118 · features/auth/login_screen.dart:325–341 · features/profile/profile_invite.dart:10–22 |
| P0 · Kontrast | Hər iki nişanda tünd mətn tətbiq edilib. | features/feed/feed_people.dart:299 · core/design_system/widgets/tactile_option_card.dart:248 |
| P1 · Xəritə və sandıq | Əsas xəritədə mükafat dinləyicisi, ortaq açılış qaydası, ulduz və kilid var. | features/subjects/subjects_screen.dart:75–143 · features/topics/path_rewards.dart:14–58 · features/topics/widgets/topic_path_node.dart:122–124,302 |
| P1 · Nəticə və səslər | XP, ulduz və 15/20 kombo ardıcıllığı kodda yenilənib. Seriya nəticədə göstərilir. | features/quiz/quiz_result_screen.dart:86–115,162–202 · core/sounds.dart:103–141 · features/quiz/quiz_screen.dart:703 |
| P1 · Seriya və hədəf | Nailiyyət yazıları növbələnir. Donma ehtiyatı bütün fasiləyə çatanda bir neçə günü qoruyur. Günün hədəfi saxlanır, standart 10-dur. | features/achievements/achievement_store.dart:50–85 · data/mock/local_reward_repository.dart:34–82 · features/rewards/rewards_screen.dart:102 |
| P1 · Giriş və naviqasiya | Qonaq, qeydiyyat keçidi, avtomatik OTP, e-poçt dəyişməsi, saxlanan onboarding və alt paneldə profil mövcuddur. | features/auth/auth_choice_screen.dart:128 · features/auth/login_screen.dart:315 · features/auth/verify_otp_screen.dart:244–253 · features/onboarding/onboarding_controller.dart:29–102 · app/hazirol_app.dart:147–213 |
| P2 · Dil və vizual detallar | “Mövzular”, vektor avatarlar, tac düzəlişi və 700 şrift çəkisi təsdiqləndi. Bütün mətnlərə dil redaktəsi aparılmayıb. | features/subjects/course_menu.dart:204 · features/feed/feed_people.dart:24–62 · features/feed/feed_screen.dart:128–144 · ../pubspec.yaml:42–61 |
| P2 · Dərs detalları | Ön baxış, real ulduzlar, sualı ötürmə, lokal şikayət, maskot və nəticə düymələrinin kilidi var. | features/topics/widgets/quiz_picker_sheet.dart:110–146 · features/topics/widgets/topic_path_node.dart:122–124 · features/quiz/quiz_screen.dart:331–393,949–993,1122–1156 · features/quiz/quiz_result_screen.dart:86–94 |

## 3. Uyğunluq matrisi

| Sahə | HazırOl/İzi | Duolingo | Status | Sübut |
|---|---|---|---|---|
| Dərs sonu | Əlavə yazma xətası nəticəni kəsir | Dərsdən nəticəyə fasiləsiz keçid | 🔴 | features/quiz/quiz_screen.dart:499,553,613 |
| Hesab | Silinmədən sonra izlər qalır | Profil məlumatlarının hesab üzrə ayrılması | 🔴 | data/mock/mock_auth_repository.dart:352–387 |
| Davam et | Bitmiş mövzu seçilə bilir | Növbəti açıq dərs vurğulanır | 🟡 | data/mock/mock_catalog_repository.dart:59–90 |
| Sosial giriş | Çıxışdan sonra standart profil qurulur | Əvvəlki profil bərpa olunur | 🟡 | data/mock/mock_auth_repository.dart:284–305,391–395 |
| Enerji | İki paralel çıxılmadan biri itə bilir | Hər sərf ayrıca hesablanır | 🟡 | features/energy/energy_controller.dart:177–228 |
| Nəticə mətni | Səhvlə keçəndə yalnız təkrar çağırışı | Mərhələ uğuru görünür | 🟢 | features/quiz/quiz_result_screen.dart:368–377 |
| İmtahan | Faiz, ulduz və boş cavab ayrıca saxlanır | Dərs və möhkəmləndirmə əsasdır | 🔵 | data/models/quiz_result.dart:48–70 |
| Kataloq və lent | Bir aktiv istiqamət və nümunə iştirakçıları | Çoxkurslu və sosial təcrübə | 🔵 lokal əhatə | data/mock/mock_seed_data.dart:59–71 · features/feed/feed_screen.dart:128–162 |

## 4. Hadisə axınları

1. **İlk açılış** → maskot → onboarding seçimləri → qonaq → e-poçtla qeydiyyat. Qonağın profili köçürülür, hesab açarı qorunur. Sosial giriş ayrıca profil yaradır (data/mock/mock_auth_repository.dart:63–94,144–176,284–305 · data/models/user_session.dart:48–54).
2. **Giriş** → məqsəd və xatırlatma seçimi → çıxış → eyni Google mock hesabı. 🟡 Saxlanmış seçimlər bərpa edilmədi. Aşağıda P1.1.
3. **Xəritə** → fənn → mövzu → test → keçid → növbəti mövzu. 🟡 Son mövzudan sonra digər fənnə keçid tövsiyəsi itir. P1.2.
4. **Dərs** → cavab → yoxlama → səhv və ya boş cavab → pulsuz təkrar → ilk cəhdin nəticəsi. Təkrar ilk balı süni yüksəltmir (features/quiz/quiz_controller.dart:264–365). 🔴 Proqresdən sonrakı nailiyyət yazısı nəticəni bloklaya bilir. P0.1.
5. **Mükafat** → gündəlik hədəf → sandıq → XP gücləndiricisi → eyni gün təkrar. Təkrar XP hesablanması sual və gün üzrə məhdudlaşdırılır (data/mock/local_progress_repository.dart:305–335 · data/mock/local_reward_repository.dart:261–315). 🟡 Enerji alışı üçün P1.3–4.
6. **Liqa** → iki fərqli test → həftəlik siyahı → yeni həftə. Sayğac cəhdə əsaslanır. Keçid tələb olunub-olunmadığı məhsul qərarıdır (features/leaderboard/leaderboard_screen.dart:145–171,667 · data/mock/local_progress_repository.dart:182–183).
7. **Lent** → izlə → profil → hesabı sil → eyni ID ilə qayıt. 🔴 Siyahının yaddaş açarı silinmir. P0.2.
8. **Əlçatanlıq** → 320 piksel en → qaranlıq rejim → mətn 2×. Əsas xəritə sınağı daşma vermədi. Digər ekranlara və ekran oxuyucusuna şamil edilmir (test/home_duo_path_test.dart faylındakı 1,5× ssenarisinin müvəqqəti variantı).

## 5. Qalan işlər və qəbul meyarları

### P0 — Kritik

**🔴 P0.1 · Dərs saxlanır, nəticə açılmaya bilər.** Gündəlik hədəfi 5 qoyub beş düzgün cavabdan sonra yalnız goalDays yazısına StateError verdim. Xəta achievement_store.dart:65 → quiz_screen.dart:613 → quiz_screen.dart:499 ardıcıllığı ilə tutulmadan çıxdı. Keçid bayrağı artıq aktivdir, tamamlanmış kontroller təkrar nextQuestion çağırışında null qaytarır (features/quiz/quiz_screen.dart:486–503,553–554,608–620 · features/quiz/quiz_controller.dart:316,361). Nailiyyəti ayrıca bərpa olunan əməliyyat edin. Saxlanmış nəticə bir dəfə açılsın, yazı təkrar edilərkən XP və düzəlmiş səhv sayı təkrarlanmasın.

**🔴 P0.2 · Hesabın silinməsi natamamdır.** Mock Google hesabının iki açarına sınaq məlumatı yazdım. deleteLocalAccount bitəndən sonra həm profile.following.usr_google_demo, həm course_history_usr_google_demo oxundu. İzləmə obyektləri yaddaşda da keşlənir (data/mock/mock_auth_repository.dart:352–387 · app/app_scope.dart:50–65 · core/design_system/widgets/track_picker_sheet.dart:182,200 · features/feed/feed_screen.dart:42). Silinməyə hər iki açarı və hesabın keşini daxil edin. Eyni ID ilə yenidən girişdə siyahılar boş, digər hesabın məlumatları dəyişməz qalsın.

### P1 — Vacib

**🟡 P1.1 · Sosial sessiya bərpası.** Google mock girişində 30 sual, 60 XP və aktiv xatırlatma təyin edib çıxışdan sonra parametrsiz qayıtdım. Profil 10 sual, 30 XP və sönülü xatırlatma ilə quruldu. Bu müşahidə profilə aiddir. Proqresdən XP bərpası ayrıca işləyə bilər (data/mock/mock_auth_repository.dart:284–305,391–395 · data/mock/local_progress_repository.dart:371–395). Profili provayder və ID üzrə saxlayın. Google və Apple üçün ayrı təkrar giriş testləri əlavə edin.

**🟡 P1.2 · Bitmiş mövzuya qayıdış.** Təzə hesabda yalnız sub_inf üzrə bütün testləri tam düzgün saxladım. Tövsiyə inf_t3, isCompleted=true oldu. Son mövzu digər fənlər yoxlanmadan qaytarılır, kontroller yalnız kilidi yoxlayır (data/mock/mock_catalog_repository.dart:59–90 · features/subjects/subjects_controller.dart:50–63 · features/topics/widgets/topic_path_node.dart:78). Əvvəl bütün açıq, bitməmiş mövzuları axtarın. Hamısı bitəndə təkrar təklif edin.

**🟡 P1.3 · Paralel enerji sərfi.** Yaddaşa yazını bir hadisə dövrü gecikdirəndə 6 enerjidən iki paralel consume uğurlu oldu, qalıq gözlənilən 4 əvəzinə 5 oldu (features/energy/energy_controller.dart:177–228). Bu, kontroller sınağıdır. Ekranda iki toxunuşla təkrarlanması təsdiqlənməyib. Sərf, pulsuz enerji və doldurmanı eyni hesab üzrə növbələyin.

**🟡 P1.4 · Alışın yarıda kəsilməsi.** Kod riski. Balans yazısı ilə enerji yazısı ayrıdır. Arada proses dayanarsa catch işləmir (data/mock/local_reward_repository.dart:368–389). Bərpa edilən əməliyyat qeydi saxlayın. Yenidən açılışda ya enerji dolsun, ya da balans bərpa edilsin.

### P2 — Cilalama və qayda aydınlığı

- 🟢 **Fənn sonu** — son testi 3/5 nəticə ilə keçən şəxs üçün tamamlanma və iki səhvin təkrarı birlikdə göstərilsin (features/quiz/quiz_result_screen.dart:368–377).
- 🟢 **Liqa mətni** — iki fərqli testdə cəhd kifayətdirsə, “tamamlanıb” sözünü “cəhd edilib” ilə əvəz edin. Keçid tələb edilirsə, sayğac ulduzları yoxlasın (data/mock/local_progress_repository.dart:182–183 · features/leaderboard/leaderboard_screen.dart:654–667).
- 🟢 **Dərs vaxtı** — fon müddəti də saniyəölçənə daxil olur. Məqsəd aktiv həll vaxtıdırsa, lokal dərsdə arxa plana keçəndə dayandırın və qayıdanda davam etdirin (features/quiz/quiz_controller.dart:37,187,339–347 · features/quiz/quiz_screen.dart:158–164).

**Tövsiyə olunan sıra** — əvvəl nəticə keçidi və hesabın təmizlənməsi üçün qalıcı reqressiya testləri, sonra sosial profilin bərpası, fənlərarası tövsiyə və enerji yazıları. API ilə bağlı əvvəlki bəndlərin statusu bu hesabatda dəyişdirilməyib.
