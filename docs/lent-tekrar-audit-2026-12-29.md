# HazırOl · Lent üzrə təkrar komissiya

29 dekabr 2026 · [İlk audit](lent-audit-2026-12-28.md) · [Backend üçün ayrıca iş siyahısı](lent-backend-2026-12-29.md)

**Qərar** · İlkin auditdə sınaqla təkrarlanan səkkiz mobil nasazlığın hamısı aradan qaldırıldı. Mobil sınaqlar keçir. Serverdə məxfilik, oxunma sərhədi və XP üzrə qəbul sınaqları açıqdır. Canlı buraxılış üçün həmin nəticələr ayrıca alınmalıdır.

## Duo komissiyasının rəyi

Duo meyarları, sosial məhsul məntiqi və backend inteqrasiyası üzrə üç müstəqil AI baxışı aparıldı. Yeddi meyarın bərabər çəkili qiyməti 62-dən 86-ya yüksəldi. Bu qiymət kod baxışını ifadə edir. Rəydən sonra aşağıda göstərilən əlavə düzəlişlər edildi və testlər təkrar icra olundu. Qiymət sonradan artırılmadı.

| Sahə | Əvvəl → sonra | HazırOl-da dəyişiklik və Duo meyarı | Status və sübut |
|---|---|---|---|
| Naviqasiya | 75 → 84 | Lent seçiləndə yüklənir. Köhnə səhifədə oxu mövqeyi saxlanır. Postdan sistem Geri və bağlama düyməsi siyahıya qaytarır. | 🟢 F:115–185,425–468 |
| Tədris yolu | 45 → 80 | Cavabdan sonra “Məşqə davam et” Fənlərə keçir. Mövzuya birbaşa keçid üçün topicId lazımdır. | 🔵 F:1055–1063 |
| Sual | 65 → 90 | Sual və variant şəkilləri, gecikmiş cavabın ID üzrə yoxlanması, şəbəkə xətasından sonra yenidən oxuma | 🟢 F:346–390,937–1053, R:133–148 |
| Oyunlaşdırma | 70 → 86 | Təbrik yalnız server təsdiqindən sonra uğur effekti verir. XP və statistika kart bağlansa da həmin hesab üçün yenilənir. | 🟡 F:311–403,785–790. İki cihazda bir bonus təsdiqlənməlidir. |
| Əlçatanlıq | 70 → 92 | İlk baxılmamış hekayə, əvvəlki və növbəti düymələri, növə uyğun ikon, sürüşən mətn, könüllü avtomatik keçid və fasilə | 🟢 S:58–110,187–268 |
| Sosial funksiyalar | 60 → 85 | Ayrı izləmə siyahıları, qarşılıqlı izləmə, profil, təbrik, səssizə alma, lokal bloklama, şikayət | 🟡 P:113–124,255–345,420–492, C:14–146. Qarşılıqlı bloklama üçün server lazımdır. |
| Məlumat bütövlüyü | 49 → 85 | Səhifələr unikal ID ilə birləşir. Köhnə sorğular nəzərə alınmır. Qismən bildiriş siyahısı avtomatik tam oxunmuş sayılmır. | 🟡 F:178–309, A:58–159. Yeni hadisələrin oxunma sərhədi serverdə həll olunmalıdır. |

F = [Lent](../lib/features/feed/api_feed_view.dart), R = [API](../lib/data/api/api_social_repository.dart), S = [Hekayələr](../lib/features/feed/social_stories.dart), P = [Dostlar](../lib/features/profile/profile_friends.dart), C = [Lent ayarları](../lib/features/feed/social_controls.dart), A = [Bildirişlər](../lib/features/feed/activity_view.dart).

## Hadisələr üzrə sınaq nəticələri

