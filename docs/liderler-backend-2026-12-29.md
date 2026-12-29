# HazırOl · Liderlər üçün backend tələbləri

29 dekabr 2026 · [API müqaviləsi](../api-docs.json) · Yolların prefiksi `/api/v1`

## P0 · “Cütünü tap” hesablaşması

Mövcud iki POST əməliyyatı mobil kodda qoşuldu. Aşağıdakı davranışları test mühitində təsdiqləmək lazımdır.

1. `GET /gamification/leaderboard/weekly` cavabında pairChallenge üçün enabled, energyCost, entranceAnimationEnabled, levelXp və maxXp qaytarın. Aktiv oyunda enerji dəyəri mənfi olmamalı, səviyyə siyahısı boş qalmamalıdır. Maksimum qazanc və səviyyələr eyni qaydaya əsaslansın. Natamam konfiqurasiya ilə mobil tətbiq XP vədi göstərmir.
2. `POST /gamification/pair-challenge/attempts` sorğusu Idempotency-Key başlığı və expectedEnergyCost qəbul edir. Eyni açarla yenidən sorğuda ikinci enerji tutulmasın. Eyni istifadəçi və istiqamət üçün yarımçıq oyuna yeni açarla da davam etmək mümkün olsun. Açarın etibarlılıq müddəti sənədləşdirilsin. Dəyər dəyişəndə PRICE_CHANGED, enerji çatmayanda INSUFFICIENT_ENERGY qaytarın.
3. Start cavabında attemptId, level, chargedEnergy, energy və cards olmalıdır. Mobil uyğunlaşdırma on unikal kart və hər biri iki dəfə təkrarlanan beş tam ədəd face gözləyir. Hər face əvvəlki vurma misalı və cavabına uyğunlaşdırılır. Bu semantikanı və cütdə ID sırasının əhəmiyyətsiz olduğunu server komandası təsdiqləməlidir.
4. `POST /gamification/pair-challenge/attempts/{attemptId}/levels/{level}/complete` beş firstId və secondId cütü qəbul edir. Server hesabı, istiqaməti, səviyyəni, hər kartın yalnız bir dəfə istifadəsini və düzgün uyğunluğu yoxlasın. XP bir dəfə yazılsın. Təkrar göndərmə təsdiqlənmiş nəticəni qaytarsın.
5. Result cavabında awardedXp, attemptXp, weeklyXp, totalXp, nextLevel və növbəti cards eyni əməliyyata uyğun gəlsin. Son səviyyə üçün vahid nextLevel qaydası seçin. Mobil kod hazırda boş, sıfır və son səviyyədən bir böyük dəyərləri son kimi qəbul edir. Enerji, profil və həftəlik reytinq təkrar oxunanda nəticələr uyğun gəlməlidir.

## P1 · Reytinq

- Me üçün userId və ya Entry üçün isMe təmin edin. Hazırkı sxemdə Me.userId yoxdur. Eyni yer, XP və eyni adda identifikasiya səhvi mümkündür.
- eligible, completedDistinctQuizzes və requiredQuizzesForEligibility birlikdə qaytarılsın. Say həddə çatanda giriş bağlı qalırsa reasonCode verin. Bərabər XP zamanı mövqelərin hesablanmasını və növbəti yer üçün lazım olan XP-ni müəyyən edin.
- Me.rankTier, rankDivision və rankLabel profil ilə eyni olsun. Növbəti liqanın həddini ayrıca göstərin. İlk 10 mövqenin yüksəlmə hüququ verib-vermədiyi açıq şəkildə sənədləşdirilsin. Mövcud mobil görünüşdə “Yüksəlmə zonası” yazısı saxlanıb.
- Həftənin başlanğıcı Bakı vaxtı ilə bazar ertəsi olsun. Ötən həftənin yekun podiumu üçün istiqamət, həftə və final statusu olan cavab lazımdır. Hazırda cihaz yalnız son baxışı saxlayır.
- Bloklanmış hesablar serverdə də siyahıdan çıxarılsın. Gələcək dost reytinqi üçün tam izləmə siyahısı üzrə sıralanmış nəticə, şəxsi mövqe və səhifələmə qaytarılsın. Ümumi siyahının ilk səhifəsini filtrləmək bütün dostları əhatə etmir.

## Qəbul yoxlaması

İki ayrı test hesabı və iki cihazla yarımçıq oyun, cavabın itməsi, paralel təkrar sorğu, qiymətin dəyişməsi, həftə keçidi və istiqamətin dəyişməsini sınaqdan keçirin. Mobil sınaqlar lokal HTTP cavabları istifadə edir. Canlı hesabda enerji və XP dəyişikliyi edilməyib.
