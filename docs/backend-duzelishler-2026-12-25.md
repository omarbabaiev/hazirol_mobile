# Backend üçün tələb olunan düzəlişlər — 2026-12-25

Mənbə: canlı `https://api.hazirol.az/v3/api-docs` (205 path, OpenAPI 3.1.0) və mobil tətbiqin auditi.
Mobil tərəf bütün mövcud endpoint-lərə artıq qoşulub. Aşağıdakılar **yalnız backend tərəfində** həll oluna bilər.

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
- Alternativ olaraq: `POST /api/v1/exam/attempts` `409` qaytaranda cavaba `activeAttemptId`, `quizId`, `title` əlavə edin ki, mobil “Davam et / Ləğv et” seçimi göstərsin.

---

## 2. 🟡 P1 — `finish` cavabında XP və seriya yoxdur

**Problem:** `AttemptResultResponse` (`POST /attempts/{id}/finish`, `GET /attempts/{id}/result`) yalnız bu sahələri qaytarır:
`correctCount, wrongCount, blankCount, scorePct, durationMs, finishedAt, subjectScores, items, autoSubmitted, chargedDiamonds, isRetake, essayPending, totalScore, maxScore, sectionScores, topicScores, recommendations`.

Qazanılan XP və seriya yoxdur. Mobil hazırda `GET /gamification/profile`-dən `totalXp` fərqini hesablayır — paralel fəaliyyətdə və ya şəbəkə gecikməsində **yanlış XP** göstərə bilər.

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

**Problem:** `POST /api/v1/users/me/onboarding/diagnostic` (`DiagnosticRequest.answers`) var, amma sualları gətirən endpoint yoxdur. Buna görə mobil hələ lokal (mock) sualları göstərir və nəticə serverin sual bankı ilə uyğun gəlmir.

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

`GET /api/v1/public/support/faqs` canlı olaraq `[]` qaytarır. Mobil ekran hazırdır. Admin paneldən ən azı bu kateqoriyalar doldurulmalıdır: hesab, ödəniş/abunəlik, enerji və almaz, seriya, sınaqlar.

---

## 6. 🟢 P2 — Admin panel hələ mock rejimdədir

`admin_panel/src/services/index.ts` `mockAdminApi` ixrac edir. Real `httpAdminApi` aktivləşdirilməlidir. Ətraflı siyahı: `docs/admin-panel-deyisiklikler-2026-12-25.md`.

---

## 7. 🟢 P2 — Xarici inteqrasiyalar (backend + store konsolları)

Mobil SDK-lar qoşulmamışdan əvvəl backend tərəfində bunlar hazır olmalıdır:

| Sahə | Backend endpoint | Lazım olan |
|---|---|---|
| Real ödəniş | `POST /billing/purchases` (`PurchaseRequest.token`), `/public/billing/webhooks/apple`, `/public/billing/webhooks/google` | App Store Connect / Google Play məhsul ID-ləri `StorefrontView.*.storeProductIds`-də doldurulsun; webhook-lar sandbox-da test edilsin |
| Mükafatlı reklam | `/public/ads/admob/ssv`, `/rewards/ads/claim`, `/energy/claim-ad-reward` | AdMob SSV açarı, ad unit ID-ləri və `nonce` formatı mobil komandaya verilsin |
| Apple ilə giriş | `POST /auth/apple/mobile` | Apple Services ID, Team ID, Key ID təsdiqlənsin |

---

## Yoxlama qaydası (hər düzəlişdən sonra)
1. `GET /v3/api-docs` yenilənsin və mobil komandaya bildirilsin.
2. Mobil repo-da `api-docs.json` yenilənəndən sonra `flutter test` işə salınır.
