# HazırOl · Lent auditi

28 dekabr 2026 · Mobil tətbiq, sosial məhsul məntiqi və canlı OpenAPI

**Qərar — növbəti buraxılışdan əvvəl gündəlik sualın kimliyini və “İzlədiklərim” siyahısını düzəldin.** Backend komandası eyni vaxtda iki ziddiyyətli sxemi real cavablarla tutuşdursun. Yeni sosial funksiyaların ilk məqsədi dostun nailiyyətini görmək, onu təbrik etmək və yenidən məşqə qayıtmaq olsun.

## Nə yoxlanıldı

- Duo komissiyasının meyarları üzrə, sosial məhsul məntiqi üzrə və mobil–backend uyğunluğu üzrə üç müstəqil AI rəyi. Ballar ekspert qiymətləndirməsidir, istifadəçi araşdırmasının nəticəsi deyil.
- Mövcud 179 test keçdi. [Əlavə 10 sınaqdan](../tool/audit/lent_test.dart) 2-si keçdi, 8-i eyni problemləri iki icrada göstərdi. Yeni sınaqlar Flutter-in API ilə işləyən ekranını idarə edir, server cavablarını sınaq üçün qurulmuş repozitoriya verir. Fiziki cihazda yoxlanmayıb. Statik analiz seçilmiş fayllarda problem tapmadı.
- [Canlı OpenAPI](https://api.hazirol.az/v3/api-docs) HTTP 200 qaytardı. Sessiyasız GET /api/v1/social/feed?size=1 sorğusunun cavabı 401 oldu. Backend mənbə kodu və iki sınaq hesabı əlçatan deyildi. Canlı hesaba yazı sorğusu göndərilmədi. Real paylaşımların formatı, XP hesablanması və iki hesab arasında sinxronlaşma açıq qalır.
- İstehsal tətbiqi API qolunu seçir (`lib/main.dart:78,97`, `lib/features/feed/feed_screen.dart:70–72`). `test/feed_screen_test.dart:8–16` isə demo ekranını açır və hər iki rejimdə tünd mövzunu seçir. Demo paylaşım, təkrar həll və hekayə testlərini API funksiyalarının sübutu saymaq olmaz.

## Duo komissiyası · 62/100

Yeddi sahənin bərabər çəkili ortası 62-dir. Yalnız Lentlə əlaqəli keçidlər qiymətləndirilib. Duolingo sütunu dizayn meyarını göstərir.

| Sahə | HazırOl | Duolingo meyarı | Bal və status | Sübut |
|---|---|---|---|---|
| Naviqasiya | Lent bir toxunuşla açılır, arxa planda da yüklənir | Qayıdanda aktual məzmun | 75 🟡 | lib/core/navigation/app_shell.dart:131–135, F:88–106 |
| Tədris yolu | İzahdan sonra məşqə keçid yoxdur | Növbəti faydalı addım | 45 🟡 | F:692–724 |
| Sual | Variantlar, nəticə və izah var, cavab başqa karta keçə bilir | Hər sualın ayrıca vəziyyəti | 65 🔴 | F:392–403,603–615 |
| Oyunlaşdırma | Bonus XP və düzgün cavab görünür | Tək mükafat və sinxron sayğaclar | 70 🔵 | F:616–631,710–718 |
| Dizayn və əlçatanlıq | Semantika, azaldılmış animasiya var, hekayə daşır | İri yazı və hərəkətə nəzarət | 70 🟡 | F:234–248,559–576,799–817 |
| Sosial | Təbrik və profil var, izlənilənlər itə bilir | İzləmə, nailiyyət, təbrik və geri keçid | 60 🔴 | P:243–262,392–400 |
| Məlumat bütövlüyü | Təbrik ID ilə, sual indekslə yenilənir | Köhnə cavab yeni məlumatı dəyişməməlidir | 49 🔴 | F:135–167,398–403 |

**Sübut açarı** · F = [api_feed_view.dart](../lib/features/feed/api_feed_view.dart), P = [profile_friends.dart](../lib/features/profile/profile_friends.dart), R = [api_social_repository.dart](../lib/data/api/api_social_repository.dart), T = [lent_test.dart](../tool/audit/lent_test.dart). Rəqəmlər sətirləri göstərir.

**Saxlanmalı güclü tərəflər** · Təbrik sorğusu gözlənərkən təkrar toxunuş bir sorğu yaradır (T:235). Cavabdan sonra “Yoxla” itir (T:247). Bildirişlər Bakı vaxtı ilə qruplaşır, yükləmə alınmayanda təkrar cəhd var (`lib/features/feed/activity_view.dart:124–131`, F:848–869). Günün sualı və izahı imtahan hazırlığı üçün məqsədli fərqdir. Bu iki uğurlu UI sınağı serverin ikiqat XP vermədiyini sübut etmir.

## Təkrarlanan səkkiz nasazlıq və qəbul meyarları

| Prioritet | Sınaqda addımlar və nəticə | Düzəliş və gözlənən davranış | Sübut |
|---|---|---|---|
| 🔴 P0 | A sualına cavab göndər → yenilə → B görünsün → A cavabı gəlsin. B başlığı qalır, B sualı itir. | Kartı postId və questionId ilə açarla. Cavabı hər iki ID üzrə uyğunlaşdır. A lentdən çıxıbsa B dəyişməsin. XP yenilənməsini kartın ömründən ayır. | F:392–403,542–546,607–628 · T:148 |
| 🔴 P0 | A-da seçim et → B ilə əvəzlə. Seçim etmədən B-nin “Yoxla” düyməsi aktivdir. | Sual dəyişəndə seçim və gözləmə vəziyyəti sıfırlansın. Yeni seçimədək göndəriş bağlı qalsın. | F:603–609,681–695 · T:137 |
| 🔴 P0 | Aysel izlənilir, Murad təklif edilir → Dost tap → İzlədiklərim. Aysel görünmür. | İzlənilənlərin tam modellərini ayrıca saxla və səhifələ. İlk 100 nəticənin uzunluğunu ümumi say götürmə. Xətanı boş siyahıdan ayır. | P:243–262,392–400,451–454 · T:127 |
| 🟡 P1 | “Daha çox göstər” → yenilə → gecikmiş köhnə səhifə gəlir. Köhnə kart yeni lentə əlavə olunur. | Yeniləmədə sorğu versiyasını dəyiş. Yalnız cari versiya və uyğun kursorun cavabını qəbul et. | F:94–147 · T:204 |
| 🟡 P1 | Səhifələr [1] və [1,2] gəlir. 1 iki dəfə görünür. | ID üzrə ardıcıllığı qoruyaraq birləşdir. Boş və ya təkrar kursorda dövrəni dayandır. | F:135–147,407–416 · T:164 |
| 🟡 P1 | Dörd oxunmamış bildiriş var → Lent yenilənir, bildiriş xidməti xətaya düşür. Nişan itir. | Son uğurlu sayı saxla. Sıfırı yalnız uğurlu cavabdan qəbul et. Hekayələr üçün də son uğurlu siyahını qoru. | F:100–118 · T:174 |
| 🟡 P1 | “ay” → Aysel → “ra” sorğusu uğursuz olur. Aysel yeni sorğunun altında qalır. | Köhnə nəticəni təmizlə, eyni axtarışı təkrarlamaq imkanı ver. | P:284–310 · T:222 |
| 🟡 P1 | 320×568 ekran, 2× şrift → həftəlik XP hekayəsi. Testdə 309 piksel daşma var. | Mətni sürüşdürülən et, ikonu mövcud hündürlüyə uyğunlaşdır. Bağlama və keçid düymələri əlçatan qalsın. | F:774–817 · T:185 |

## Backend ilə uyğunluq

[Layihədəki OpenAPI](../api-docs.json) 205, canlı sənəd 232 yol təsvir edir. İstifadəçiyə aid 12 sosial yolun 13 HTTP əməliyyatı və ayrıca açıq profil əməliyyatı iki sənəddə eynidir. İstinad edilən modellər ayrıca yoxlanıldı. Mobil yollar `lib/core/network/api_constants.dart:177–194`, metodlar R:401–546.

| Əməliyyat qrupu | Nəticə |
|---|---|
| GET feed, POST posts/{postId}/answer | cursor, size və selectedLabel uyğundur. Cavab sxemləri aşağıdakı iki P0 yoxlamasını tələb edir. |
| POST posts/{postId}/kudos | kudosByMe və kudosCount uyğundur. Serverdə vəziyyəti əksinə çevirən əməliyyatdır. Cavab itdikdə avtomatik təkrar əvəzinə postun cari vəziyyətini oxu. |
| GET stories, POST stories/{storyId}/seen | Qrup, müəllif və hekayə strukturu uyğundur. Bağlamadan sonra seen yazısının tamamlanması ayrıca yoxlanmalıdır. |
| GET activity, POST activity/read | page və size var. “Hamısını oxunmuş say” çağırışı hadisə ID-si və zaman sərhədi almır. |
| GET suggestions, users/search, users/{userId}/followers və following | Axtarış ən azı iki simvol, siyahılar səhifələnir. Təkliflər izlənilənlərin tam siyahısını əvəz etmir. |
| POST və DELETE users/{userId}/follow, GET /api/v1/gamification/users/{userId}/public | Metodlar uyğundur. FollowView.followingCount kimin sayıdır, iki hesabla təsdiqlənməlidir. P:332 cari istifadəçinin sayı kimi göstərir. |

**🔴 P0 · Sənəddə təsdiqlənmiş iki problem**

1. Canlı `FeedView.items[]` və `PostModerationView.items[]` eyni `Post` sxeminə bağlıdır. Orada authorId, authorName, questionId, postedAt, hiddenAt var. Mobil tətbiq və yerli Post isə author, dailyQuestion, kudosByMe, createdAt gözləyir (R:180–196). Canlı sxem olduğu kimi gəlsə müəllif “İstifadəçi” olur, profil keçidi və sual itir. Backend sənədində FeedPost və ModerationPost ayrı adlandırılsın.
2. Hər iki sənəddə `DailyQuestionView.options[]` ödəniş planının `Option` sxeminə bağlanıb. target, timing, credit əvəzinə mobil label və text oxuyur (R:82–91,123–126). DailyQuestionOption sxemi və düzgün nümunə verilsin. Boş və təkrarlanan seçim kodlarını mobil qəbul etməsin.

Hər iki halda avtorizasiyalı, şəxsi məlumatlardan təmizlənmiş real JSON nümunəsini mobil parser və OpenAPI ilə yoxlayın. Sxemdəki səhv serverin həmin formatda cavab verdiyini göstərmir. Admin modelini təxminlə mobil modelə çevirməyin.

## Kod baxışından əlavə qərarlar

| Prioritet | Əlavə et və ya dəyiş | Çıxar və ya təxirə sal | Sübut |
|---|---|---|---|
| 🔴 P0, şəkilli sual verilirsə | imageUrl göstər, yükləmə xətasında təkrar cəhd ver. Şəkil vacibdirsə cavabı gözlət. | Natamam sualı birdəfəlik cavablandırma riski | R:125, F:664–690 |
| 🟡 P1 | İzlə və izləməni dayandır əməliyyatlarını istifadəçi ID-si üzrə növbələ. Dəyişiklikdən sonra Lent, hekayələr və Profil yenilənsin. | Öz profilində “İzlə”, profil yüklənməyəndə köhnə məlumata əsaslanan aktiv düymə və səssiz xəta | P:193–201,313–341, F:328,494–497,926–953,987–994 |
| 🟡 P1 | Bildirişləri səhifələ. Görünən hadisələr üçün ID və ya zaman sərhədi ilə oxunma təklif et. Təbrik → post, izləyici → profil, medal → medal. Silinmiş post üçün aydın mətn ver. | İlk 50-ni açanda bütün tarixi oxunmuş saymaq. Hazırda postId olsa da yalnız müəllif açılır. | F:848–865, R:296,450–467, lib/features/feed/activity_view.dart:104–115 |
| 🟡 P1 | İlk baxılmamış hekayədən başla, əvvəlki/növbəti və sıra göstəricisi qoy. Sistem Geri və X eyni nəticəni versin. | Hər hadisəyə alov ikonu, yalnız irəli keçid, seen tamamlanmamış tam yeniləmə | F:190–199,744–817, lib/features/feed/feed_stories.dart:115–125 |
| 🟡 P1 | Auditoriyanı izah et, bloklama, səssizə alma və şikayət imkanları planlaşdır. Bloklama lent, axtarış, hekayə və bildirişlərdə serverdə tətbiq edilsin. | Moderasiya hazır olanadək açıq şərh və şəxsi mesajlar | P:348–351, R:396–546. Canlı sənəddə admin paylaşımı gizlədə bilir, istifadəçi üçün sosial bloklama və şikayət yolu görünmür. |
| 🟡 P1 | Uzun lentdə kartları göründükcə qur. Əsas lenti hekayə və bildiriş cavablarından müstəqil göstər. Taba qayıdanda köhnə məlumatı yenilə, mövqeyi qoru. | Sonsuz böyüyən Column və səhifə xətasını gizlədən boş catch | F:94–106,135–147,261–264,389–417 |
| 🟢 P2 | Nailiyyət üçün “Təbrik et”, sualdan sonra “Məşqə davam et” → Fənlər. Dəqiq mövzu keçidi üçün topicId lazımdır. “İzləyicilər” sayına siyahı, followsMe ilə “Səni izləyir” əlavə et. | Təsdiqdən əvvəl uğur titrəyişi, təbrik sayına görə XP vermək ideyası | F:463–466,550–579,692–724, P:105–108, R:76–77,512–523 |

## Buraxılışdan əvvəl iki hesabla qəbul sınağı

1. A və B fərqli sayda insan izləsin. A, B-ni axtarıb izləsin. Təkliflərdən B çıxsa da siyahıda qalsın. A-nın izlədikləri və B-nin izləyiciləri bir artsın. Yenidən girişdə də eyni görünsün.
2. B nəticə qazansın. A-nın lentində bir kart görünsün. A iki dəfə sürətlə toxunsun. B bir təbrik alsın. Təbriki geri götürəndə say bərpa olunsun. B bildirişdən düzgün paylaşıma keçsin.
3. A izləməni dayandırsın. B-nin yalnız izləyicilər üçün məzmunu və hekayəsi yeniləmədən sonra görünməsin. Admin gizlətdiyi kart köhnə kursorla qayıtmasın. Eyni cihazda hesab dəyişəndə əvvəlki şəxsin məlumatı qalmasın.
4. Eyni sınaq hesabında iki cihazdan günün sualına cavab verin. İlk düzgün cavab üçün XP fərqi bonus qədər, səhv üçün sıfır olsun. Gecikmə, təkrar sorğu, yenidən giriş və Bakı vaxtı ilə gecə yarısı keçidini yoxlayın. Profil, gündəlik hədəf və reytinq razılaşdırılmış qaydalara uyğun olsun.
5. 51-dən çox bildirişlə, oxuma zamanı yeni bildiriş gələndə və internet kəsiləndə sayı müqayisə edin. Hekayənin 24 saatlıq sərhədini, böyük şrifti və ekran oxuyucusunu real cihazda yoxlayın.

Məhsul nəticəsini qiymətləndirmək üçün ilk izləmədən sonra dost kartı görənlərin payını, təbrikdən sonra məşqə başlayanların payını və boş Lent hallarını izləyin. Səhv siqnalları kimi təkrar kartları, uğursuz izləmə sorğularını və cavabların uyğunsuzluğunu ayrıca sayın.

## Təkrar icra

Flutter 3.27.3. Birinci komanda yalnız audit üçündür və hazırkı versiyada səkkiz uğursuz sınaq qaytarır. Düzəlişlərdən sonra həmin sınaqları əsas test qovluğuna köçürmək olar.

```sh
flutter test --no-pub -r expanded tool/audit/lent_test.dart
flutter test --no-pub -r expanded test/feed*test.dart test/api_repositories_test.dart test/loading_states_test.dart test/profile_screen_test.dart test/learning_integrity_test.dart test/push_notifications_test.dart
dart analyze tool/audit lib/features/feed lib/data/api/api_social_repository.dart lib/features/profile/profile_friends.dart
```
