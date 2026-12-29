# Backend üçün tələb olunan düzəlişlər — 2026-12-25

Mənbə: canlı `https://api.hazirol.az/v3/api-docs` (205 path, OpenAPI 3.1.0) və mobil tətbiqin auditi.
Bu sənəd backend API-ləri və ayrıca idarə olunan prod admin paneli üçün tələbləri əhatə edir.

Prioritet: 🔴 P0 (istifadəçini bloklayır) · 🟡 P1 (məlumat dəqiqliyi) · 🟢 P2 (məzmun / konfiqurasiya)

---

## 1. 🔴 P0 — Yarımçıq test cəhdini bağlamaq mümkün deyil

**Problem:** `/api/v1/exam/attempts/{attemptId}` yalnız `GET` dəstəkləyir. İstifadəçi testi yarımçıq buraxıb çıxanda (və ya offline olanda `finish` alınmayanda) cəhd `IN_PROGRESS` qalır. Başqa test başladanda `POST /api/v1/exam/attempts` `409` qaytarır və istifadəçi ilişib qalır.

**Tələb olunan endpoint:**
```
POST /api/v1/exam/attempts/{attemptId}/abandon
Auth: Bearer
Body: yoxdur
200 → AttemptResponse (status = "ABANDONED")
404 → cəhd tapılmadı / başqa istifadəçiyə aiddir
409 → cəhd artıq COMPLETED
```
Qaydalar:
- İdempotent olsun (artıq `ABANDONED` olan cəhd üçün təkrar çağırış `200`).
- Vaxtlı sınaqlarda (`expiresAt != null`) ödənişli (`paymentMethod = DIAMONDS`) cəhd ləğv edilərsə almaz qaytarılmır — bu qayda cavabda aydın olsun.
- Alternativ olaraq: `POST /api/v1/exam/attempts` `409` qaytaranda cavaba `activeAttemptId`, `quizId`, `title` əlavə edilsin.

---

## 2. 🟡 P1 — `finish` cavabında XP və seriya yoxdur

**Problem:** `AttemptResultResponse` (`POST /attempts/{id}/finish`, `GET /attempts/{id}/result`) yalnız bu sahələri qaytarır:
`correctCount, wrongCount, blankCount, scorePct, durationMs, finishedAt, subjectScores, items, autoSubmitted, chargedDiamonds, isRetake, essayPending, totalScore, maxScore, sectionScores, topicScores, recommendations`.

Cavabda qazanılan XP və seriya yoxdur. Paralel əməliyyatlar zamanı profilin `totalXp` fərqi konkret cəhdin mükafatını dəqiq göstərmir.

**Əlavə ediləcək sahələr:**
```json
{
  "xpAwarded": 40,
  "xpMultiplier": 2,
  "totalXpAfter": 1240,
  "streakBefore": 6,
  "streakAfter": 7,
  "streakExtendedToday": true,
  "dailySolvedAfter": 18,
  "dailyGoal": 20
}
```

---

## 3. 🟡 P1 — Onboarding diaqnostik sualları üçün `GET` yoxdur

**Problem:** `POST /api/v1/users/me/onboarding/diagnostic` (`DiagnosticRequest.answers`) var, amma sualları gətirən endpoint yoxdur.

**Tələb olunan endpoint:**
```
GET /api/v1/users/me/onboarding/diagnostic?trackId={uuid}
200 → {
  "trackId": "uuid",
  "questions": [
    { "questionId": "uuid", "subjectId": "uuid", "text": "...",
      "imageUrl": null,
      "options": [ { "label": "A", "text": "..." } ] }
  ]
}
```
`POST` cavabı (`DiagnosticView`) artıq `recommendedSubjectId`, `recommendedTopicId`, `awardedXp` qaytarır — dəyişiklik lazım deyil.

---

## 4. 🟡 P1 — Səhv cavab sonrası `check:true` cavabının ardıcıllığı

