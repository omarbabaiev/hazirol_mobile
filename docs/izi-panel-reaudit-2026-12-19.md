# Hazır Ol · Komissiyanın təkrar qiymətləndirməsi

19 dekabr 2026 · [İlk audit](izi-panel-audit-2026-12-18.md) · Magistratura · Ana ekran qiymətləndirilməyib

## 1. Nəticə

**79/100 · Əvvəl 60/100.** Əsas məşq axını yaxşılaşıb. Tam buraxılışdan əvvəl həftəlik xal, liqa, fənnin yekunu və profil sınağı uzlaşdırılmalıdır.

| Qrup | Əvvəl | İndi | Qiymətin səbəbi |
|---|---:|---:|---|
| Məhsul, tamlıq, satış, marketinq, dəstək və böyümə | 5 | 8 | Növbəti addım və cihazda saxlanma aydındır. Kataloq, sosial funksiyalar və satış məhduddur. |
| Dizayn, təhsil, əlçatanlıq və dil | 7 | 8 | Əvvəlki daşmalar aradan qalxıb. Yekun mesajları və iri mətnlə oxunaqlılıq tam həll edilməyib. |
| Flutter, məlumat bütövlüyü və QA | 6 | 8 | Cəhd və mükafatların təkrar yazılması qorunur. Açıq reytinq köhnə qala bilir. |
| Beş persona | 6 | 7,6 | Məşq rahatlaşıb. İki personanın istiqaməti bağlı qalır. |

Dörd qrupun bərabər çəkili ortası 7,9/10. Bu ekspert qiymətidir. Üç müstəqil kod icmalı, 13 ixtisas baxışı və beş simulyasiya olunmuş persona istifadə olunub. Canlı müsahibə aparılmayıb.

### Əvvəlki beş əsas irad

| Mövzu | Vəziyyət | Sübut |
|---|---|---|
| Testdən mövzuya keçid | Qismən həll edilib | 5/5 nəticə ilə 1/2 görünür. İkinci testdə 2/5 keçid açmır, 3/5 açır. Son testdə səhv qalanda fənnin yekun xəbəri itir. |
| Nəticənin saxlanması | Əsas ssenari keçdi | Cihazda saxlanma açıqlanır. Yazı xətası və paralel təkrardan sonra 1 cəhd, 5 cavab, 50 XP. Həqiqi qorunan yaddaşın nasazlığı ayrıca sınaqdan keçməyib. |
| XP və medallar | Qismən həll edilib | Eyni testi iki dəfə işləmək 10 cavab, 1 fərqli test, 2 cəhd verir. Gündə ilk düzgün cavab +10 XP, lent sualı bir dəfə +5 XP verir. Əlçatmaz 50 fərqli test tələbi əvəzlənib. Həftə dəyişəndə açıq reytinqdə köhnə xal görünür. |
| Hədəf, seriya və sandıqlar | Keçdi | Sandıqdan sonra 10-dan 30-a dəyişiklik ertəsi gün tətbiq edilir. Giriş seriyanı artırmır. 7 məşq günü, bir günlük fasilə və bugünkü məşqdən sonra iki bərpa sorğusu yalnız bir dəfə 20 coin tutur. Bərpadan sonra rekord 9 gündür. |
| Böyük mətn | Əvvəlki daşmalar bağlanıb | Mövzu, icmal və şifrə bərpasında əvvəlki Flutter daşmaları təkrarlanmadı. Vaxt 1:10 görünür. 2× ölçüdə bəzi sözlər hələ bölünür. |

### Ekranlar üzrə yoxlama

