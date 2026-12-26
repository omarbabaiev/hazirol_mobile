# HazırOl · Məhsul, öyrənmə və mükafat auditi

18 dekabr 2026 · Aktiv Magistratura kataloqu · Ana ekran qiymətləndirmədən çıxarılıb

## 1. Şuranın qərarı

**Qısa məşq axını işləyir. Geniş buraxılışdan əvvəl nəticə, irəliləyiş və mükafat qaydaları uzlaşdırılmalıdır.** 100% alan tələbə bağlı mövzunun qarşısında qalır. Eyni beş sualı iki dəfə işləyəndə bir yerdə 10 cavab, digərində 1 test görür. Hər ölçünün məqsədi ayrı ola bilər, lakin tətbiq fərqi izah etmir.

| Qrup | Bal | Əsas səbəb |
|---|---:|---|
| Məhsul, tamlıq, satış, marketinq, dəstək və böyümə | 5/10 | Məzmun məhduddur. Bəzi funksiyaların nümunə olduğu gec açıqlanır. |
| Dizayn, təhsil, əlçatanlıq və dil | 7/10 | Dərhal izah, səhv filtri və İzi üslubu uğurludur. Böyük mətn bəzi əməliyyatları gizlədir. |
| Flutter, məlumat bütövlüyü və QA | 6/10 | Sandıqda təkrar ödəniş qorunur. Nəticə ayrı yazılardan asılıdır. |
| Beş persona | 6/10 | Qısa məşq rahatdır. Növbəti addım, rekord və böyük şrift çətinlik yaradır. |
| **Ümumi** | **60/100** | Dörd qrupun bərabər çəkili ekspert qiyməti. Testlərin keçmə faizi deyil. |

**Metod.** Üç paralel kod icmalı, 13 peşəkar baxış, 5 simulyasiya olunmuş persona, ayrıca Flutter sınaqları. Bunlar canlı müsahibələr deyil. SubjectsScreen xaricində 17 əsas ekran sinfi, ayarların iki rejimi, avatar, demo və əlavə pəncərələr yoxlanıb. Qalereyada 43 görünüş, hər biri 320 × 640 ölçüdə açıq 1×, tünd 1,5× və tünd 2× mətnlə göstərilir. Aşağıdakı nömrələr qalereya sırasıdır.

**Sərhədlər.** Aktiv asılılıqlar koddan izlənib. Görüntülər lokal kataloq, test hesabı, paketdəki şriftlər və nümunə nəticələrlə çəkilib. Bəzi pəncərələr ayrıca açılıb. Daşmalar qeydə alınıb. 11 fayldan seçilmiş 40 mövcud test keçib. İkinci cihaz, canlı giriş, push çatdırılması, ödəniş, ekran oxuyucusu və bütün şəbəkə xətaları yoxlanmayıb. Hüquqi sənədlərdə yerli xülasə göstərilib. Test mühitində sistem emojilərinin kvadrat görünməsi tətbiq xətası sayılmayıb.

## 2. İlk beş düzəliş və qəbul sınaqları

### 1 · P1 · Test nəticəsini mövzunun tamamlanmasından ayırın

**Təkrarlandı · 1–3.** İnformatika → Say sistemləri → birinci test → 5/5. Nəticə “Növbəti mövzunu seçə bilərsən” deyir. Xəritə 100%, iki ulduz və bağlı növbəti mövzu göstərir. Seçici yenə ilk testi təklif edir. Status inProgress, ulduzlar [3, 0] oldu. Faiz maksimumdan, ulduzlar yuvarlaq ortadan, keçid hər testdən ən az bir ulduz almaqdan hesablanır.

**Qəbul.** İlk uğurdan sonra “1/2 test keçildi · İkinci testə başla” görünsün. İkinci testdən 2/5 alanda həmin test təklif olunsun, 3/5 alanda keçid açılsın. Son mövzuda fənnin yekunu göstərilsin. Təkrar girişdə açılış mükafatı təkrarlanmasın. Lokal kataloq locked statusu yaratmır, ekrandakı kilidi kontroller görə bilmir. Hər ikisi vahid açılma qaydasını oxusun.

