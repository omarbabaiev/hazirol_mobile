# Hazır Ol · İzi — mobil tətbiqin UI/UX auditi

22 dekabr 2026 · 0.6.0+21 · Flutter 3.27.3 · `redesign/mvp-v2` · `12cab87` üzərindəki cari iş nüsxəsi

## 1. Ümumi nəticə

**Əvvəlcə sualı və əsas düymələri görünən saxlayın.** İlk dərsdə səhifəni aşağı sürüşdürən istifadəçi növbəti sualın mətnini görmədən variant seçə bilir. İlk nəticədən səhvlərin izahına keçmək üçün isə mükafat ekranlarından keçməlidir. Tətbiqin güclü tərəfləri olan İzi, cavabın dərhal izahı və səhvlər üzrə təkrarı qorumağa dəyər.

| Qiymətləndirmə | Bal | Əsas səbəb |
|---|---:|---|
| Məhsul, satış, reklam və dəstək | 7/10 | İlkin tövsiyə ilə dərs yolu ayrılır. Demo imkanları əsas menyuda geniş yer tutur. |
| Dizayn, təhsil, əlçatanlıq və dil | 6/10 | Sualların oxunması, kontrast, ekran oxuyucusu və böyük şrift problemləri var. |
| Mühəndislik, məlumat bütövlüyü və QA | 8/10 | Geniş test dəsti və düzgün nəticə hesabı var. İki test uğursuzdur. |
| Beş istifadə ssenarisinin ortası | 7/10 | Dar ekran və sürətli məşq ssenariləri daha çətindir. |
| **Ümumi ekspert qiyməti** | **70/100** | Dörd qrupun bərabər çəkili ortası |

Qiymətlər müşahidələrə əsaslanan ekspert rəyidir. Bu auditdə real istifadəçi müsahibələri və satış analitikası olmayıb.

**Əhatə.** Əsas giriş nöqtəsinin quruluşunu təkrarlayan Flutter widget sınaqlarında tətbiqin öz şriftlərini yüklədim. API cavablarını və Google girişi üçün hesabı imitasiya etdim. İlkin məşq, giriş, xəritə, tam test, təkrar, nəticə, izahlar, tapşırıqlar, reytinq, lent, profil, ayarlar, enerji, mağaza və almaz panelini yoxladım. Əsas ölçülər 390×844 / 1×, 320×640 / 1,5× və 2×, 360×740 / 2× idi. Sürüşdürmə üçün standart şriftlə iki dar ekranı və iOS üslubunda 393×852 / 1,5× ölçüsünü də sınadım.

**Sərhədlər.** Fiziki cihaz, canlı API, real OTP, bildiriş çatdırılması, ödəniş, VoiceOver və TalkBack səsi yoxlanmayıb. Ekran oxuyucusu üzrə sübut Flutter semantika ağacıdır. Saniyələr widget sınağının virtual vaxtıdır. Kod istinadları audit vaxtındakı iş nüsxəsinə aiddir. Tətbiq və mövcud testlər dəyişdirilməyib.

## 2. Ən vacib beş düzəliş

P1 əsas tapşırığı çətinləşdirən, növbəti buraxılışdan əvvəl həlli tövsiyə olunan problemdir. P2 aydınlıq, etimad və rahatlıq üçün növbəti işdir.

### 01 · P1 · Növbəti sualın mətni ekranın yuxarısında qalır

**Təkrar.** 320×640, 1×. İnformatika → Say sistemləri → İkilik və onluq sistem. İlk sualın sonuna sürüşdür, E-ni seç, “Yoxla” və “Davam et” düymələrinə toxun. 2/5 göstəricisi, ipucu və variantlar görünür. Sualın özü görünmür. Yuxarı qayıdanda “İkilik say sistemindəki 10110 ədədi...” mətni çıxır. 360×740, 1× ölçüdə ilk sətir kəsildi.