`PUT /attempts/{id}/questions/{qid}/answer` `check: true` ilə çağırılanda `AnswerResultView.outcome` **həmişə** doldurulmalıdır (`CORRECT` / `WRONG` / `BLANK`), `correctLabel` isə `TOPIC_QUIZ` / `MISTAKE_REVIEW` / `WEAK_TOPIC_REVIEW` formatlarında həmişə qaytarılmalıdır. Vaxtlı sınaqlarda (`SUBJECT_MOCK`, `GENERAL_MOCK`, `TOPIC_MOCK`) isə `check: true` qəbul edilməməli (`400`) və ya `outcome = null` qaytarılmalıdır — bu davranışı sənədləşdirin.

---

## 5. 🟢 P2 — FAQ məzmunu boşdur

`GET /api/v1/public/support/faqs` canlı olaraq `[]` qaytarır. Admin paneldən ən azı bu kateqoriyalar doldurulmalıdır: hesab, ödəniş/abunəlik, enerji və almaz, seriya, sınaqlar.

---

## 6. 🟢 P2 — Prod admin paneli

Admin paneli ayrıca repozitoriyada idarə olunur. Prod panel üçün əlavə tələblər [admin paneli üzrə dəyişikliklər](admin-panel-deyisiklikler-2026-12-25.md) sənədində, “Cütünü tap” ayarları isə §16-da verilib.

---

## 7. 🟢 P2 — Xarici inteqrasiyalar (backend + store konsolları)

Xarici xidmətlər üçün backend və provayder ayarları aşağıdakı kimi yoxlanılsın.

| Sahə | Backend endpoint | Lazım olan |
|---|---|---|
| Real ödəniş | `POST /billing/purchases` (`PurchaseRequest.token`), `/public/billing/webhooks/apple`, `/public/billing/webhooks/google` | App Store Connect / Google Play məhsul ID-ləri `StorefrontView.*.storeProductIds`-də doldurulsun; webhook-lar sandbox-da test edilsin |
| Mükafatlı reklam | `/public/ads/admob/ssv`, `/rewards/ads/claim`, `/energy/claim-ad-reward` | AdMob SSV açarı, ad unit ID-ləri və `nonce` formatı təsdiqlənsin |
| Apple ilə giriş | `POST /auth/apple/mobile` | Apple Services ID, Team ID, Key ID təsdiqlənsin |

---

## 8. 🟡 P1 — Ödənişli sınaq və fərdi məşq üçün izolasiya qaydaları

**Problem:** Almaz modelinə (`docs/magistratura-almaz-modeli.md`) əsasən ödənişli rejimlərdə (`CUSTOM_PRACTICE`, `TOPIC_MOCK`, `SUBJECT_MOCK`, `GENERAL_MOCK`) adi məşq qaydaları tətbiq edilməməlidir.

**Backend tərəfində təmin edilməli qaydalar:**
- **Enerji çıxılmaması:** Ödənişli sınaq və fərdi məşqlərdə `POST /api/v1/energy/consume` sorğuları qəbul edilməsin (və ya `charged: false` qaytarsın).
- **İpucu qadağası:** Vaxtlı sınaqlarda `POST /api/v1/shop/hints/consume` `400/409` qaytarsın.
- **İzahların tam açılması:** Alınmış sınaq/variantlarda pulsuz hesabın "ilk 5 izah" limiti tətbiq edilməsin (`explanationVisible = true`).
- **Liqa XP / ulduz izolasiyası:** Əlavə fərdi məşq və ödənişli sınaqlar liqa XP-si, yeni dərs ulduzu və ayrıca almaz mükafatı verməsin (yalnız ilk cəhd gündəlik sual sayğacına və fəaliyyət gününə yazılsın).
- **Atomik çıxılma və idempotentlik:** `POST /api/v1/exam/attempts` (`paymentMethod = DIAMONDS`) və `POST /api/v1/shop/purchase` əməliyyatlarında almazın çıxılması ilə giriş hüququnun verilməsi eyni tranzaksiyada olsun. Hüquq verilməyibsə almaz tutulmasın; eyni `Idempotency-Key` ilə təkrar sorğu ikinci dəfə ödəniş tutmasın.

---

## 9. 🟡 P1 — Köhnə `coin` və vahid `almaz` balansının uzlaşdırılması

**Problem:** API-də həm `/api/v1/wallet` (`balance`), həm də köhnə `/api/v1/billing/coins` endpoint-ləri mövcuddur. Sənədlərdə `payWithCoins` üçün köhnə 12/30 coin tarifləri qeyd olunur, halbuki yeni biznes model tək almaz balansı ilə işləyir:

