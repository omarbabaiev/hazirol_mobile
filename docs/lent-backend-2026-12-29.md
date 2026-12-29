# HazırOl · Lent üçün backend dəyişiklikləri

29 dekabr 2026 · Mobil, backend və QA komandaları üçün

[İlkin audit](lent-audit-2026-12-28.md) zamanı 12 sosial yolun 13 HTTP əməliyyatı [canlı OpenAPI](https://api.hazirol.az/v3/api-docs) ilə tutuşduruldu. Aşağıdakı yeni yollar təklifdir. Mövcud mobil versiya onların işlədiyini fərz etmir. Bütün sosial əməliyyatlar avtorizasiyalıdır. İstifadəçinin kimliyini server sessiyadan, istiqaməti mövcud X-Track-Id qaydasından götürməlidir.

## P0 · Müqavilə və gündəlik sual

1. OpenAPI-də FeedView.items üçün FeedPost, PostModerationView.items üçün ModerationPost təyin edin. İndiki sənəddə hər ikisi admin sahələri olan Post modelinə bağlanır. Müəllifin profilini, açıq avatarını və cari istifadəçinin reaksiyasını mobil modeldə saxlayın. Moderasiya məlumatları yalnız admin üçündür.
2. DailyQuestionView.options üçün ayrıca DailyQuestionOption verin. İndiki Option ödəniş modelidir. Hər sualda ən azı iki unikal, boş olmayan, ən çox 8 simvolluq label, hər variantda text və ya imageUrl tələb olunur. Şəkillər üçün HTTPS URL və ya API-yə nisbi yol, etibarlılıq vaxtı və yeniləmə qaydası göstərilsin. Şəkil yüklənənədək mobil cavabı göndərmir.
3. GET /api/v1/social/feed və POST /api/v1/social/posts/{postId}/answer eyni sual modelini qaytarsın. Sorğu gövdəsi `{"selectedLabel":"A"}` olaraq qalır. Cavabdan əvvəl həll, düzgün variant və izah göndərilməsin. Cavabdan sonra tam sual, seçilmiş variant, correct, correctLabel, explanation və earnedXp qaytarılsın. Düzgün cavab bonusu server müəyyən edir.
4. Bir istifadəçi və eyni gündəlik tapşırıq üçün yalnız bir nəticə və bir XP yazısı yaradılsın. Cavab və XP eyni tranzaksiyada təsdiqlənsin. İkinci cihaz və təkrarlanan sorğu ilkin nəticəni dəyişməsin. Təkrar cavabda əvvəlki nəticəni qaytarın və yeni bonus verməyin. Günü Bakı vaxtı ilə hesablayın. Artıq bitmiş sual üçün 409 DAILY_QUESTION_EXPIRED verin. Gündəlik hədəf, liqa və profil üçün XP və həll sayının necə hesablandığını eyni qayda ilə sənədləşdirin.
5. Müəllif, tip, post və sual ID-lərini sabit saxlayın. Eyni postun gündəlik sualını dəyişməyin. Hər yeni sual üçün yeni post yaradın. Aşağıdakı sintetik nümunəni testlərə daxil edin və real anonimləşdirilmiş nümunələrlə tutuşdurun.

```json
{
  "items": [{
    "id": "30000000-0000-4000-8000-000000000001",
    "type": "DAILY_QUESTION",
    "author": {"userId":"30000000-0000-4000-8000-000000000002","displayName":"HazırOl"},
    "title": "Günün sualı",
    "createdAt": "2026-12-28T05:00:00Z",
    "kudosByMe": false,
    "kudosCount": 0,
    "dailyQuestion": {
      "questionId":"30000000-0000-4000-8000-000000000003",
      "text":"2 + 3 neçədir?",
      "imageUrl":null,
      "options":[{"label":"A","text":"5"},{"label":"B","text":"6"}],
      "bonusXp":10,
      "answered":false,
      "earnedXp":0
    }
  }],
  "nextCursor":null
}
```

## P0 · Məxfilik və moderasiya

Mobil tətbiqdə səssizə alma və bloklama hesab üzrə cihazda saxlanılır. Bu filtr başqa cihazı, server görünürlüğünü və push bildirişini idarə etmir. Şikayətlər hazırkı POST /api/v1/support/messages vasitəsilə səbəb, userId və mövcuddursa postId ilə göndərilir.

| Təklif edilən əməliyyat | Server davranışı |
|---|---|
| PUT və DELETE /api/v1/social/users/{userId}/block | Təkrar icra eyni nəticəni verir. Hər iki istiqamətdə izləməni dayandırır, qarşılıqlı görünürlüğü və bildirişləri bağlayır. Blok açıldıqda izləmə avtomatik bərpa olunmur. |
| PUT və DELETE /api/v1/social/users/{userId}/mute | Yalnız sorğu sahibinin Lent və hekayələrindən həmin müəllifi çıxarır. İzləməni saxlayır. |
| GET /api/v1/social/preferences | blocked, muted siyahıları üçün userId və displayName, yeniləmə versiyası və paylaşım auditoriyasını qaytarır. |
| PATCH /api/v1/social/preferences | audience üçün FOLLOWERS və ONLY_ME qəbul edir. Köhnə paylaşımlarda tətbiq qaydasını da açıq göstərin. |
| POST /api/v1/social/reports | targetUserId, opsional postId və ya storyId, reasonCode və Idempotency-Key qəbul edir. reportId və status qaytarır. Şikayəti moderasiya növbəsinə salır və təkrarı birləşdirir. |

Qaydaları lentdə, post detalında, axtarışda, təkliflərdə, siyahılarda, profildə, hekayədə, reaksiyada, oxunmamış sayda və push xidmətində tətbiq edin. Özünü izləmək və bloklamaq rədd edilsin. Gizlədilmiş və ya əlçatmaz postu birbaşa ID, köhnə kursor və bildirişlə yenidən göstərməyin. Mobil keçid üçün imkanları versiyalayın. Lokal seçimləri serverə köçürməzdən əvvəl istifadəçiyə qarşılıqlı izləmənin silinəcəyini bildirin.

## P1 · Hadisələr və sinxronlaşma

| Mövcud vəziyyət | Backend tələbi və qəbul şərti |
|---|---|
| Bildirişdən posta keçid səhifələrdə axtarılır | GET /api/v1/social/posts/{postId} eyni FeedPost və ya əlçatmaz olduqda 404 qaytarsın. |
| GET activity səhifə nömrəsi ilə işləyir | Sabit cursor, nextCursor, snapshotId və unreadCount verin. FOLLOW üçün actor, KUDOS üçün postId, ACHIEVEMENT və MEDAL üçün sabit catalogId və tier göndərin. Adı dəyişən mükafat da eyni detala açılmalıdır. |
| POST activity/read bütün hadisələri oxunmuş edir | Ayrı POST /api/v1/social/activity/read-batch üçün eventIds və ya snapshotId ilə throughEventId qəbul edin. Oxunmuş ID-ləri və aktual unreadCount qaytarın. GET-dən sonra gələn yeni hadisə oxunmamış qalmalıdır. Köhnə mobil versiyalar üçün mövcud yolu saxlayın. |
| POST kudos vəziyyəti tərsinə çevirir | PUT və DELETE /api/v1/social/posts/{postId}/kudos əlavə edin. İstifadəçi və post cütü üçün unikal reaksiya saxlayın. postId, kudosByMe və kudosCount qaytarın. Bir təbrik bir bildiriş yaratsın. Reaksiyaya XP verməyin. |
| İzləyicilər və izlənilənlər ayrıca yüklənir | FollowView-də sayların kimə aid olduğunu göstərin. Cari hesab üçün viewerFollowerCount və viewerFollowingCount verin. PersonView.isFollowing və followsMe hər yerdə eyni olsun. followers və following üçün serverdə q filtri və hasMore dəstəkləyin. |
| Hekayələr 24 saatlıqdır | seen təkrarlana bilsin, expiresAt və allSeen verilsin. 24 saatı keçən hekayə və gizlədilən postdan yaranmış hekayə siyahıdan çıxsın. |
| Kursor və tədrisə qayıdış | Feed sırası createdAt və id ilə sabitləşsin. Boş və ya təkrar kursor göndərilməsin. Bitdikdə nextCursor null olsun. Dəqiq məşq keçidi üçün subjectId və topicId göndərin. |

## Qəbul planı

- İki test hesabı və iki cihazla yoxlayın. A istifadəçisi B-ni izləyir, B-nin nəticəsi görünür, A təbrik edir. B bildirişdən həmin paylaşımı açır. İzləmə dayandırıldıqda B-nin izləyicilərə açıq kartları və hekayələri A-da itir.
- Eyni cavabı paralel göndərin, cavabın şəbəkədə itməsi və Bakı vaxtı ilə gecə yarısını yoxlayın. Serverdə bir nəticə və ən çox bir bonus olmalıdır. Şəkilli və şəkilsiz sualları ayrıca yoxlayın.
- 51-dən çox bildiriş, oxunma zamanı yeni hadisə, 100-dən çox izlənilən, səhifələr arasında silinmə, bloklanmış hesab və administratorun gizlətdiyi postla yoxlayın.
- Müqavilə testləri üçün canlı sistemdən şəxsi məlumatları çıxarılmış feed, answer, public profile, follow, stories və activity nümunələri təqdim edin. OpenAPI və mobil parser eyni nümunələri qəbul etməlidir. Yeni yollar deploy ediləndən sonra mobil tətbiqin server inteqrasiyasını ayrıca aktivləşdirin.
