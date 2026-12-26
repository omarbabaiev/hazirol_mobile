# Hazır Ol! • Məhsul və istifadə təcrübəsi üzrə rəy

14 dekabr 2026 · Flutter prototipi · [İzi ilə məhsul bələdçisi](hazir-ol-izi.html)

**Qərar.** İdarə olunan istifadəçi sınağına keçmək olar. Sınaqda nümunə hesablarından istifadə edin. Real hesablarla açıq buraxılışdan əvvəl giriş, kontent və balansın server tərəfindən təsdiqi tamamlanmalıdır.

Bu sənəd layihədəki `ui-ux-critique-panel` metoduna əsaslanan model qiymətləndirməsidir. Adlar 13 peşəkar baxışı və 5 fərziyyəvi istifadəçi ssenarisini ifadə edir. İnsan komissiyasının təsdiqi və ya müsahibə nəticəsi kimi təqdim edilməməlidir.

## 1. Ümumi qiymət

| Baxış | Bal | Əsas səbəb |
|---|---:|---|
| Məhsul, tamlıq, satış, reklam, dəstək və böyümə | 7/10 | İlk fayda hesabdan əvvəl görünür. Kömək, şikayət və geri qayıdış yolları tam deyil. |
| Dizayn, təhsil, əlçatanlıq və dil | 8/10 | İpucu və təkrar konkret cavaba bağlıdır. Böyük şrift və ekran oxuyucusu ilə əlavə yoxlama lazımdır. |
| Mühəndislik, təhlükəsizlik və keyfiyyət | 5/10 | Lokal axın test olunur. Hesab, vaxt və mükafatın etibarlı mənbəyi hələ serverə daşınmayıb. |
| Beş istifadəçi ssenarisinin ortası | 7/10 | 8, 7, 7, 7 və 6 bal |
| **Ümumi qiymət** | **67,5/100** | Dörd qiymətin bərabər çəkili ortası 10-a vurulub. |

Ballar prioritet seçməyə xidmət edir. 10 bal üçün istifadəçi işi başdan sona tamamlamalı, xəta olduqda bərpa yolu tapmalı və gördüyü nəticəyə etibar edə bilməlidir. Kritik risklər ümumi baldan asılı olmadan buraxılışı saxlayır.

## 2. Peşəkar baxışlar

### Məhsul, xidmət və böyümə

- **Cavid · Məhsul.** İlk dəyər anı istifadəçinin bir sualı niyə səhv etdiyini başa düşməsidir. İlk sessiyada bu izahı qeydiyyatdan əvvəl göstərmək yerindədir. İkinci sessiyada həmin bacarıq üzrə yeni sual təklif etmək faydanı ölçməyə imkan verər.
- **Teymur · Məhsulun tamlığı.** Beş vəziyyəti ayrıca qəbul sınağından keçirin. Boş başlanğıc dəsti istiqamət seçiminə qaytarır. Kataloq yüklənərkən animasiya görünür. Uğurda nəticə və növbəti addım verilir. Bağlı mövzu əvvəlki addıma bağlıdır. Kataloq xətasında isə yenidən cəhd yolu çatışmır. Profil, ana səhifə və sandıq eyni balansı göstərməlidir.
- **Elmir · Satış.** İlk izah və səhvə təkrar baxış açıq qalsın. Gələcək ödənişli paketlərə tam sınaq və müəllim təhlili daxil edilə bilər. Qiymət, müddət və ləğv şərtləri qərardan əvvəl görünməlidir. Seriya itkisini alış üçün təzyiqə çevirməyin.
- **Şahin · Marketinq.** Reklamda ardıcıllığın ilk üç ədədini və İzi ipucunu göstərmək olar. Eyni sualı açan keçid hazır olandan sonra kampaniyanı başladın. Testin ortasında reklam istifadəçinin fikrini yayındırar. Demo reytinq üzrə mükafat vədi verməyin.
- **Səbinə · Dəstək.** Ən çətin müraciətlər “Coinim haradadır?” və “Bu cavab niyə səhvdir?” olacaq. Sandıq üçün tarixçədə məbləğ, tarix və statusu, sual üçün “Uyğunsuzluq bildir” seçimini planlaşdırın. Şəxsi məlumatı yalnız istifadəçi təsdiqlədikdə göndərin.
- **Fuad · Böyümə.** İstifadəçiyə əvvəl çətin gələn mövzuda irəliləyişi paylaşmaq imkanı verin. Kartı göndərməzdən əvvəl önizləmə göstərilsin. Ad, nəticə və məktəb ilkin olaraq gizli qalsın. Dəvət imtina edilə bilən seçim olsun.

### Dizayn, təhsil və dil