| Məhsul / Əməliyyat | Hədəf qiymət (almaz) |
|---|---:|
| Tam enerji (25-ə qədər) | 60 |
| Fərdi məşq (20 yeni sual) | 50 |
| Mövzu sınağı (15 sual, 20 dəq) | 70 |
| Mövzu dəsti (3 fərqli variant, əvvəlki alışlar çıxılmaqla) | Cəmi 170 |
| Ümumi sınaq · test hissəsi (95 sual, 180 dəq) | 350 |

**Tələb:**
- Backend bütün `GET /api/v1/shop/items`, `GET /api/v1/energy`, `GET /api/v1/exam/attempts/custom-practice` və sınaq kataloqu cavablarında köhnə 12/30 coin tariflərini deyil, vahid almaz balansını və təsdiqlənmiş tarifləri qaytarsın.
- `/api/v1/billing/coins` deprecate olunubsa və ya `/api/v1/wallet` ilə eyni cüzdanı oxuyursa, bunu OpenAPI sənədində açıq qeyd edin.

---

## 10. 🟡 P1 — Ardıcıl 5 düzgün cavab enerji bonusu (`+6` enerji)

**Problem:** `ApiEnergyController.grantStreakBonus()` hazırda yalnız `GET /api/v1/energy` çağırır və `0` qaytarır. Biznes qaydasına görə adi məşqdə ardıcıl **5** düzgün cavab **6-dək** enerji qaytarmalıdır.

**Tələb:**
- Adi məşqdə (`check: true`) ardıcıl 5 düzgün cavab olduqda bonus server tərəfində avtomatik hesablansın və cavabda (və ya `finish` cavabında) `energyBonusGranted` kimi bildirilsin (maksimum 25 limitini aşmadan).

---

## 11. 🟡 P1 — `dailySolved` sayğacının endpoint-lər arası uyğunsuzluğu

**Problem:** `/api/v1/progress/statistics`, `/api/v1/attempts/history` və `/api/v1/rewards/state` gündəlik həll edilən sualların sayı üzrə fərqli nəticələr verir.

**Tələb:**
- Bütün bu endpoint-lər **Asia/Baku** saat qurşağına əsasən eyni `dailySolved` rəqəmini qaytarsın və eyni sual sayma qaydasını (hansı test formatları daxildir) tətbiq etsin.

---

## 12. 🟡 P1 — Fərdi məşq (20 yeni sual) üçün yetərlilik yoxlaması

**Problem:** `GET /api/v1/exam/attempts/custom-practice` status qaytarır, amma mövzu bölgüsü və "yeni sual" meyarı aydın sənədləşdirilməlidir.

**Tələb:**
- İstifadəçi üçün 20 **əvvəl görülməmiş** uyğun sual yoxdursa `available: false` qayıtsın və satış/başlama rədd edilsin (`409`).
- Variantların sırasını dəyişmək yeni sual sayılmasın.
- Mümkünsə cavabda alışdan əvvəl göstərmək üçün mövzu bölgüsü (`topicBreakdown`) qaytarılsın.

---

## 13. 🟡 P1 — Enerji çıxılma qaydasının yenilənməsi (düz və səhv cavablarda)

**Tələb:** Server həm düzgün, həm də səhv cavablara görə enerji çıxmalıdır.

**Enerji qaydaları**
- **Enerji çıxılsın (hər sualda 1 enerji — həm `CORRECT`, həm `WRONG`):**
  - Adi yeni test/məşq cəhdlərində (`TOPIC_QUIZ`, `isRetake = false`) və istisna edilməyən digər bütün hallarda cavabın düz və ya səhv olmasından asılı olmayaraq enerji çıxılsın.
- **Enerji çıxılmasın (`POST /api/v1/energy/consume` sorğusunda `charged: false` qayıtsın):**
  - **Sınaqlar:** `TOPIC_MOCK`, `SUBJECT_MOCK`, `GENERAL_MOCK`
  - **Əvvəl işlənmiş testin təkrarı:** `isRetake = true` (istifadəçinin artıq tamamladığı testi yenidən işləməsi)
  - **Səhv təkrarı:** `MISTAKE_REVIEW`

