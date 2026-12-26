# Hazır Ol · İlk açılışdan ana ekrana

## 1. Qiymətləndirmə

13 mütəxəssis rolu və 5 istifadəçi personası üzrə modelləşdirilmiş baxışdır. Canlı müsahibə, müstəqil ekspert səsverməsi və konversiya statistikası yoxdur. Sübutlar əvvəlki iki Duolingo videosu, Hazır Ol kodu və 390 × 844 ölçüdə açıq və tünd rejimdə Flutter test görüntüləridir. Sınaq hesabı və OTP lokaldır. Əvəzləyici şriftə görə tipoqrafiya və ikonların piksel dəqiqliyi qiymətləndirilməyib.

| Şura | Bal |
|---|---:|
| Məhsul, tamlıq, satış, reklam, dəstək və böyümə | 7/10 |
| Dizayn, təhsil, dil və əlçatanlıq | 8/10 |
| Mühəndislik, təhlükəsizlik və QA | 7/10 |
| Persona ortalaması | 7,6/10 |
| Bərabər çəkili ümumi keyfiyyət | 74/100 |

Duolingo oxşarlığı üçün yalnız müqayisə edilən hissələri götürdüm. Açılış 18/20, maskot və dialoq 18/20, seçim kartları 17/20, keçidlər 16/20, ana səhifənin quruluşu 9/20. Cəmi 78/100. Videoda tam OTP axını və cihazın titrəməsi görünmədiyi üçün onlara oxşarlıq balı verilməyib.

## 2. Komissiyanın rəyləri

### Məhsul, satış və dəstək

- Cavid · Məhsul. Üç sual vədi aydındır. İlk suala qədər beş toxunuş lazımdır. İstiqamət ekranını saxlayıb aktiv kartı birbaşa səviyyəyə keçid et.
- Teymur · Tamlıq. Xatırlatma seçimi saxlanır, həmin ekran bildiriş göndərilmədiyini bildirir. İşlək olana qədər addımı ötür. Məqsədin və XP-nin qeydiyyatdan sonra qorunduğunu real hesabla sına.
- Elmir · Satış. İstifadəçi ilk faydanı ödənişsiz görür. Bu axında ödəniş təklifi əlavə etmə.
- Şahin · Marketinq. Üç bağlı kart aktiv məhsulu kölgədə qoyur. Magistraturanı böyük saxla, üçünü eyni ekranda yığcam “Tezliklə” bölməsinə keçir.
- Səbinə · Dəstək. Kod gəlmədikdə ünvanı dəyişməyi aydın göstər. Qeydiyyata qayıdan istifadəçinin nəticəsini saxla.
- Fuad · Böyümə. İlk uğuru ana ekranda davam etdir. Nəticədən sonra ilk dərsə başlama faizini ölç. İndilik paylaşma istəyi əlavə etmə.

### Dizayn, təhsil və dil

- Kamran · UI. Nümunədə cari dərs yolun mərkəzində seçilir. Bizdə bənövşəyi banner, Başla və üç fənn kartı rəqabət aparır. Bannerlə Başla düyməsini bir kartda birləşdir.
- Günel · Pedaqogika. Hər fənnə bir sual tam hazırlıq səviyyəsi demək deyil. “İlk məşqdə 2/3” göstər və səhv mövzudan bir qısa məşq təklif et.
- Zaur · Əlçatanlıq. Düzgün cavabda işarə ilə mətn birlikdədir. Tünd rejimdə bənövşəyi nəticə yazısını açıq lavanda et. 200% şrift və VoiceOver ilə ayrıca yoxla.
- Nərgiz · Dil. “3 istiqamət” əvəzinə “3 fənn”, “Nə öyrənmək istəyirsən?” əvəzinə “Magistraturaya hazırlaşaq?” yaz. XP-ni ilk dəfə “təcrübə xalı” kimi izah et.

### Mühəndislik və QA

- Rəşad · Flutter. 1580 ms-lik keçiddə cavab kartları son 20%-də gəlir. Mətnə toxunuşla yazını tamamlamaq imkanı ver. Geriyə dönəndə yazını təkrarlama.
- Fərid · Məlumat bütövlüyü. Cari tətbiq API girişini lokal tərəqqi ilə birləşdirir. Eyni hesabda təkrar giriş, başqa cihaz və OTP uğursuzluğunda XP-nin itirilməsi və iki dəfə verilməsini yoxla. Demo OTP real server sınağı deyil.
- Orxan · QA. Kiçik ekran, klaviatura, şəbəkə itkisi, təkrar toxunuş və yarımçıq sandıq açılışına ayrıca sınaq ver. Haptik impulsların gücünü real iPhone və Android-də müqayisə et.

## 3. Persona ssenariləri

| Persona | Bal | Ehtiyac |
|---|---:|---|
| Aysel | 7 | Qısa fasilədə ilk suala daha tez çatmaq |
| Murad | 7 | Mətn animasiyasını keçmək, səsi və titrəməni ayrıca söndürmək |
| Leyla | 8 | 100%-in üç suala aid olduğunu anlamaq |
| Tural | 9 | Seriyanı toxunuşla hiss etmək və XP-ni ana ekranda görmək |
| Nigar | 7 | Tünd rejimdə nəticəni rahat oxumaq, böyüdülmüş mətndə düyməyə çatmaq |

## 4. Prioritetlər

1. P0 · lib/features/onboarding/onboarding_flow_screen.dart — _ReminderStep üçün işlək bildiriş yoxdursa qeydiyyata birbaşa keç. Geri düyməsi nəticəyə qayıtsın.
2. P0 · lib/features/subjects/subjects_screen.dart — İlk səhv mövzunu nəticədən ana ekrana ötür. Bir əsas düymə həmin dərsi açsın. Səhv yoxdursa növbəti mövzunu seç.
3. P1 · lib/features/onboarding/onboarding_flow_screen.dart — _TrackStep daxilində üç bağlı kartı saxla, aktiv karta toxunmaqla irəliləməyə imkan ver. İlk suala beş əvəzinə dörd toxunuşla çat.
4. P1 · lib/features/onboarding/onboarding_flow_screen.dart — _ResultPillBox daxilində düzgün cavab sayını önə çıxar, tünd rejimdə rəqəmlərin kontrastını artır.
5. P1 · lib/features/auth/verify_otp_screen.dart — Yanlış kod, yeni kod və ünvan düzəlişindən sonra nəticənin və hədəfin saxlandığını real sınaq hesabı ilə təsdiqlə.

İlk ölçüləcək göstəricilər BAŞLA-dan ilk cavaba qədər median vaxt, nəticədən qeydiyyata keçid və ana ekrandan ilk dərsə başlama payıdır. Hazırkı ballar bu göstəricilərin əvəzi deyil.