**Səbəb və həll.** `lib/features/quiz/quiz_screen.dart:1076–1095` daxilində sualın açarı dəyişir, onu əhatə edən `SingleChildScrollView` mövqeyini saxlayır. Sual keçidində ayrıca `ScrollController` ilə başlanğıca qayıdın. Keçidi sual indeksi, təkrar mərhələsi və cəhd üzrə izləyin. Eyni sualda variant seçərkən mövqeni qoruyun.

**Qəbul meyarı.** E variantı seçildikdən sonra 2/5 və ilk təkrar sualının başlanğıcı əlavə sürüşdürmədən görünür. Testdə yeni sualı yoxlamazdan əvvəl `ensureVisible` çağırılmır.

### 02 · P1 · Böyük şriftdə başlama və davam düymələri gizlənir

| Ölçü və mövzu | “Testə başla” ilk açılışda | İlk səhvdən sonra “Davam et” |
|---|---|---|
| 390×844 · 1× · işıqlı | Görünür | Görünür |
| 320×640 · 1,5× · tünd | Gizlidir | Görünür |
| 320×640 · 2× · işıqlı | Gizlidir | Gizlidir |
| 360×740 · 2× · tünd | Gizlidir | Görünür |

Bütün gizli düymələr panel daxilində sürüşdürüləndən sonra işləyir. 320×640 və 2× şriftdə “Səhv təkrarı” sətri sağa **11 piksel** daşdı. Profilin “İzlədiklərim” sayğacının da bir hissəsi kəsildi.

**Həll.** `lib/features/topics/widgets/quiz_picker_sheet.dart:30–85,159–170` üçün sahə çatmayanda aşağıdan açılan panelə keçin. `lib/features/quiz/widgets/feedback_banner_sheet.dart:94–96,169–187` daxilində düyməni sabit saxlayıb izahı sürüşdürün. `lib/features/quiz/quiz_screen.dart:960,1046–1064` üçün təkrar etiketini ikinci sətrə daşıyın. `lib/features/profile/profile_friends.dart:50–72` daxilində 26 vahidlik sabit hündürlük yerinə minimum hündürlük və dar ekranda şaquli düzülüş verin.

**Qəbul meyarı.** Cədvəlin bütün sətirlərində iki düymə də ilk kadr sabitləşəndə toxunuş qəbul edir. Təkrar başlığı daşmır, profil rəqəmləri kəsilmir. Sistem şriftini məhdudlaşdırmayın.

### 03 · P1 · Cavabın seçildiyi ekran oxuyucusuna ötürülmür

“C / 1110” seçiləndə semantika ağacında yalnız mətn və toxunma əməliyyatı qaldı. Seçim vəziyyəti yoxdur. “BAŞLA”, “Yoxla” və “Yenidən işlə” eyni düymənin etiketində iki dəfə təkrarlanır. Alt menyuda “Tapşırıqlar” etiketinə “Tab 2 of 5” əlavə edilir.

**Həll.** `lib/core/design_system/widgets/tactile_option_card.dart:93–106` üçün variantları vahid seçim qrupu kimi təqdim edin. Seçimi, yoxlamadan sonra düzgün cavabı və istifadəçinin seçdiyi variantı ayrıca bildirin. `lib/core/design_system/widgets/tactile_button.dart:128–142` üçün etiketin tək mənbəyi olsun. `lib/app/hazirol_app.dart:171` səviyyəsində sistem naviqasiyasının Azərbaycan dilində lokallaşdırılmasını təmin edin.

**Qəbul meyarı.** Seçilmiş variant dəyişdikdə yalnız bir element seçilmiş sayılır. “Yoxla” bir dəfə oxunur. Həm səhv, həm düzgün cavab rəngdən asılı olmadan anlaşılır.

### 04 · P1 · Açıq fonda köməkçi əmrləri oxumaq çətindir

“İpucu (0)” və “Keç” üçün render edilən mətn rəngi `#FFBE32`, fon `#FFFFFF` oldu. Kontrast **1,66∶1**-dir. İlkin məşqin “2 ardıcıl!” yazısı `#FF9600` / `#FFF0D6` ilə **1,94∶1** verir. Tünd fonda eyni sarı rəng **10,15∶1** verir.