---

## 14. 🟡 P1 — Mövzu, test, təkrar və səhv suallar üçün premium blokun ləğvi

**Problem / Yeni qərar:** Tətbiqdə səhv sual işləmək, hər hansı mövzuya/testə giriş və ya əvvəl işlənmiş testi təkrarlamaq üçün **premium akkaunt** tələb olunmamalıdır. Gəlir modeli yalnız **almaz (`almaz`) alışları** üzərində qurulur (almaz əsasən enerji və mağaza/skrin kimi əlavə elementlər üçün xərclənir).

**Backend tərəfində təmin edilməli qaydalar:**
- **Premium blokların çıxarılması:** Aşağıdakı axınlarda `planTier` / abunə / premium yoxlaması (`403` və ya kilid) olmamalıdır:
  - Səhv sualların işlənməsi və təkrarı (`POST /api/v1/exam/mistakes/replay`, `GET /api/v1/exam/mistakes`)
  - Zəif mövzuların təkrarı (`POST /api/v1/exam/weak-topics/review`)
  - Bütün mövzu və adi testlərə giriş (`TOPIC_QUIZ`)
  - Əvvəl işlənmiş testlərin təkrarlanması (`isRetake = true`)
- **Monetizasiya sərhədi:** Bu məzmun və təkrar funksiyaları ödənişli abunə arxasına gizlədilməsin; əsas ödənişli mexanizm istifadəçinin **almaz** alıb enerji (və gələcəkdə skrin / mağaza əşyaları) alması üzərində qurulmalıdır.
- **Kataloq və izah cavabları:** Mövzu, test, təkrar və səhv suallar üçün `isAccessible = true` və `explanationVisible = true` qaytarılsın (abunə olmadığı üçün kilidləmə və ya "ilk 5 izah" məhdudiyyəti bu axınlardan çıxarılsın).

---

## 15. 🔴 P0 — Promo kod istifadə olunur, amma almaz balansa əlavə edilmir

**Problem:** İstifadəçi almaz verən promo kodu (məsələn, 10 almaz) `POST /api/v1/billing/promo-codes/redeem` ilə istifadə etdikdə cavab uğurlu olur ("istifadə olundu"), lakin istifadəçinin cüzdanına (`/api/v1/wallet` və `/api/v1/rewards/state.balance`) almaz əlavə olunmur.

**Backend tərəfində yoxlanmalı və düzəldilməli qaydalar:**
- **Eyni cüzdan / tranzaksiya:** Promo kodun almaz mükafatı `/api/v1/wallet` və `/api/v1/rewards/state`-in oxuduğu **vahid almaz balansına** köçürülsün (köhnə `coin` cüzdanına və ya ayrı sahəyə yazılmadığından əmin olun).
- **Atomik əməliyyat:** Promo kodun `redeemed` kimi işarələnməsi ilə almazın balansa yazılması və `/api/v1/wallet/transactions` tarixçəsinə qeyd edilməsi eyni verilənlər bazası tranzaksiyasında icra olunsun. Balansa yazılmırsa kod "istifadə olunmuş" sayılmasın.
- **Cavab strukturu:** `POST /api/v1/billing/promo-codes/redeem` cavabında `rewardDiamonds` (və ya verilən məbləğ) və yenilənmiş `balance` qaytarılsın.

---

## 16. 🟡 P1 — Reytinqdə “Cütünü tap” oyunu üçün enerji, XP və admin idarəetməsi

Server oyuna giriş xərcini, enerji balansını və reytinq XP-sini idarə etsin. Aşağıdakı API-lər təklif olunur.

### Admin paneli

Reytinq bölməsinə “Cütünü tap” ayarları əlavə edilsin. Səlahiyyətli admin `GET` və `PUT /api/v1/admin/gamification/pair-challenge` vasitəsilə ayarları oxusun və saxlasın. Dəyişikliklər bazada saxlanılsın və audit jurnalına yazılsın.