| Qalereyada sıra | Sahə | Qərar |
|---|---|---|
| 1–3, 5–6, 18–23 | Mövzular, seçim, sual, izah, çıxış, nəticə və təhlil | Növbəti test seçilir, səhv ID-ləri ayrıca işlənir. Səhv məşqi nəticəni və XP-ni dəyişmir. İlkin nəticənin bütün cavablarına qayıdış itir. |
| 4, 24–27, 43 | Tapşırıqlar, sandıqlar və demo | Alınmış hədəf sabitdir, təkrar ödəniş qorunur. Demo ayrıca sınaq rejimidir. |
| 7, 11–16 | Hesab seçimi, giriş, qeydiyyat, OTP, bərpa, qaydalar və məxfilik | İlk göndərişdə sayğac var. Yenidən göndərmə təsdiqlə toqquşmur. Xülasə və yükləməni təkrarlamaq görünür. Canlı sənədin tamlığı təsdiqlənməyib. |
| 8, 37–40 | Profil, nailiyyətlər, QR, dostlar və avatar | Doqquz nailiyyətin hər birində üç pillə var. Palitra adları və kilid şərtləri əlavə olunub. QR sayt üçündür. Profil sınağında uyğunsuzluq qalır. |
| 9–10, 17 | Qarşılama, diaqnostika və istiqamət | İlkin XP izahı, səhvə uyğun əlavə sual və aktiv istiqamət paneli var. 2× ölçüdə istiqamət sualında söz ortadan bölünür. |
| 28–29 | Reytinq, liqa və kubok | İki fərqli test şərti aydındır. Həftə sərhədi və medalın xal mənbəyi açıq qalır. |
| 30–31 | Mağaza, Plus və inventar | “Tezliklə” əvvəlcədən görünür. 20 coinlə bərpa izah edilir. Satış aktiv deyil. |
| 32–36 | Lent, hekayə, bildiriş, paylaşım və dost profili | Axtarış və izləmə birləşdirilib, pauza və paylaşım seçimi var. Nümunə məlumatlar ziddiyyətlidir. |
| 41–42 | Ayarlar və xatırlatmalar | İcazə seçim zamanı soruşulur. Bakı vaxtı ilə saat 20:00 planı var. Platforma sınaqları simulyasiyadır. Real çatdırılma yoxlanmayıb. |

## 2. Şuranın rəyləri