**Həll.** `lib/core/design_system/app_theme.dart:35–46` və `lib/core/design_system/app_palette.dart:7–11` üzərindən işıqlı rejimdə `TextButtonThemeData` üçün `secondaryDark` seçin. Ağ fonda **6,31∶1** alınır. Sarı dolğulu əsas düymələri qoruyun. `lib/features/onboarding/onboarding_flow_screen.dart:773–780` üçün açıq narıncı fonda `#9C4900` **5,55∶1** verir. “Hesab yarat” və seçilmiş “Səhvlərim” filtrini də eyni qayda ilə yoxlayın.

**Qəbul meyarı.** Aktiv kiçik mətnin fonla kontrastı hər iki rejimdə ən azı 4,5∶1 olur. Rənglər faktiki komponent üzərində ölçülür.

### 05 · P1 · İlkin məşqin tövsiyəsi dərs xəritəsinə keçmir

A, B, E cavabları ilə 2/3, 67% və +50 XP aldım. İlk səhvə görə “Məntiq · Ədədi ardıcıllıqlar” tövsiyə edildi. “İndi yox” → Google ilə davam → ana ekranda “BAŞLA” İnformatika · Say sistemləri üzərində idi. 50 XP və gündəlik 20 sual seçimi saxlandı. Məntiqə əl ilə keçmək mümkündür.

**Səbəb və həll.** `lib/features/onboarding/onboarding_flow_screen.dart:1083–1104,132–142` tövsiyəni cavab sırasından çıxarır, girişə mövzu identifikatoru ötürmür. `lib/data/mock/mock_catalog_repository.dart:51–69` ilk açıq mövzunu seçir. Sual identifikatorunu mövzuya bağlayın və ilk dərs üçün tövsiyəni saxlayın. Mövzu kilidlidirsə ilk açıq ilkin dərsi göstərin. Mövcud hesabın yarımçıq dərsini qoruyun.

**Qəbul meyarı.** Yalnız birinci sualda səhv edən yeni hesabın ilk düyməsi Məntiqi açır. Hər üç sualı düzgün cavablayan şəxs standart xəritəni görür.

## 3. Panelin digər tapıntıları

### Məhsul, satış, reklam və dəstək