| Ayar | Sahə | İlkin dəyər | Davranış |
|---|---|---|---|
| Oyunu aktiv et | `enabled` | `false` | Söndürüləndə API `enabled=false` qaytarsın və server yeni oyun başlatmasın. |
| Bir oyun üçün enerji | `energyCost` | `15` | Admin 0-dan maksimum enerji tutumuna qədər tam ədəd seçə bilsin. 0 pulsuz girişdir. Yanlış dəyər üçün `400` qaytarılsın. |
| Giriş animasiyası | `entranceAnimationEnabled` | `true` | Oyunun aktivliyindən ayrıca açılıb-söndürülsün. |

### Həftəlik reytinq API-si

- `GET /api/v1/gamification/leaderboard/weekly` cavabına `pairChallenge` obyekti əlavə edilsin. Məsələn, admin oyunu aktivləşdirdikdən sonra cavabın müvafiq hissəsi belə olsun.

```json
{
  "pairChallenge": {
    "enabled": true,
    "energyCost": 15,
    "entranceAnimationEnabled": true,
    "levelXp": [60, 75, 90, 105, 120, 135, 150, 165, 180],
    "maxXp": 1080
  }
}
```

- Admin dəyişiklikləri saxladıqdan sonra növbəti həftəlik reytinq sorğusu yenilənmiş ayarları qaytarsın. Keş varsa, müvafiq qeyd etibarsızlaşdırılsın. Reytinqə girişi olmayan istifadəçi üçün `enabled=false` qaytarılsın.

### Oyunun başlanması və enerjinin çıxılması

1. Reytinq və oyun ayarlarını oxuyan sorğular balansı dəyişməsin. Enerji yalnız yeni cəhd uğurla yaradıldıqda çıxılsın.
2. `POST /api/v1/gamification/pair-challenge/attempts` endpoint-i `Idempotency-Key` başlığı və `expectedEnergyCost` qəbul etsin. Server istifadəçini, aktiv istiqaməti, reytinqə girişi, oyunun aktivliyini və cari qiyməti yoxlasın. Oyun söndürülübsə `403 CHALLENGE_DISABLED`, qiymət fərqlidirsə `409 PRICE_CHANGED` və yeni qiymət qaytarılsın. Hər iki halda balans dəyişməsin.
3. Enerji çatmırsa `409 INSUFFICIENT_ENERGY` ilə `currentEnergy`, `energyCost` və `missingEnergy` qaytarılsın. Cəhd yaradılmasın və balans dəyişməsin.
4. Kifayət qədər enerji varsa, cəhdin yaradılması və qiymətin balansdan çıxılması bir tranzaksiyada icra olunsun. Cavabda `attemptId`, `chargedEnergy`, yenilənmiş `energy` və ilk səviyyənin kartları qaytarılsın. Limitsiz enerjidə `chargedEnergy=0` olsun.
5. Ödəniş bütün 9 səviyyə üçün bir dəfə tutulsun. §13-dəki sualbaşına enerji qaydası bu oyuna tətbiq edilməsin. Təkrar sorğu, ikiqat toxunuş və aktiv cəhdə qayıdış əlavə xərc yaratmasın. Admin qiyməti dəyişdikdə və ya oyunu söndürdükdə artıq başlanmış cəhdi mövcud şərtlərlə bitirmək mümkün olsun.

### Qazanılan XP-nin reytinqə yazılması

- `POST /api/v1/gamification/pair-challenge/attempts/{attemptId}/levels/{level}/complete` sorğusunda seçilmiş kart cütlərinin identifikatorları göndərilsin. Server cəhdin sahibini, səviyyələrin ardıcıllığını və beş cütün düzgünlüyünü yoxlasın. XP məbləğini server özü hesablasın.
- Hər tamamlanmış səviyyə üçün `levelXp` qədər XP dərhal profilə, XP tarixçəsinə (`PAIR_CHALLENGE`) və aktiv istiqamətin müvafiq dövr üzrə reytinqinə yazılsın. Səviyyənin tamamlanması və XP qeydi eyni tranzaksiyada saxlanılsın. `(attemptId, level)` unikal olsun. Paralel və təkrar sorğular ikinci dəfə XP verməsin.
- Cavabda `awardedXp`, `attemptXp`, `weeklyXp`, `totalXp` və növbəti səviyyənin kartları qaytarılsın. Son səviyyədə cəhd bağlansın. Doqquz səviyyənin cəmi **1080 XP** olsun. Finalda bu məbləğ təkrar əlavə edilməsin. Yarımçıq çıxışda tamamlanmış səviyyələrin XP-si qorunsun.
- XP yazıldıqdan sonra profil, XP tarixçəsi və həftəlik reytinq sorğuları yenilənmiş nəticəni və reytinq mövqeyini qaytarsın.