- **Cavid** — İlk tam testdən ikinciyə keçid aydındır. Kursun son addımını da eyni dəqiqliklə göstərmək lazımdır.
- **Teymur** — 3 fənn, 9 mövzu, 10 test və 50 sual mövcuddur. Təkrar üçün ayrıca məşq faydalıdır.
- **Elmir** — Plus və inventarın statusu aydındır. Ödənişə hazırlıq barədə qərar vermək olmur.
- **Şahin** — Qarşılamada aktiv kataloqun sərhədini daha erkən göstərmək lazımdır.
- **Səbinə** — Son nəticə və yardım mövcuddur. Paylaşım pəncərəsi müraciətin dəstəyə çatdığını təsdiqləmir.
- **Fuad** — Dost axtarışı düzgün yerə aparır. QR dəvət edənin profilini açmır.
- **Kamran** — İzi kartları, hərəkətli sandıqlar və düymələr uyğundur. 2× ölçüdə QR əməliyyatlarını alt-alta yerləşdirmək lazımdır.
- **Günel** — Səhvlər üzrə məşq işləyir. Balın dəyişməyəcəyini başlamazdan əvvəl bildirin.
- **Zaur** — Yaşıl düymədə tünd mətn yaxşılaşıb. Qırmızı #FF4B4B fonda ağ mətn təxminən 3,3:1 kontrast verir. Normal mətn üçün 4,5:1 hədəfinə çatmır.
- **Nərgiz** — “Fərqli test” və “təkrar” ayrılıb. “Nə öyrənmək istəyirsən?” başlığını böyük mətndə söz bölünmədən yerləşdirin.
- **Rəşad** — Reytinqi yeniləyən açara həftənin başlanğıcını da daxil edin.
- **Fərid** — [Qorunan yaddaş](../lib/data/repositories/key_value_store.dart#L97) yazı xətasını çağırana qaytarmır. Profilin saxlanmasını tətbiqi bağlayıb açmaqla ayrıca sınayın.
- **Orxan** — Profilin uzun sınağını kopyalama, izləmə və medal yoxlamalarına bölün.

## 3. Persona qiymətləri

| Persona | Bal | Səbəb |
|---|---:|---|
| Aysel | 7/10 | Qısa səhv məşqi əlverişlidir. Abituriyent istiqaməti bağlıdır. |
| Murad | 6/10 | Dövlət qulluğu aktiv deyil. Magistratura məşqi onun əsas ehtiyacını qarşılamır. |
| Leyla | 9/10 | 1/2 keçid, rekord və sabahkı hədəf daha aydındır. |
| Tural | 8/10 | Təkrar XP və sandıqlar ardıcıldır. Reytinq həftə dəyişəndə çaşdırır. |
| Nigar | 8/10 | İcmal və bərpa sürüşür. Bəzi düymələrdə sözlər bölünür. |

## 4. Növbəti beş düzəliş

1. **Açıq reytinqi vaxtında yeniləyin.** [Reytinq](../lib/features/leaderboard/leaderboard_screen.dart#L83) üzrə bazar 23:59-da mənbə və ekran 60 XP idi. Bazar ertəsi 00:00-da mənbə 0, ekran 60 oldu. Yenidən açıldıqda 0 göründü. Həftə dəyişən kimi ekranı təzələyin.
2. **Fənnin yekununu düzgün göstərin.** [Nəticə](../lib/features/quiz/quiz_result_screen.dart#L255) səhvsiz cavabı yekun üçün şərt qoyur. Tamamlanmış fənn və 60% ilə qurulan sınaqda yekun mesajı görünmədi. 3/5 və 4/5 üçün də yekunu və səhv məşqini birlikdə göstərin.
3. **Liqa meyarlarını uyğunlaşdırın.** [Medal](../lib/features/achievements/achievement_store.dart#L333) ümumi XP-ni, [liqa başlığı](../lib/features/leaderboard/leaderboard_screen.dart#L214) həftəlik XP-ni oxuyur. 250 ümumi və 0 həftəlik XP zamanı Gümüş medalı ilə Bürünc liqanın fərqini izah edin və ya medalı faktiki əldə olunmuş liqadan hesablayın.
4. **Profilin yoxlamasını bərpa edin.** [Profil testi](../test/profile_screen_test.dart#L69) kopyalama təsdiqini tapmadı. Mübadilə buferinə uğurlu cavab verən sınaqda təsdiq göründü, sonrakı “İlk test” axtarışı keçmədi. Yeni medal siyahısını sürüşdürərək elementə çatmağı yoxlayın. Real cihazda kopyalamanın pozulduğu sübut olunmayıb.
5. **Nümunə məlumatı vahid mənbədən verin.** [Lent](../lib/features/feed/feed_screen.dart#L127) Aysel üçün 30 gün, Murad üçün birincilik yazır. [Reytinq](../lib/data/mock/mock_leaderboard_repository.dart#L20) Aysel üçün 14 gün, Murad üçün 540 XP, lider üçün 940 XP göstərir.

### Sınaq sərhədləri

Yoxlama zamanı iş qovluğunda yeni nailiyyət və bildiriş kodu göründüyünə görə ekranlar və testlər yenidən işə salındı. Son əsas seçimdə 84 sınaqdan 83-ü keçdi. Buraya 12 vizual sınaq və bir diaqnostik müşahidə daxildir. Vizual sınaqların ayrıca xəta qeydlərində daşma aşkarlanmadı. Həftə keçidi və yekun mesajı müşahidələri testin keçid şərti deyildi. Əlavə üç interfeys sınağı keçdi. Flutter analizi irad göstərmədi.

Qalereya 320 × 640 ölçüdə 43 görünüşü açıq 1×, tünd 1,5× və tünd 2× mətnlə müqayisə edir. Yerli test hesabı istifadə edilib. Sistem emojiləri test mühitində kvadrat görünə bilər. Canlı OTP, ödəniş, ikinci cihaz, real bildiriş çatdırılması və ekran oxuyucusu qiymətləndirilməyib.