- **Məhsul · P2.** İlk tam testdə 4/5-dən sonra icmal → mövzu irəliləyişi → nailiyyət → ətraflı nəticə açıldı. İlk üç ekranın düymələri müvafiq olaraq təxminən 3,30, 3,30 və 2,95 saniyədən sonra toxunuş qəbul etdi. Cəmi təxminən 9,55 saniyə və üç toxunuş. Bal ilk ekranda görünür. Səhvin izahı üçün əlavə sürüşdürmə də lazımdır. İlk ekrana “Səhvimə bax” və “Hamısını keç” əlavə edin. Qısa icmalı söndürmək artıq mümkündür. `lib/core/design_system/widgets/reveal_action.dart:9–20`, `lib/features/quiz/result_reveal.dart:323–327`, `lib/features/quiz/quiz_result_screen.dart:173–210,654–682`.
- **Tamlıq · P2.** Yarımçıq ilkin məşqi tətbiq yenidən açıldıqda bərpa etmək və qonaq kimi davam etmək yalnız lokal demo girişində mövcuddur. Əsas axında tətbiq bağlananda ilkin cavabları bərpa edən eyni mexanizm qoşulmur. Qaralamanı giriş üsulundan ayırın, uğurlu girişdə təmizləyin. `lib/features/onboarding/onboarding_flow_screen.dart:58–66`, `lib/features/onboarding/welcome_screen.dart:33–35`, `lib/features/auth/auth_choice_screen.dart:120–135`.
- **Satış · P2.** Mağazada demo alış açıq qeyd edilir. “Əlavə vaxt” və Plus hələ gözləmədədir. Aktiv məhsulları yuxarıda, gələcək imkanları bir yığcam bölmədə saxlayın. `lib/features/shop/shop_screen.dart:102–113`, `lib/features/shop/diamond_checkout.dart:89–99`.
- **Reklam və etimad · P2.** Enerji videosu “Tezliklə”, almaz videosu açıq şəkildə demodur. Reytinqin kilidli ekranı isə “Reytinq yarışına qoşulmaq üçün” deyir. Nümunə məlumat olduğu rəqabətə dəvətdən əvvəl görünsün. Məsələn, “Nümunə reytinqi açmaq üçün 2 fərqli test işlə”. `lib/features/energy/energy_screen.dart:497–526`, `lib/features/leaderboard/leaderboard_screen.dart:254,662–683`.
- **Dəstək · P2.** “Sualı bildir” səbəbi yalnız cihazda saxlayır və bunu öncədən bildirir. İstifadəçi dəstəyə çatdırmaq istəyirsə əlavə “Dəstəklə paylaş” əməliyyatı verin. Sualın ID-si və səbəb kifayətdir. `lib/features/quiz/quiz_screen.dart:377–415`, `lib/features/profile/more_screens.dart:43–60`.
- **Sosial imkanlar · P2.** Lentdə nümunə məlumat aydın işarələnib. Profildə “Tanıya biləcəyin şəxslər” eyni nümunə reytinqindən gəlir, həmin bölmədə mənbə göstərilmir. “Nümunə profillər” yazın və izləmənin bu cihazla məhdud olduğunu orada da bildirin. QR və dəvət linki mövcuddur. `lib/features/profile/profile_friends.dart:127–141,211–226`, `lib/features/profile/profile_invite.dart:11–22`.

### Dizayn, təhsil, əlçatanlıq və dil

- **Vizual iyerarxiya.** Xəritənin “BAŞLA” işarəsi aydındır. Aşağı menyuda yazılar gizlədilib, sandıq “Tapşırıqlar”ı, ürəkli dialoq işarəsi “Lent”i açır. Qısa etiketli variantı ilk dəfə istifadə edənlərlə sınayın. İlkin istiqamət seçimində bir aktiv kursun yanında üç kilidli seçim var. Magistraturanı önə çıxarıb gələcək kursları yığcam siyahıya keçirin. `lib/core/navigation/app_shell.dart:163`, `lib/features/onboarding/onboarding_flow_screen.dart:381–453`.
- **Təhsil.** İlk cəhddə beş sualdan dördünə düzgün cavab verdim. Təkrarda səhvimi düzəltdim. Yekunda 80%, +40 XP, gündəlik 5 sual və 5/25 enerji qeydə alındı. İlk cəhdin balı qorunur. Təkrardan sonra “İlk cəhd 4/5 · Təkrarda 1 səhvi düzəltdin” yazısı bunun səbəbini izah edər. “İzi ilə təkrar” hazırda təhlili açır. Onu “Cavabların izahına bax” adlandırın. `lib/features/quiz/quiz_controller.dart:310–373`, `lib/features/quiz/quiz_result_screen.dart:654–682`.
- **Sual bankı.** Aktiv 3 fənn, 9 mövzu və 10 testdə 50 sual var. Düzgün cavablar A 6, B 20, C 17, D 1, E 6 dəfədir. Təkrar cəhd sualları qarışdırır, variantların sırası qalır. Hərflə əzbərləməni azaltmaq üçün variantları sabit ID ilə saxlayıb göstərilmə sırasını balanslaşdırın. Təhlil həmin cəhdin sırasını saxlamalıdır. `lib/data/mock/mock_seed_data.dart:340–1604`, `lib/features/quiz/quiz_controller.dart:152–165`.
- **Əlçatanlıq.** Açıq və tünd mövzu, hərəkəti azaltmaq və effektləri söndürmək faydalıdır. Widget renderində 2⁰ və ₼ simvollarının yerində kvadrat göründü. Bu, sınaq mühitinin ehtiyat şrifti ilə bağlı ola bilər. Android və iOS cihazlarında təsdiqləyin. `lib/data/mock/mock_seed_data.dart:370`, `lib/features/shop/diamond_sheet.dart:306,526`.
- **Dil.** “DƏQIQLIK” əvəzinə “DƏQİQLİK”, “İlk test · İlk test” əvəzinə “İlk testini bitirdin!” yazın. “Hazırlıq 0%” etiketi tamamlanan mövzuların payıdır. “9 mövzudan 0-ı tamamlanıb” daha dəqiqdir. `lib/features/quiz/result_reveal.dart:353`, `lib/features/quiz/quiz_result_screen.dart:165–166`, `lib/features/subjects/course_menu.dart:125–132`.