### Qəbul yoxlamaları

- 20 enerji ilə 15 qiymətinə başlayan istifadəçidə 5 enerji qalsın. Eyni sorğunun təkrarında balans yenə 5 olsun. 10 enerji ilə girişdə server `409` və `missingEnergy=5` qaytarsın.
- Admin qiyməti 8 etdikdə yeni oyunda 20 enerjidən 12 qalsın. Animasiya söndürüldükdə həftəlik reytinq API-si `entranceAnimationEnabled=false` qaytarsın. Oyun söndürüldükdə yeni cəhd sorğusu `403` qaytarsın və balans dəyişməsin.
- İlk iki səviyyədən sonra həftəlik reytinqə 135 XP, bütün oyun üzrə 1080 XP əlavə olunsun. Eyni səviyyəni yenidən göndərmək, səhv cütlər və səviyyə atlamaq əlavə XP verməsin.

---

## 17. 🟡 P1 — Mağaza qiymətlərinin admin paneldən idarə olunması və alış sonrası yeni balans

**Problem:** Hazırda mağaza əşyalarının (seriya dondurma `STREAK_FREEZE`, ipucu `HINT`, tam enerji və digər almazla alınan əşyalar) qiymətləri backend konfiqurasiyasından idarə olunur və admin paneldən dəyişdirilə bilmir (`docs/admin-panel-deyisiklikler-2026-12-25.md`, #4). Mobil tətbiq qiymətləri lokal/hardcode saxlamamalı, birbaşa backend-dən almalıdır və alışdan sonra yenilənmiş almaz balansını server cavabından götürməlidir.

**Admin paneli API-ləri:**
- `GET /api/v1/admin/shop/items` — bütün mağaza əşyalarını cari almaz qiyməti, aktivlik statusu və təsviri ilə qaytarır.
- `PUT /api/v1/admin/shop/items/{itemCode}` (və ya `PATCH`) — `priceDiamonds`, `enabled`, `title`, `description` sahələrini yeniləyir. Dəyişiklik bazada saxlanmalı, audit jurnalına yazılmalı və mağaza keşi dərhal etibarsızlaşdırılmalıdır.
- Mənfi və ya etibarsız `priceDiamonds` dəyərləri üçün `400` qaytarılsın (`0` yalnız açıq şəkildə pulsuz əşyaya icazə verildikdə).

**Mobil mağaza və alış axını:**
- `GET /api/v1/shop/items` — admin paneldə saxlanan aktual almaz qiymətlərini **və istifadəçinin cari almaz balansını (`balance`)** birlikdə qaytarsın.
- `POST /api/v1/shop/purchase` — `itemCode`, `quantity` (lazımdırsa), optional `expectedPriceDiamonds` və `Idempotency-Key` qəbul etsin:
  - Qiymət admin tərəfindən yenilənibsə və `expectedPriceDiamonds` ilə uyğun gəlmirsə, `409 PRICE_CHANGED` və aktual `currentPriceDiamonds` qaytarılsın (balans dəyişməsin).
  - Balans çatmırsa `409 INSUFFICIENT_DIAMONDS` (`currentBalance`, `priceDiamonds`, `missingDiamonds`) qaytarılsın.
  - Almazın çıxılması, əşyanın istifadəçiyə verilməsi və `/api/v1/wallet/transactions` qeydi **eyni DB tranzaksiyasında** icra olunsun.
  - Uğurlu cavabda (`200`) **mütləq yenilənmiş almaz balansı** qaytarılsın:

```json
{
  "itemCode": "STREAK_FREEZE",
  "chargedDiamonds": 50,
  "balance": 140,
  "inventoryCount": 2,
  "purchasedAt": "2026-12-27T15:30:00+04:00"
}
```

- Eyni `Idempotency-Key` ilə təkrar çağırış ikinci dəfə almaz çıxmasın və cari balansı qaytarsın.

---

## 18. 🟡 P1 — Digər çatışan backend düzəlişləri (sənədlər arası birləşmə)

Bu sənəddə əvvəl qeyd olunmayan, lakin `docs/backend-api-gaps.md`, `docs/referral-push.md` və `docs/quiz-energy-offers.md` sənədlərində tələb olunan əlavə backend işləri:

1. **Referral linkləri və Push konfiqurasiyası (P0/P1):**
   - `hazirol.az/.well-known/assetlinks.json` (Android paket adı və Play signing SHA-256) və `hazirol.az/.well-known/apple-app-site-association` (Apple Team ID + bundle ID, `/i/*` yolu) serverdə yayımlanmalıdır.
   - Backend-də `FCM_PROJECT_ID`, `FCM_SERVICE_ACCOUNT_JSON` və Firebase-də iOS APNs açarı qurulmalıdır (`hazirol_push_v2` / `daily_study_v2` kanalları).
   - Referral tətbiqindən (`POST /api/v1/billing/referral/apply`) sonra hər iki uyğun hesabın `/api/v1/wallet` balansına `+50` almaz yazılmalı və `/api/v1/notifications` siyahısında `REFERRAL_REWARD` yaranmalıdır.
2. **Liderlər cədvəli `displayName` və Public profil (P0):**
   - `GET /api/v1/gamification/leaderboard/{period}` → `Entry.displayName` və `Me.displayName` həmişə `name + " " + surname` olmalıdır (heç vaxt `username` və ya email olmamalıdır). `name`, `surname`, `username` sahələri ayrıca qaytarılsın.
   - Başqa istifadəçilərin profilini açmaq üçün `GET /api/v1/gamification/users/{userId}/public` əlavə edilməlidir.
3. **Səhv sual detalı və məqsədli təkrar (P0):**
   - `GET /api/v1/exam/mistakes/{questionId}` — seçilmiş cavab (`selectedLabel`), düzgün cavab (`correctLabel`), izah, `sourceAttemptId`, `mistakeCount`, `nextReviewAt` qaytarsın.
   - `POST /api/v1/exam/mistakes/replay` — optional `questionIds[]` qəbul edib yalnız seçilən səhvlərdən cəhd yaratsın.
4. **Ümumi sınaq və esse strukturu (P1):**
   - `QuizResponse` / `AttemptResponse`-da `sections[]` (Məntiq, İnformatika, Xarici dil, Esse), esse cavabı (`answerText`), nəticədə `sectionScores`, `topicScores`, `recommendations` və `essayStatus` (`PENDING_REVIEW`, `REVIEWED`, `REJECTED`).
5. **Nailiyyətlər, mükafatlar və hibrid avatar (P1/P2):**
   - `GET /api/v1/gamification/achievements` və `GET /api/v1/gamification/rewards` endpoint-ləri ilə statusların server tərəfində saxlanması.
   - `users` cədvəlində `avatar_config` (`JSONB`) + `profile_photo_file_id`, `PUT /api/v1/users/update` ilə birlikdə saxlama, `outfit` XP kilidləri (`4 → 250 XP`, `5 → 1000 XP`) və digər istifadəçilər üçün aktiv avatar şəklini oxuma icazəsi.
6. **Abunə / almaz sərhədinin dəqiqləşdirilməsi:**
   - §14-də mövzu, test, təkrar və səhv suallarda premium blokun olmaması tələb olunur; `docs/quiz-energy-offers.md` isə `FULL_MONTHLY` / `FULL_YEARLY` İzi PRO abunəliyi ilə limitsiz enerji (`unlimited: true`) təsvir edir. Backend-də dəqiqləşdirilməlidir ki, PRO abunə yalnız **limitsiz enerji və reklamsız rejim** üçündür və məzmun/təkrar axınlarını bloklamır.

---

## Yoxlama qaydası (hər düzəlişdən sonra)
1. `GET /v3/api-docs` sxemləri və xəta cavabları yenilənsin.
2. Backend inteqrasiya testləri və dəyişən admin ayarları üçün saxlanma və səlahiyyət yoxlamaları icra olunsun.