[Nəticə](../lib/features/quiz/quiz_result_screen.dart#L189) · [Hesablama](../lib/data/mock/mock_catalog_repository.dart#L137) · [Seçici](../lib/features/topics/widgets/quiz_picker_sheet.dart#L41) · [Kilid](../lib/features/topics/topics_screen.dart#L342) · [Açılma hadisəsi](../lib/features/topics/topics_controller.dart#L67)

### 2 · P1 · Nəticənin saxlanma yerini düzgün göstərin

**Kod üzrə.** Hesab seçimində saxlanma vədi demo OTP göstəricisindən asılıdır. Aktiv giriş API ilədir, nəticə və pul kisəsi cihazdadır. Başqa cihazda nəticənin bərpası təmin edilmir. Rekord əvvəl yaddaşda dəyişir, sonra beş ayrı yazı gedir. Son yazı alınmasa nəticə açılmadan sayğac dəyişə bilər. Yazı nasazlığı ayrıca yaradılmayıb.

**Qəbul.** Hazırda “Məşq nəticələrin bu cihazda saxlanır” yazın. Cəhdə sabit ID verin, nəticə və sayğacları bir əməliyyatda saxlayın. Xətada cavablar qalsın və “Yenidən saxla” görünsün. Son yazı qəsdən dayandırılanda təkrar cəhd yalnız bir nəticə, beş cavab və bir XP artımı versin. Hesabda saxlanma vədi ikinci cihazda bərpadan sonra qaytarılsın.

[Asılılıqlar](../lib/main.dart#L40) · [Vəd](../lib/features/auth/auth_choice_screen.dart#L94) · [Yazılar](../lib/data/mock/local_progress_repository.dart#L95) · [Son cavab](../lib/features/quiz/quiz_controller.dart#L239) · [Keçid](../lib/features/quiz/quiz_screen.dart#L161)

### 3 · P1 · XP və nailiyyətlər üçün vahid qayda yaradın

| Hadisə | Müşahidə | Qəbul meyarı |
|---|---|---|
| Eyni 5 suallıq test iki dəfə | Sınaqda 10 gündəlik cavab və 1 fərqli test. Kod üzrə iki 5/5 cəhdi uğurla saxlanarsa +100 XP. | “Cavab sayı”, “Fərqli testlər” və “Təkrar” ayrı göstərilsin. Təkrarın XP qaydası əvvəlcədən açıqlansın. |
| Lentdə düzgün cavab | +5 XP yalnız ekranın vəziyyətindədir. Profil dəyişmir. | Hesaba yazılmadan xal göstərilməsin. Hər hesab və sual üçün ən çox bir dəfə +5 yazılsın. |
| Test ustası | 3 aktiv fənn, 9 mövzu, 10 fərqli test, 50 sual. Medal 50 fərqli test istəyir. | Kataloqa uyğun hədəf seçin və ya 50 tamamlanmış cəhdi ayrıca sayıb şərti belə yazın. |
| Həftəlik reytinq | İki fərqli test cəhdindən sonra açılır. Nümunə etiketi var, həftəlik xal ümumi XP-dən götürülür. | Həftəlik XP tarixli hadisələrdən gəlsin. Həftə dəyişəndə yalnız həftəlik sayğac sıfırlansın. |

[Test sayı](../lib/data/mock/local_progress_repository.dart#L78) · [XP](../lib/features/quiz/quiz_screen.dart#L221) · [Lent](../lib/features/feed/feed_question.dart#L21) · [Medal](../lib/features/profile/profile_achievements.dart#L52) · [Profil](../lib/features/profile/profile_screen.dart#L78) · [Reytinq](../lib/data/mock/mock_leaderboard_repository.dart#L30)

### 4 · P1 · Günlük hədəf, seriya və sandıq qaydalarını uzlaşdırın

**Təkrarlandı · 4, 26–27.** 10 cavabdan sonra gündəlik və hədəf sandıqları ayrı-ayrı 10 sikkə verdi. Balans 20 oldu. Hədəf 30-a dəyişəndə həll sayı 10, hədəf sandığı alınmış qaldı. Başlıq hər iki tapşırığı tamamlanmış göstərdi. Profil cari hədəfi oxuyur və 10/30 hesablayır.

**Kod üzrə.** Giriş və gecəyarısı yoxlaması seriyanı artırır. Təbrik isə hər gün məşq edildiyini deyir. Həftəlik zolaq cari seriyadan çıxarılır. Yerli rekord ayrıca saxlanmadığı üçün fasilədən sonra maksimum və medal itə bilər. Mövzu sandığı +25, bir günlük bərpa −20 sikkədir. Balans yoxlaması və təkrar ödənişdən qorunma mövcuddur.

**Qəbul.** Mükafat alınmış günün hədəfini saxlayın, “Yeni hədəf sabahdan qüvvəyə minəcək” göstərin. Giriş bonusunu məşq seriyasından ayırın. Məşq seriyası ilk tamamlanan məşqlə artsın və tarixçə saxlanılsın. 7 gün məşq, 1 gün fasilə, 20 sikkə ilə bərpa, yenidən açılış sınağında yalnız bir ödəniş olsun, əvvəlki medal itməsin.

[Tapşırıq](../lib/features/rewards/rewards_screen.dart#L90) · [Profil](../lib/features/profile/profile_screen.dart#L66) · [Giriş](../lib/app/hazirol_app.dart#L87) · [Pul kisəsi](../lib/data/mock/local_reward_repository.dart#L139) · [Rekord](../lib/features/profile/profile_screen.dart#L172) · [Mətn](../lib/features/rewards/demo/highlights.dart#L28)

### 5 · P1 · Böyük mətndə itən əməliyyatları bərpa edin

| 320 × 640 · qalereya | 1,5× | 2× | Düzəliş |
|---|---:|---:|---|
| 5 · [Bölmə icmalı](../lib/features/topics/topics_screen.dart#L110) | 50 px aşağı | 295 px aşağı | Sürüşən məzmun və hündürlüyə uyğun panel |
| 6 · [Mövzular](../lib/features/topics/topics_screen.dart#L393) | 57 px sağa | 116 və 48 px sağa | İstiqamət və statistikanı iki sətrə bölün. Geri düyməsini sabit saxlayın. |
| 7 · [Şifrə bərpası](../lib/features/auth/forgot_password_screen.dart#L76) | Daşma qeydə alınmadı | 69 px aşağı | Formanı sürüşən edin. Klaviatura açıq olanda düyməni yoxlayın. |

**Qəbul.** Hər üç ölçüdə son sətrə və düyməyə çatmaq mümkün olsun. [Təhlildə cavablar](../lib/features/quiz/widgets/review_question_card.dart#L215) üçün Text.rich və ya sistem textScaler tətbiq edin. [Nəticə vaxtı](../lib/features/quiz/quiz_result_screen.dart#L417) adi ölçüdə də kəsilir. 70 saniyə üçün “1:10” göstərin.

## 3. Ekranlar üzrə əlavə rəylər

P1 istifadəçinin nəticəsinə, əsas əməliyyata və etimada birbaşa təsir edir. P2 istifadəyə mane olan, alternativ yolu olan və ya gözləntini pozan problemdir. P3 görünüş və dil yaxşılaşdırmasıdır. Qalereya sırası eyni ekranın fərqli vəziyyətlərini də əhatə edir.

| Qalereya | Ekran | Müşahidə və növbəti addım |
|---|---|---|
| 9–10, 17 | Qarşılama, ilkin suallar, istiqamət | P2 · “Sənə uyğun öyrənmə yolu” vədi var. Aktiv istiqamət yalnız Magistraturadır. Üç sualdan məcmu faiz ötürülür, səhv mövzular sonrakı məşqə daşınmır. İlkin yoxlamanı ayrıca adlandırın, ən azı bir zəif mövzuya keçid verin. Bir seçim varsa dəyişmə panelini məlumat kimi göstərin. |
| 11–13 | Hesab seçimi, giriş, qeydiyyat | P1 · Saxlanma vədini düzəldin. P2 · Yeni hesabın ilkin 30 XP hədiyyəsini düzgün cavab bonusundan ayırın. Mövcud hesabla girişdə əvvəlki XP, bildiriş və hədəf seçimlərinin taleyini əvvəlcədən bildirin. Girişdə uzun sahə ipucu 2× ölçüdə kəsilir, sabit etiket əlavə edin. |
| 14, 7 | Kod və şifrə bərpası | P2 · Yenidən göndərmə sayğacı ilk göndərişdən sonra 0-dır. Təsdiq və təkrar göndərmə ayrı bayraqlarla işləyir. Eyni vaxtda iki sorğunu bağlayın, kodun vaxtını ilk göndərişdən göstərin. E-poçt yoxlamasını qeydiyyatla eyniləşdirin. Demo kod sətrində ayrıca 76 px daşma var, canlı giriş variantına aid deyil. |
| 15–16 | İstifadə qaydaları və məxfilik | P2 · Boş məzmun və 404 zamanı yerli xülasə tam sənəd başlığı ilə təqdim olunur. Xülasəni işarələyin, tam sənədə keçid və təkrar cəhd verin. |
| 18–20, 23 | Test seçimi, sual, səhv izahı, çıxış | Variant kartları və addımlı izah məşqə uyğundur. P2 · Hər cəhddə eyni sıra gəlir. İlkin yoxlamadakı ardıcıllıq və ikilik say sistemi sualları dərsdə eynilə təkrarlanır. Alternativ sual və ya sabit cavab ID-si ilə qarışdırma tətbiq edin. Hazırkı rejimi məşq kimi adlandırın. Vaxtlı rəsmi imtahan uyğunluğu bu auditdə təsdiq edilməyib. |
| 21–22 | Nəticə və təhlil | P2 · 3/5 = 60%, 1 ulduz, +30 XP. Səhvlər əvvəlcədən süzülür. “İzi ilə təkrar” izah siyahısını, “Yenidən işlə” bütün testi açır. “2 səhvi yenidən həll et” əlavə edin. Qəbul meyarı yalnız səhv sualların gəlməsi və yeni nəticənin əvvəlki səhv ID-ləri ilə müqayisəsidir. |
| 24–27 | Tapşırıqlar, gündəlik və hədəf sandığı | P2 · İki növ sandığın rəng və görünüşü fərqlidir, mükafat məbləği aydındır. 2× ölçüdə “Tapşırıqlar” və bölmə adı sözün ortasında bölünür. Taymeri aşağı keçirin, maskotu kiçildin. “Açmaq üçün basıb saxla” ilə yanaşı əlçatan qısa əməliyyatı qoruyun. |
| 28–29 | Reytinq, liqa və kubok | P2 · Açılma şərtində “2 fərqli test” yazın. Eyni testi iki dəfə həll edən şəxs hazırda 1/2 görür. Nümunə etiketi faydalıdır. Böyük mətndə rəqib adları bir neçə hərfə qədər qısalır. Adı ayrıca sətirə çıxarın. |
| 30–31 | Mağaza, Plus və inventar | P2 · Plus kartında “Tezliklə” yalnız detallarda aydın olur. İnventar da təqdimat mərhələsindədir. Hələ aktiv olmayan faydanı əvvəlcədən işarələyin. Mövcud sikkə istifadəsini və 20 sikkəlik bərpa şərtini göstərin. Alış sınağı aparılmayıb. |
| 32–36 | Lent, hekayə, bildiriş, paylaşım, dost profili | P1 · “Dost tap” bildirişləri açır və oxunmuş sayır. Profil axtarışına yönəldin. Paylaşımın göndərilmədiyi yalnız alıcı seçiləndən sonra deyilir. Nümunə rejimini hərəkətdən əvvəl açıqlayın. P2 · Hekayəyə görünən pauza əlavə edin. Lentdəki 7 günlük XP nümunə məlumatdır. |
| 37–39 | Profil, QR, dost axtarışı | P2 · Profil izləmələri cihazda, lent izləmələri ekran yaddaşındadır. Vahid istifadəçi ID-si və ortaq siyahı işlədin. QR və kopyalama ümumi ünvana aparır. “Tətbiqi paylaş” yazın və ya dəvət edən profilə aparan keçid yaradın. |
| 8, 40 | Nailiyyətlər və avatar | P1 · Əlçatmaz medal və rekordun itməsi yuxarıda göstərilib. P2 · Redaktəni geri alma və çıxış təsdiqi yaxşıdır. Palitrada sıra nömrəsini rəng adı və seçili vəziyyətlə əvəz edin. Kilidli geyimə lazım olan XP səsli oxunsun. |
| 41–42 | Ayarlar və xatırlatmalar | P1 · Başlanğıcda Firebase aktivdirsə icazə soruşulur, lakin hazırkı konfiqurasiyada seçim lokal qalır, push tokeninin sinxronizasiyası söndürülüb. İlkin tanışlıqla ayarlardakı vədləri uyğunlaşdırın. Aktivləşdirmə, icazə rəddi, göndəriş və söndürmə real cihazda yoxlanmadan gündəlik çatdırılma vədi verməyin. |
| 43 | Mükafat demosu və kolleksiyalar | P3 · Yalnız debug rejimindədir. Sınaq balansı ayrıdır. Nümunə bonuslarını real mükafat siyahısına daxil etməyin. Demo testlərində səhnələrin təkrar oynadılması yoxlanıb. |

**Əlavə kod sübutları** — [ilkin XP](../lib/features/onboarding/onboarding_controller.dart#L74), [hesab birləşməsi](../lib/data/api/api_auth_repository.dart#L802), [OTP](../lib/features/auth/verify_otp_screen.dart#L120), [sənəd xülasəsi](../lib/features/auth/widgets/legal_document_sheet.dart#L54), [suallar](../lib/data/mock/mock_seed_data.dart#L114), [testin sırası](../lib/data/mock/mock_quiz_repository.dart#L8), [ulduzlar](../lib/data/models/quiz_result.dart#L104), [Plus](../lib/features/shop/shop_screen.dart#L175), [dost axtarışı](../lib/features/feed/feed_screen.dart#L83), [paylaşım](../lib/features/feed/feed_screen.dart#L136), [QR](../lib/features/profile/profile_invite.dart#L9), [izləmə](../lib/features/profile/profile_friends.dart#L131), [bildiriş icazəsi](../lib/core/network/push_notifications.dart#L35), [token](../lib/data/api/api_auth_repository.dart#L1084), [demo](../lib/features/profile/more_screens.dart#L171).

## 4. Komissiyanın 13 baxışı

| Sahə | Nəticə |
|---|---|
| Cavid · Məhsul | Əsas göstərici həftə ərzində yeni mövzunu keçən və ya əvvəlki səhvini düzəldən tələbə sayı olsun. |
| Teymur · Tamlıq | 50 test medalı, ikinci testə keçid və lentdəki mükafat buraxılışdan əvvəl həll olunmalıdır. |
| Elmir · Satış | Plus üçün pulsuz məşqdən fərqli konkret fayda göstərin. Sikkə xərcləməyə hazırda ən aydın nümunə seriya bərpasıdır. |
| Şahin · Marketinq | Yalnız aktiv istiqamətləri və işləyən funksiyaları tanıdın. Məşqi kəsən reklam müşahidə edilmədi. Kampaniya keçidləri yoxlanmayıb. |
| Səbinə · Dəstək | Ayarlarda yardım və nəticə itəndə müraciət yolu əlavə edin. İstifadəçi saxlanmış son cəhdi görməlidir. |
| Fuad · Böyümə | Dost axtarışı, dəvət və izləmə bir-birini tamamlamalıdır. QR ilə tətbiqə daxil olan şəxs dəvət edəni tapa bilməlidir. |
| Kamran · Dizayn | İzi, kartlar və basılan düymələr vahid üslub yaradır. Böyük şriftdə geniş başlıqları və yanaşı statistikanı şaquli yerləşdirin. |
| Günel · Təhsil | Testi təkrar əzbərləmək ilə səhvi düzəltməyi ayrı ölçün. 5 suallıq testdə 3, 4 və 5 düzgün cavab uyğun olaraq 1, 2 və 3 ulduz verir. Bu qaydanı başlamazdan əvvəl göstərin. |
| Zaur · Əlçatanlıq | [Yaşıl düymədə ağ mətn](../lib/core/design_system/widgets/tactile_button.dart#L167) təqribən 2,09:1, ağ fonda boz mətn 3,79:1 kontrast verir. Normal yazı üçün hədəfi 4,5:1 götürün. Yaşıl səthdə tünd mətn sınayın. |
| Nərgiz · Dil | “Coin”, “coinə” və “sikkə”ni birləşdirin. “Giriş seriyası” və “məşq seriyası” ayrı mənaları ifadə etsin. İlk istifadədə XP-ni “təcrübə xalı” kimi açıqlayın. |
| Rəşad · Flutter | Mövzu kilidi, hədəf və mükafat hesablamasını müxtəlif ekranlarda təkrarlamaq əvəzinə vahid vəziyyətdən oxuyun. |
| Fərid · Məlumat bütövlüyü | Hesab dəyişəndə həll, XP və balansın eyni hesaba yazıldığını yoxlayın. Lokal XP həqiqi yarış və alış üçün etibarlı mənbə hesab edilməməlidir. |
| Orxan · QA | 320 × 640, 2× mətn, gecəyarısı, ikiqat toxunuş, yaddaş xətası və hesab dəyişikliyini davamlı sınaqlara daxil edin. |

## 5. Beş persona üzrə ssenari

- **Aysel · 6/10.** Qısa fasilədə 5 sual əlverişlidir. İki səhvi ayrıca yenidən həll etmək üçün yol çatışmır. Abituriyent istiqaməti aktiv deyil.
- **Murad · 5/10.** Dövlət qulluğu bağlıdır. Magistratura məşqinin rəsmi imtahan rejimi ilə qarışdırılmaması vacibdir.
- **Leyla · 6/10.** 100% ilə bağlı mövzunun yanaşı görünməsi hazırlığı izah etməyi çətinləşdirir. “İki testdən biri keçilib” daha məlumatlıdır.
- **Tural · 7/10.** Sandıq, liqa və haptika maraqlıdır. Profilə düşməyən +5 XP və həftəlik xalların mənbəyi rəqabətə inamı azaldır.
- **Nigar · 6/10.** Tünd mövzu rahatdır. 2× rejimdə icmal, bərpa forması və kiçik qalan cavab sətirləri əsas maneədir.

## 6. Buraxılış üçün son yoxlama

1. Yeni hesabda ilkin üç sualı bitir. Başlanğıc XP-ni, diaqnostik faizi və günlük məşq sayını ayrıca göstər.
2. İki testli mövzuda birincini tam, ikincini əvvəl zəif, sonra uğurla bitir. Kilid və nailiyyət yalnız uyğun anda dəyişsin.
3. Beş cavabdan sonra yaddaş yazısını dayandır. Bərpa zamanı cəhd və XP iki dəfə yazılmasın.
4. Hədəfə çat, iki sandığı aç, 10-dan 30-a keç, tətbiqi yenidən aç. Profil və tapşırıqlar razılaşsın. Gecəyarısı yeni hədəf başlasın.
5. Həftə dəyişəndə daimi XP və medallar qalsın. Seriya bərpasında iki sürətli toxunuş balansdan bir dəfə çıxsın.
6. 320 × 640, böyük mətn, klaviatura və ekran oxuyucusu ilə bərpa, icmal, təhlil, sandıq və çıxış əməliyyatlarını tamamla.
7. Canlı cihazda bildiriş icazəsini rədd et, sonra aktivləşdir, çatdırılmanı və söndürülməni yoxla. İkinci cihazda məlumatın saxlanma vədini müqayisə et.