### Mühəndislik, hesab və keyfiyyət

- **Flutter.** Tətbiq bütövlükdə 1,1 dəfə böyüdülür. Mövzu düyməsi qlobal mövqeyi lokal ölçü ilə birləşdirir, panel isə onu kiçildilmiş `MediaQuery` ilə müqayisə edir. Dəqiq düzülüş üçün hər iki küncü eyni `Overlay` koordinatlarına çevirin. Mövcud testdəki fərqin yeganə səbəbi olduğu təsdiqlənməyib. `lib/app/hazirol_app.dart:179–208`, `lib/features/topics/widgets/topic_path_node.dart:149–151`.
- **Hesab və məlumatlar.** Əsas versiyada giriş API-yə bağlıdır. Dərslər, mükafatlar və irəliləyiş lokaldır. Hesab seçimi ekranında və yardımda saxlama yeri izah edilir. Profil ixracı var, “Yerli hesabı sil” yalnız demo hesabına görünür. Əsas hesab üçün silinmə sorğusuna aydın yol verin. `lib/main.dart:39–66`, `lib/features/profile/settings/profile_settings.dart:72–91,271–305`.
- **QA.** `flutter analyze --no-pub` təmizdir. `flutter test --no-pub` nəticəsi **286 keçdi, 2 uğursuz**. Hər ikisi ayrıca təkrarlanıb. Əlavə vizual sınaqlar bu saya daxil deyil. Uğurlu widget testi kəsilmiş mətni və gizli düyməni həmişə tutmur.

| Uğursuz test | Müşahidə və növbəti addım |
|---|---|
| `test/onboarding_auth_flow_test.dart:181` | Test `RewardMotion.flame` gözləyir. Ekranda faktiki olaraq `AppSvgIcon` və “2 ardıcıl!” var. Sınağı istifadəçiyə görünən vəziyyətə bağlayın. |
| `test/home_duo_path_test.dart:279` | Panelin yuxarı kənarı 338,8 ± 16 əvəzinə 366,52 oldu. Mətnin üst kənarı ilə müqayisə əvəzinə düyməyə yaxınlığı, örtüşməni və toxunma imkanını yoxlayın. |

## 4. Beş istifadə ssenarisi

Bunlar modelləşdirilmiş ssenarilərdir. Real şəxslərin sitatları deyil.

| Persona | Bal | Əsas ehtiyac |
|---|---:|---|
| Aysel · qısa fasilədə məşq | 7/10 | Tövsiyə olunan mövzuya birbaşa qayıtmaq və sualı başdan görmək |
| Murad · işdən sonra hazırlıq | 7/10 | Mükafatları bir toxunuşla keçmək. Dövlət qulluğu hələ bağlıdır. |
| Leyla · nəticəni şərh edən valideyn | 7/10 | İlk cəhdin balını, təkrarı və mövzu irəliləyişini ayırmaq |
| Tural · rəqabət və XP | 8/10 | Həftəlik xalı və nümunə rəqiblərin statusunu anlamaq |
| Nigar · iri şrift və tünd rejim | 6/10 | Testə başlamaq, seçimi eşitmək və növbəti sualı rahat oxumaq |
