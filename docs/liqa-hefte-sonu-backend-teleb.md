# Həftəsonu liqa yüksəlişi üçün backend tələbi

İstək Bakı vaxtı ilə hər həftənin sonunda hər liqa və istiqamətdə ilk 10 yerin avtomatik növbəti liqaya keçirilməsidir. Sonuncu liqadakı istifadəçi orada qalır. Bu repozitoriyada backend mənbə kodu yoxdur. 29 dekabr 2026 tarixində canlı OpenAPI sənədində liqanın ümumi XP hədləri ilə hesablandığı qeyd edilib. Həftəsonu yüksəlişi və arxiv podiumu üçün müqavilə görünmür. Buna görə bu əməliyyatın serverdə mövcudluğu və işləməsi təsdiqlənməyib.

## Serverdə tətbiq və yoxlama

- Bakı vaxtı ilə bazar ertəsi 00:00-da əvvəlki həftəni atomik yekunlaşdırın. Uyğun iştirakçıları istiqamət və liqa üzrə ayırın, həftəlik XP-yə görə sıralayın. Bərabər XP üçün sabit və sənədləşdirilmiş ikinci sıralama qaydası təyin edin. İlk 10 yerin hər istifadəçisini bir pillə yüksəldin. Son pillədə qalanlara yeni pillə verməyin.
- Hər istifadəçi, istiqamət və həftə üçün yekunu və pillə dəyişikliyini bir dəfə tətbiq edin. Yenidən işə salınma, paralel işçi və yarımçıq əməliyyat təkrar yüksəliş yaratmamalıdır. Köhnə həftəyə gec XP gəlməsinin qaydasını müəyyən edin.
- Həftənin rəsmi başlanğıc və bitmə vaxtını, yekun statusunu, yekun ilk üçlüyü, şəxsi yeri, əvvəlki və yeni liqanı serverdə saxlayın. İkinci cihaz və yenidən quraşdırmadan sonra eyni cavab verilməlidir.
- Həftəlik reytinq cavabında promotion cutoff, eligible, həftə identifikatoru, cari rankTier, əvvəlki mövqe və əvvəlki ən yaxşı yerin semantikasını sənədləşdirin. Yüksəliş üçün unikal hadisə ID-si və oxunma statusu verin. Mövqe dəyişikliyi və ilk üçlük hadisələri üçün də stabil ID və təsdiqləmə əməliyyatı təmin edin.
- Keçmiş həftə üçün autentifikasiyalı nəticə endpointi əlavə edin. İstiqamət və həftə identifikatoru üzrə final podium, şəxsi mövqe, XP və final statusunu qaytarın. Final olmayan görüntünü yekun kimi təqdim etməyin.
- Mövcud ümumi XP-yə əsaslanan rankTier hesablanmasını yeni liqa qaydası ilə uyğunlaşdırın. Profil, reytinq və bildirişlər eyni server pilləsini oxumalıdır.

## Qəbul testləri

9, 10 və 11-ci yerləri, bərabər xalları, 10-dan az iştirakçını, son liqanı, istiqamətləri, saat sərhədini, təkrar cron əməliyyatını, gecikən XP-ni və iki cihazı sınaqdan keçirin. Cari OpenAPI sxemində Me.previousPosition, bestPositionThisWeek və promotedFromTier var. Onların həyat dövrü, hadisə identifikatoru və təsdiqi sənədləşdirilməyib. Bu sahələr həftəsonu yüksəlişinin işlədiyini sübut etmir.
