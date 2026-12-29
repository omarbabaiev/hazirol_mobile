# HazırOl Profil • Backend komandası üçün dəyişikliklər

29 dekabr 2026 · [Canlı OpenAPI](https://api.hazirol.az/v3/api-docs) və [lokal nüsxə](../api-docs.json) · Bütün yolların prefiksi `/api/v1`-dir.

Mobil kod bu repozitoriyadadır. Aşağıdakı maddələr server komandası üçün qəbul şərtləridir. Sxemdə görünən boşluqlar ayrıca göstərilib. Canlı hesabda yazma əməliyyatı aparılmayıb.

## P0 · Buraxılışdan əvvəl təsdiqlənməli davranış

### Hesab və abunəlik

- `DELETE /users/me` üçün `confirm: true` məcburi olsun. AccountDeletedView sxemində `deleted` və `hasActiveSubscription` boolean sahələrini required siyahısına əlavə edin. Silinmə tamamlananda `deletedAt` qaytarın. Boş 200, 204 və ya mətn tipli "true" mobil tətbiqdə silinmə təsdiqi sayılmır.
- Aktiv abunə olduqda `manageSubscriptionUrl` abunəliyin alındığı mağazaya aid olsun. Mobil tətbiq yalnız HTTPS üzərindən apps.apple.com/account/subscriptions və play.google.com/store/account/subscriptions ünvanlarını açır. Link olmadıqda cihaz platformasının mağazası açılır.
- Silinmə təsdiqindən sonra bütün sessiyaları bağlayın. Sorğu bitdikdən sonra şəbəkə kəsilərsə, təkrar müraciətin nəticəsini təhlükəsiz müəyyənləşdirmək üçün əməliyyat identifikatoru ilə status yoxlamasını sənədləşdirin. Bu imkan hazırkı mobil versiyada yoxdur.
- Test mühitində abunəlikli və abunəliksiz hesabı, yarımçıq cavabı və sorğu zamanı hesab dəyişməsini yoxlayın. Köhnə hesabın cavabı yeni sessiyaya təsir etməməlidir.

### Dəvət və almaz

`POST /billing/referral/apply` kod və ya tam dəvət linki qəbul edir. ReferralApplicationView.status artıq sxemdə var. Sahəni məcburi edin və endpoint təsvirini dörd nəticəyə uyğunlaşdırın.

| Status | Serverin cavabı | Mobil davranış |
|---|---|---|
| REWARDED | Balans əməliyyatı tamamlanıb. rewardDiamonds həmin istifadəçiyə yazılan müsbət tam ədəddir | Məbləğ təsdiqlənəndə göstərilir və balans yenilənir |
| PENDING | requiredTests və varsa expiresAt | İstifadəçiyə gözləmə və şərt göstərilir |
| EXPIRED | Müddət bitib | Bonus vəd edilmir |
| REJECTED | İmtina. Səbəbi fərqləndirmək üçün gələcəkdə reasonCode əlavə edilə bilər | Ümumi imtina mətni göstərilir |

Eyni istifadəçi üçün kodun təkrar və paralel tətbiqi ikinci ödəniş yaratmamalıdır. Hər iki tərəfin balansı, əməliyyat qeydi və mükafat sayğacları uyğun qalmalıdır. `GET /billing/referral` cavabında code, link, rewardDiamonds, requiredTests, invited, rewarded və rewardsRemaining aktual olsun. Sıfır qalıqla məlum olmayan qalığı ayırın. Link formatı `https://hazirol.az/i/{code}` olsun. QR ekranında şəxsi balans göstərilmir.

## P1 · Sxem və məlumat uyğunluğu

| Yol | Tələb və qəbul meyarı |
|---|---|
| PUT /users/update | UpdateUserRequest.username üçün təsvirlə sxemi uyğunlaşdırın. Dəyər veriləndə `^[A-Za-z0-9._]{3,30}$`, ad 1–60 və soyad 0–60 simvol. Təkrar ad üçün 409, format xətası üçün sahə adı qaytarın. Boş soyad əvvəlki dəyəri silməlidir. |
| GET /users/me | MyProfileView-a hasPassword boolean əlavə edin. Mobil tətbiq bunu oxuyur. Hazırda dəyər olmadıqda giriş üsulundan və cihazda saxlanan son uğurlu əməliyyatdan istifadə edir. İkinci cihazda da düzgün rejim açılmalıdır. |
| POST /auth/set-password və /auth/change-password | Birinci yol yalnız şifrəsi olmayan hesaba aiddir. İkinci yol currentPassword yoxlamalıdır. Hər iki yolda newPassword və confirmPassword eyni olmalıdır. Sxemdə hazırda minimum 1, mobil formada 8 simvoldur. Serverin qaydasını vahid şəkildə sənədləşdirin. |
| GET/PUT /notifications/preferences | study, streak, offers üçün qismən yeniləmə edin. Göndərilməyən seçimlər qorunsun. PUT 200 cavabında dəyişən boolean dəyərləri təsdiqləyin. Hamısı söndürüləndə təklif bildirişləri də dayanmalıdır. |
| GET/PUT /users/me/preferences | reminderTime üçün HH:mm, Asia/Baku. Qismən dəyişiklikdə digər seçimləri və hiddenSubjectIdsByTrack xəritəsində digər istiqamətləri saxlayın. Gündəlik bildiriş üçün remindersEnabled ilə bildiriş API-sindəki streak uyğun qalsın. Təlim görünüşündəki streak ayrıca seçimdir. Eyni xatırlatma həm cihazdan, həm serverdən iki dəfə gəlməsin. |
| GET /exam/attempts/history | Sıralama finishedAt DESC, attemptId DESC kimi sabit olsun. Hər cəhdin unikal attemptId-si və test cəhdinin quizId-si olsun. Son səhifəni qısa və ya boş massivlə bildirin. 1001+ cəhd və yeni cəhd əlavə edilərkən səhifələməni yoxlayın. |
| GET /gamification/profile | totalXp, rankLabel və nextThreshold eyni qaydaya əsaslansın. nextThreshold növbəti pillənin mütləq XP sərhədidir. Son pillədə boş ola bilər. Mobil profil rankLabel olmadıqda lokal liqadan istifadə edir. |
| GET /gamification/achievements | unlockedCount və totalCount tam ədəd olsun, 0 ≤ unlockedCount ≤ totalCount. Hazırkı OpenAPI-də AchievementsView.items bildiriş sahələri olan Item sxeminə bağlanıb. Nailiyyətə ayrıca sxem və mobil kataloqla sabit ID uyğunluğu verin. |
| GET /gamification/medals | earned siyahısında sabit medal identifikatorları qaytarın. Eyni medal təkrar hesablanmasın. |

## P2 · Təklif olunan genişləndirmələr

- Böyük tarixçələr üçün `GET /progress/overview` cavabına eyni istiqamət və dövr üzrə `totalAttempts`, `distinctQuizCount`, `repeatCount` əlavə edin. Təkrar sayı identifikasiyalı test cəhdlərinin sayından fərqli test sayını çıxmaqla hesablansın. Hazırda mobil tətbiq tarixçə səhifələrini oxuyur. Gələcəkdə həftəlik nəticələr üçün ayrıca tarix filtri tam tarixçənin yüklənməsini azaldar.
- Dost təklifləri username qaytarsın. Gizlətmə indi hesab üzrə cihazda saxlanılır. Cihazlararası sinxronizasiya istənərsə, gizlətmə və geri qaytarma əməliyyatları ilə server siyahısı əlavə edin.
- Hazırkı ixrac yalnız profil, test xülasələri və almaz balansıdır. Tam hesab arxivi üçün autentifikasiyalı ixrac əməliyyatı ayrıca planlaşdırılmalıdır.

## İnteqrasiya yoxlaması

Test mühitində iki hesab və iki cihazla dəyişiklikləri yazıb yenidən oxuyun. Oflayn dəyişiklikdən sonra yeni dəyəri saxlayın, əvvəlki sorğunu gecikdirin və nəticəni ikinci cihazda müqayisə edin. Dəvətdə dörd statusu, təkrar tətbiqi və limitin sıfırlanmasını yoxlayın. Silinmə üçün yalnız ayrılmış test hesabı istifadə edin. Avtomatlaşdırılmış mobil sınaqlarda bu əməliyyatlar lokal HTTP cavabları ilə yoxlanır.