- **Kamran · UI/UX.** Qarşılamada bir əsas qərar, sualda bir əməl, nəticədə bir təkrar yolu var. Gündəlik sayğac ana səhifədə görünür. Kiçik ekranlarda sandıq və mövzu kartı arasındakı diqqət bölgüsünü müşahidə edin.
- **Dr. Günel · Təhsil.** 2/3 nəticəsi həmin üç suala aiddir. Qəbul balı və fənn üzrə ümumi səviyyə kimi şərh edilməməlidir. İpucundan istifadə ayrıca qeyd edilsin. Müəllif sualın hədəf bacarığını, ikinci redaktor düzgün cavabı və yanlış variantların məntiqini yoxlasın. Vaxtlı sınaq üçün izahlar sona saxlanılsın.
- **Zaur · Əlçatanlıq.** 360×720 ölçüdə 130% şriftlə ipucu, səhv, təkrar və hesab seçimi yoxlanıb. Növbəti sınaq 200% şrift, tünd mövzu, TalkBack və VoiceOver ilə aparılsın. Seçilmiş variant, düzgün cavab və balans dəyişikliyi səsli oxunmalıdır. Hərəkəti azaldan rejimdə sandıq bir toxunuşla açılır.
- **Nərgiz · Azərbaycan dili.** Brend “Hazır Ol”, maskot “İzi”, ilk müraciət “Salam, mən İziyəm!” formasındadır. Hər ekranda eyni mənada “sual”, “məşq”, “sınaq” sözlərini ayırın. Coin ilk dəfə görünəndə “sandıqdan qazandığın və seriyanı bərpa etmək üçün xərclədiyin vahid” kimi izah edilə bilər.

### Mühəndislik və keyfiyyət

- **Rəşad · Flutter.** İlkin yoxlama və mövzu təhlili eyni cavab kartını istifadə edir. Kataloq sorğusu gecikəndə bağlanmış ekrana nəticə ötürülməməlidir. Yeni sorğu gələndə köhnə cavabın üstünə yazılmasına mane olun.
- **Fərid · Məlumat bütövlüyü.** Hazırkı giriş sınaq üçündür. Lokal şifrə saxlanması, sabit OTP və yeni e-poçta avtomatik giriş real buraxılışa keçməməlidir. Balans, gün sərhədi və bir dəfə alınan mükafat serverdə hesablanmalıdır.
- **Orxan · QA.** Yoxlamaya sıfır cavab, 3/3, ilk yanlış cavab, geri dönmə, sandığın təkrar açılması və bərpa daxildir. İki cihazda eyni vaxtda açılış, gecə yarısı hesab dəyişməsi və sorğu uğurlu olduqdan sonra cavabın itməsi ayrıca server sınaqlarıdır.

## 3. Beş istifadəçi ssenarisi

| İstifadəçi | Tapşırıq | Qəbul meyarı | Bal |
|---|---|---|---:|
| Aysel, 17 · abituriyent | Avtobusda bir sualı başa düşmək | Hesab açmadan ipucu və izahı tapır, çıxanda nə itəcəyini bilir. | 8 |
| Murad, 24 · dövlət qulluğuna hazırlaşan hüquqşünas | İşdən sonra sakit məşq | Sandığı və reytinqi açmadan testə çatır. Fasilədən sonra da məşqə qayıdır. | 7 |
| Leyla, 42 · valideyn və repetitor | Şagirdlə birlikdə nəticəni anlamaq | 67%-in üç suala aid olduğunu, gündəlik 0/10-un səbəbini və növbəti mövzunu izah edir. | 7 |
| Tural, 21 · magistratura namizədi | İrəliləyişini müqayisə etmək | XP, ulduz və coin fərqini deyir. Reytinqin nümunə olduğunu görür. | 7 |
| Nigar, 19 · zəif görən istifadəçi | Axşam iri şriftlə eyni yolu keçmək | Hər düyməni oxuyur və rəngə baxmadan düzgün cavabı müəyyən edir. Cihaz sınağı hələ lazımdır. | 6 |

## 4. Buraxılış üçün ilk beş iş

1. **Kritik · Hesab** — `lib/main.dart:18`, `lib/data/mock/mock_auth_repository.dart:129`. Real quruluşda API repozitoriyasını qoşun. Sınaq girişini ayırın. Uğursuz giriş sessiya yaratmamalı, lokal yaddaşa şifrə yazılmamalıdır.
2. **Kritik · Balans** — `lib/data/mock/local_reward_repository.dart:135` və `:154`. Mükafat və bərpa əmrlərinə təkrar sorğuda dəyişməyən identifikator verin. Server hesab üzrə əməliyyatı bir dəfə təsdiqləsin və yekun balansı qaytarsın. İki cihazda eyni sandıq yalnız bir dəfə ödənilsin.
3. **Vacib · Tədris planı** — `lib/data/mock/mock_catalog_repository.dart:14`. Aktiv istiqamət üzrə fənn, mövzu və testləri yükləyin. İstiqamət dəyişəndə köhnə tövsiyələri silin. Hər dəst müəllim yoxlamasından keçsin.
4. **Vacib · Xəta və bərpa** — `lib/features/subjects/subjects_controller.dart:27`. Yükləməni xəta və boş nəticə ilə birlikdə idarə edin. Son etibarlı siyahını saxlayın, yenidən cəhd verin, ekran bağlananda köhnə sorğunu etibarsız sayın.
5. **Yaxşılaşdırma · Uzunmüddətli təkrar** — `lib/data/mock/local_progress_repository.dart:95`, `lib/features/quiz/quiz_review_screen.dart:26`. Səhv cavabın sual kodunu, bacarığını və tarixini hesab üzrə saxlayın. Növbəti sessiyada eyni bacarıq üçün fərqli sual təklif edin. Nəticəni əvvəlki cəhddən ayrı ölçün.

**Yoxlama qeydi.** Dəyişiklikdən sonra 23 Flutter testi keçib. Dart analizi xəbərdarlıq göstərməyib. Bu yoxlamalar real API, fiziki cihaz və istifadəçi müşahidəsini əhatə etmir.