| Axın | Təkrar yoxlama |
|---|---|
| Sualda seçim → yeni sual → köhnə cavab | Yeni sual seçimsiz qalır. Əvvəlki cavab onu əvəz etmir. |
| Göndəriş → bağlantı kəsilir → yeniləmə alınmır | Eyni əməliyyat dərhal təkrarlanmır. Uğurlu oxunuşdan sonra server nəticəsi görünür. |
| Təkliflərdə olmayan şəxsi izlə → İzlədiklərim → izləməni dayandır | Şəxs öz siyahısında görünür. İzləmə dayandırıldıqda yeniləmə alınmasa da kart gizlənir. |
| Eyni post iki səhifədə → köhnə kursor gecikir | Təkrar və köhnə səhifənin kartları əlavə olunmur. |
| Axtarış → yeni sorğu uğursuz olur | Əvvəlki nəticələr yeni sorğunun altında qalmır. |
| Bildiriş xidməti dayanır → bərpa olunur | Son uğurlu say qorunur. Boş siyahıda lazımsız oxuma sorğusu getmir. |
| 51+ bildiriş → təbrik → post → Geri | Səhifələmə, təkrar cəhd, itmiş post üçün izah və siyahıya qayıdış yoxlandı. İzləmə profilə, tanınan medal və nailiyyət öz detalına açılır. |
| Hekayə → 320×568 ekran, ikiqat yazı ölçüsü → sistem Geri | Daşma təkrarlanmadı. Baxış sorğuları tamamlandıqdan sonra hekayələr yenilənir. |
| Səssizə al → geri qaytar → hesab dəyiş | Cihazdakı filtr hesablar arasında qarışmır. Şikayət sorğusunda səbəb, istifadəçi və paylaşım ID-ləri var. |

Təkrar baxışdan sonra əlavə olaraq profil ID-si, düzgün cavab və seçim kodlarının uyğunluğu yoxlanır. Profil məlumatı köhnə avatarı əvəz edir. Bloklama nəticəsində boşalan siyahı üçün ayrıca izah var. Demo profildə eyniadlı nümunə gizlədilir. Real istifadəçilər ID ilə fərqləndirilir.

## Testlər və sərhədlər

- Flutter 3.44.0 ilə seçilmiş 230 test keçdi. Buraya əvvəlki 10 sınağı da ehtiva edən [19 Lent yoxlaması](../tool/audit/lent_test.dart), [HTTP müqaviləsi](../test/social_contract_test.dart), [bildirişlər](../test/activity_paging_test.dart), [hekayələr](../test/social_stories_test.dart) və [sosial profil](../test/profile_social_test.dart) daxildir. Yoxlanmış fayllarda statik analiz təmizdir.
- Layihənin tam icrasında 529 test keçdi, 4 uğursuz nəticə qaldı. İki ChunkyProgressBar testi iki mətn nüsxəsi gözləyir, hazırkı komponent bir mətn çəkir. DiamondSheet testi “90 almaz” gözləyir. StreakIconController sınağı cari konstruktor və metodlarla kompilyasiya olunmur. Bu sahələr Lent dəyişikliyinə daxil edilmədi. Dörd yeni HTTP sınağı sonrakı seçilmiş icraya daxildir.
- API sınaqlarında idarə olunan HTTP və repozitoriya cavabları istifadə olundu. Fiziki cihazda və iki avtorizasiyalı hesabla canlı dövrə yoxlanılmadı.
- Bloklama və səssizə alma həmin hesabın bu cihazdakı görünüşünə aiddir. Şikayət dəstək xidmətinə gedir. Bildirişdəki köhnə post səhifələrlə axtarılır. Mükafat detalları mövcud kataloq adı ilə uyğunlaşdırılır. İzlənilənlər və izləyicilər üzrə mətn filtri yüklənmiş səhifələrə tətbiq edilir.

## Növbəti qəbul mərhələsi

**P0** · Real feed və answer JSON nümunələrini OpenAPI ilə tutuşdurun. Eyni sualın iki cihazdan həllində yalnız bir bonus yazıldığını təsdiqləyin. Bloklanmış hesabın serverdə qarşılıqlı görünürlüğünü və push qaydalarını tətbiq edin.

**P1** · Hadisə ID-si ilə oxunma sərhədi, birbaşa post sorğusu, sabit mükafat identifikatorları, izləmə siyahılarında server axtarışı və idempotent təbrik əməliyyatları əlavə edin.

**P2** · Mövzu ID-si ilə məşqə daha dəqiq keçid verin. Real cihazda VoiceOver və TalkBack ilə yoxlayın.

```sh
flutter test --no-pub -r expanded test/feed*test.dart test/activity_paging_test.dart test/social_*test.dart test/profile_social_test.dart test/profile_screen_test.dart test/loading_states_test.dart test/api_repositories_test.dart test/onboarding_auth_flow_test.dart test/push_notifications_test.dart test/learning_integrity_test.dart
```
