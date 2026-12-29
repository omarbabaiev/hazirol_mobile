# HazırOl • Liderlər tabının Duo auditi

29 dekabr 2026 · **63/100** · Buraxılışdan əvvəl “Cütünü tap” oyununda XP və enerji hesablaşması düzəldilməlidir.

## 1. Qiymətləndirmə

| Meyar | Bal | Əsas səbəb |
|---|---:|---|
| Naviqasiya | 78 | Kiliddən Fənlərə dönüş var, rəqibin profilinə keçid yoxdur |
| Öyrənmə yolu | 72 | İki fərqli test prinsipi var, server həddi istifadə edilmir |
| Məşq | 42 | Oyun səviyyəsi yalnız ekranda artır |
| Oyunlaşdırma | 53 | Yüksəlmə zonası və XP ilə liqa dəyişməsi ayrı qaydalardır |
| Dizayn və əlçatanlıq | 82 | Vizual bölgü və yüklənmə vəziyyətləri var |
| Sosial imkanlar | 54 | Dostlar üzrə ayrıca sıralama və açıq profil çatışmır |
| Məlumat bütövlüyü | 60 | Yeniləmə xətası görünməyə bilər, bəzi göstəricilər lokal hesablanır |

Sadə orta ekspert qiymətidir. Real istifadəçi davranışı ölçülməyib. Yoxlama mobil kodu, [canlı OpenAPI sənədini](https://api.hazirol.az/v3/api-docs) və avtomatlaşdırılmış testləri əhatə edir. Serverin daxili hesablaşması, real hesab və fiziki cihaz yoxlanmayıb.

## 2. Saxlanmalı tərəflər

- Bakı vaxtı ilə həftənin dəyişməsi, podium və şəxsi irəliləyiş bildirişləri.
- İlk yükləmə üçün skelet görünüşü, xəta olduqda təkrar sorğu və aşağı çəkərək yeniləmə.
- Hesab və istiqamət dəyişəndə köhnə sorğuların nəticələrinin rədd edilməsi.
- Siyahıda yer almayan istifadəçinin mövqeyini ayrıca göstərmək imkanı.

## 3. Müqayisə

Qısa fayl yolları lib/features/leaderboard qovluğuna aiddir. Duo sütunu dizayn meyarıdır.

| Sahə | HazırOl | Duo meyarı | Status | Sübut |
|---|---|---|---|---|
| Mükafat | 1080 XP lokal düsturla göstərilir | Təsdiqlənmiş qazanc | 🔴 | pair_challenge.dart:11–14,157–160,175–181 |
| Giriş | Lokal 2 test həddi | Dəqiq qalan hədəf | 🟡 | leaderboard_screen.dart:181–182,251,356–362,725 |
| Liqa | İlk 10 və ümumi XP | Eyni yüksəlmə qaydası | 🟡 | leaderboard_screen.dart:34,378–394,478,556 |
| Sosial | Ad, avatar və XP | Rəqibi tanımaq, dostlarla müqayisə | 🟢 | leaderboard_screen.dart:590–680 |
| Podium | Ötən həftənin cihazda saxlanan nəticəsi | Yekun və aralıq nəticənin fərqləndirilməsi | 🟡 | podium.dart:96–100, lib/features/world/recap.dart:179–220 |
| İmtahan | Fərqli testlərlə giriş | Faydalı təlimə təşviq | 🔵 | leaderboard_screen.dart:810–824 |

## 4. Addım-addım yoxlama

1. **Fənlər → iki fərqli test → Liderlər.** Mobil tətbiq iki test tamamlanmadan sorğu göndərmir. Canlı həftəlik API təsvirində hazırda eyni hədd var. Server eligible=false və lokal say 2 olduqda qalan say ən azı 1-ə yuvarlaqlaşdırılır. İstifadəçi eyni anda 2/2 və əlavə test tələbi görə bilər. Bu, koddan çıxarılan sərhəd ssenarisidir.
2. **Liderlər → Cütünü tap → beş uyğunluq → növbəti səviyyə.** Doqquz səviyyə üçün 60–180 XP hesablanır. İlk girişdə 15 enerji yoxlanılır. Qələbə yalnız level dəyişənini artırır. Başlama və tamamlama sorğuları yoxdur. Ekran yenidən açıldıqda səviyyə 1-dən başlayır. Mövcud testlər düyməni və enerji keçidini yoxlayır, serverdə XP artımını yoxlamır.
3. **Həftəlik sıra → ilk 10 → liqa.** Zona şəxsi həftəlik yerə, liqa isə ümumi XP-yə bağlıdır. Serverdən gələn myRankTier və myRankLabel başlıqda tətbiq edilmir. Profil ilə Liderlər eyni hesab üçün fərqli liqa göstərə bilər. İlk 10-un avtomatik yüksəlməsini təsdiqləyən qayda açıq API sxemində görünmür.
4. **Siyahı → aşağı çək → şəbəkə xətası.** Mövcud siyahı qalır, xəta yalnız board null olduqda göstərilir. İstifadəçi köhnə nəticəni aktual saya bilər. Eyni gün rəqiblər XP qazandıqda şəxsi göstəricilər dəyişməzsə yenidən girişdə avtomatik sorğu təmin edilmir.
5. **Həftə dəyişir → ötən podium.** Son saxlanan görüntü çərşənbə günündən qala bilər. Vaxt göstərilir, lakin həftə yekunu serverdən alınmır. Başlıq və ekran həftə dəyişməsini ayrıca izləyir, paralel sorğu riski var.

## 5. Düzəliş sırası

### 🔴 P0 · XP və enerji

- **Serverlə oyunu birləşdirin.** lib/data/api/api_leaderboard_repository.dart:99–105 yalnız enabled və entranceAnimationEnabled oxuyur. energyCost, levelXp və maxXp də tətbiq edilsin. pair_challenge.dart:11–14,114,157–160,238–247 boyunca sabit məbləğlər çıxarılsın. POST /api/v1/gamification/pair-challenge/attempts sorğusuna Idempotency-Key verilsin. Düzgün cütlər POST /api/v1/gamification/pair-challenge/attempts/{attemptId}/levels/{level}/complete ilə təsdiqlənsin. Yalnız təsdiqdən sonra mükafat, enerji, profil və reytinq yenilənsin.
- **İnteqrasiya hazır olanadək** XP vədini çıxarın və ya oyunu server bayrağı ilə bağlayın. Konfiqurasiya gəlmədikdə hazırda oyun açıq sayılır. Eyni səviyyənin təkrar göndərilməsi, zəif şəbəkə, yarımçıq oyun və ikinci cihazda davam yoxlanmalıdır.

### 🟡 P1 · Biznes qaydaları və məlumat

- **Kilid.** leaderboard_screen.dart:181–182,313–320,356–362,725. Serverə qoşulan rejimdə eligible, completedDistinctQuizzes və requiredQuizzesForEligibility əsas götürülsün. Ziddiyyətli cavabda əlavə test tələb etmək əvəzinə yeniləmə təklif edilsin.
- **Liqa.** leaderboard_screen.dart:378–394, weekly_changes.dart:45–68. Profil və Liderlər eyni server pilləsindən istifadə etsin. İlk 10 yüksəlməyə zəmanət vermirsə “YÜKSƏLMƏ ZONASI” yazısını “İlk 10” ilə əvəz edin. Real yüksəlmə varsa server qaydanı, həddi və həftə sonu nəticəsini qaytarsın.
- **Sıralama.** leaderboard_screen.dart:365–369,401–430,478. me.position yoxdursa şəxsi sətrin position dəyərini indeksdən əvvəl istifadə edin. Məsələn, 1, 1, 3 sıralamasında ikinci şəxs də birincidir. entries boş, me doludursa şəxsi nəticəni saxlayın. lib/data/api/api_leaderboard_repository.dart:46–68 üçün Me.userId və ya Entry.isMe əlavə etməklə eyni adlı istifadəçiləri dəqiq ayırın.
- **Yeniləmə.** leaderboard_screen.dart:51–65,145–149,198–202,229–241,327,394 və league_header.dart:81–82. Son yenilənmə vaxtını və təkrar cəhd düyməsini göstərin. Taba dönüşdə köhnəlmiş nəticəni yeniləyin. Həftə dəyişəndə eyni vaxtda yalnız bir sorğu işləsin.
- **Podium.** leaderboard_screen.dart:215–222,370–375 və podium.dart:96–100. Yekun API cavabı əldə edilənədək “Ötən həftə son baxış” yazın. Rəsmi nəticə üçün istiqamət və həftə üzrə yekun sıralama tələb olunur.

### 🟢 P2 · Əlavələr və sadələşdirmə

- leaderboard_screen.dart:590–680. Avatar və addan açıq profilə keçid, @istifadəçi adı, blok və məxfilik qaydaları əlavə edilsin. Dostlar sıralaması tam server siyahısından hesablansın. İlk səhifəni filtrləmək düzgün mövqe verməyə bilər.
- leaderboard_screen.dart:211 və lib/data/api/api_leaderboard_repository.dart:19–26. Həftəlik görünüş əsas qalsın. Aylıq və ümumi nəticələr üçün seçim əlavə etmək mümkündür. Digər dövrlərdə həftəlik sayğac və yüksəlmə zonası gizlədilsin.
- leaderboard_screen.dart:421–445. Uzun siyahıda “Mənim yerim” keçidi və növbəti yerə çatmaq üçün XP fərqi göstərilsin. Bərabər XP qaydası əvvəlcə serverlə razılaşdırılsın.

## Test nəticəsi və sərhədlər

**184/184 seçilmiş test keçdi.** weekly_changes, learning_integrity, api_repositories, promotion_zone, pair_challenge, izi_skeleton, world və social_contract test faylları icra edildi. Liderlər qovluğu və API repozitoriyasının statik analizində problem aşkarlanmadı. Bu nəticə bütün tətbiqin sınağı deyil.

Canlı və lokal OpenAPI-də LeaderboardView, Entry, Me və PairChallengeView sxemləri eynidir. Beş reytinq dövrü və oyunun iki POST yolu canlı sənəddə mövcuddur. Əsas boşluq mobil tətbiqin bu imkanlardan tam istifadə etməməsidir. Buraxılışdan əvvəl serverdə XP-nin yalnız bir dəfə yazılması, enerji balansı, bərabər yerlər, kilid ziddiyyəti və Bakı vaxtı ilə həftə keçidi üzrə inteqrasiya sınaqları lazımdır.
