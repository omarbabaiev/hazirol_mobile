# Bildiriş Sisteminin Genişləndirilməsi — Backend, Admin Panel və Mobil Spesifikasiya

Bu sənəd HazırOl / İzi tətbiqində **Friend Streak (Dost seriyası)** və bütün digər modullar üzrə bildirişlərin (FCM/APNs Push, Ümumi Bildiriş Qutusu, Sosial Aktivlik, In-app prompt/banner, Badge, Widget/Icon) tam genişləndirilməsi üçün vahid kontraktı müəyyən edir.

> **Vəziyyət (2027-01-02):**
> - **Mobil (`hazirol_mobile`):** Bu sənəddəki bütün deep-link routing, 8 Android kanalı, iOS kateqoriya/action düymələri, birləşdirilmiş `Bildirişlər` mərkəzi (`Sosial` + `Sistem & Təkliflər`), Friend Streak nudge persistansı, lokal `ENERGY_FULL` və `FRIEND_STREAK_RISK` cədvəlləməsi, granular ayarlar UI-ı və sakit saatlar (quiet hours) **tam geri uyğun (backwards-compatible)** şəkildə tətbiq edilib.
> - **Backend + Admin Panel:** Mövcud 16 kampaniya qorunur; aşağıda **Yeni** kimi işarələnmiş kampaniyalar, `activity` növləri, `preferences` sahələri və anti-spam qaydaları serverdə açıldıqca mobil tətbiq heç bir əlavə yeniləmə olmadan avtomatik işləyəcək.

---

## 1. Prioritetlər (P0 / P1 / P2)

| Prioritet | Modul | Əsas nəticə | Mobil | Backend |
|---|---|---|---|---|
| **P0** | Deep-link routing + 8 kanal | Bütün FCM `screen`/`campaign`/`kind` payload-ları düzgün ekrana açılır | Hazırdır | `data` sahələrini doldurmaq |
| **P0** | Ümumi Bildiriş Qutusu (`GET /api/v1/notifications`) | Göndərilmiş bütün push-lar, təkliflər, dəstək və referral qəbzləri UI-da görünür | Hazırdır | `unreadCount` + `read` endpointləri |
| **P0** | Friend Streak tam hadisə axını | Dəvət, qəbul, imtina/bitmə, nudge, dost bitirdi, risk, milestone bildirişləri + düzgün naviqasiya | Hazırdır | Yeni `campaign` və `activity.kind` növləri |
| **P1** | Granular bildiriş ayarları + Sakit saatlar | 3 kobud açar əvəzinə kateqoriyalar + `quietHours` (Bakı vaxtı) | Hazırdır (lokal + API-ready) | `PreferenceRequest/View` genişlənməsi |
| **P1** | `ENERGY_FULL` & `CHEST_UNCLAIMED` & `STREAK_FROZEN` | Enerji tam dolanda (push/lokal), sandıq açılmayanda, freeze işləyəndə bildiriş | Lokal `ENERGY_FULL` hazırdır | Server event trigger-ləri |
| **P1** | `LEADERBOARD_OVERTAKEN` & `LEAGUE_CLOSE_TO_PROMOTION` | Liqa rəqabəti bildirişləri (gündəlik limitlə) | Deep-link hazırdır | Scheduler + event trigger |
| **P1** | `SUPPORT_REPLIED` & `QUESTION_REPORT_RESOLVED` | Dəstək cavabı və sual şikayəti həlli dərhal istifadəçiyə gedir | Deep-link + Inbox hazırdır | Admin action trigger |
| **P2** | `EXAM_COUNTDOWN` (90/60/30/14/7/3/1/0), `ATTEMPT_IN_PROGRESS`, `MISTAKES_DUE` | İmtahan hazırlığı ritmi | Deep-link hazırdır | Scheduler + segmentasiya |
| **P2** | `KUDOS`/`COMMENT` qruplaşdırma, `CONTACT_JOINED`, `REFERRAL_PENDING`, `PROMO_EXPIRING`, `ACHIEVEMENT_NEAR` | Spam olmayan yüksək retention bildirişləri | Deep-link + Activity icon hazırdır | Aggregation + trigger-lər |
| **P2** | `NEW_DEVICE_LOGIN`, `PASSWORD_CHANGED`, `MODERATION_ACTION`, `IDENTITY_RESET`, `PAYMENT_FAILED` | Təhlükəsizlik və ödəniş bildirişləri (söndürülməyən transactional) | Deep-link + `system_v1` hazırdır | Event trigger-lər |

---

## 2. Friend Streak (Dost seriyası) Tam Bildiriş Matrisi

| `campaign` / `kind` | Kimə gedir | Kanal | Action düymələri | `screen` | Qruplaşdırma / Limit |
|---|---|---|---|---|---|
| `FRIEND_STREAK_INVITE` | Dəvət alan | `friend_streaks_v1` + Activity + Inbox + Path sheet + Tab badge | `Qəbul et` (`accept_friend_streak`), `Bax` (`open_friend_streaks`) | `friend_streak_invite` (`streakId`) | Eyni cüt üçün 24 saatda 1 |
| `FRIEND_STREAK_ACCEPTED` | Dəvət edən | `friend_streaks_v1` + Activity + In-app banner | `Məşqə başla` (`start_practice`) | `streak_friends` | Dərhal, 1 dəfə |
| `FRIEND_STREAK_DECLINED` | Dəvət edən | Yalnız Inbox / Activity (push yoxdur) | — | `find_friends` | Spam yoxdur |
| `FRIEND_STREAK_EXPIRED` | Hər ikisi | Yalnız Inbox / Activity | — | `find_friends` | Müddət bitəndə 1 dəfə |
| `FRIEND_NUDGE` *(mövcud)* | Məşq etməyən dost | `friend_streaks_v1` + Activity | `Məşqə başla` (`start_practice`), `Sonra` (`remind_later`) | `streak_friends` (və ya `daily_study`) | Günə max 1 / ortaq seriya (`429`) |
| `FRIEND_STREAK_PARTNER_DONE` | Məşq etməyən tərəf | `friend_streaks_v1` + Activity + Widget | `Seriyanı qoru` (`start_practice`) | `daily_study` | **Qruplaşdır:** gündə 1 push (*"Aylin və 2 dostun bu gün məşq etdi"*) |
| `FRIEND_STREAK_DAY_SAVED` | Hər iki tərəf | In-app banner (opsional yüngül push) | — | `streak_friends` | Günə max 1 |
| `FRIEND_STREAK_RISK` | Məşq etməyən tərəf | `friend_streaks_v1` + Widget + Icon mood | `İndi qoru` (`start_practice`) | `daily_study` | Bakı 20:30 / 22:30; `STREAK_RISK` ilə birləşdirilə bilər |
| `FRIEND_STREAK_MILESTONE` | Hər iki tərəf | `friend_streaks_v1` + Activity + Feed post | `Kartı paylaş` / `Bax` | `streak_friends` | 3, 7, 14, 30, 50, 100, 365 gün |
| `FRIEND_STREAK_ENDED` / `BROKEN` | Qarşı tərəf | Activity + Inbox (push opsional) | `Yenidən başlat` | `streak_friends` | Dərhal, 1 dəfə |
| `FRIEND_STREAK_SUGGESTION` | Boş yuvası olan (< 5) aktiv istifadəçi | In-app strip / həftəlik yumşaq push | `Dost seç` | `find_friends` | Həftədə max 1 |

**Təhlükəsizlik / blok qaydaları:**
- Qarşılıqlı blok (`social_blocks`) və ya səssizə alma (`social_mutes`) olduqda heç bir `FRIEND_STREAK_*` push-u və activity qeydi getməməlidir.
- Aktiv dost seriyası bitdikdə / bloklandıqda gözləyən bütün dəvət və risk job-ları ləğv edilməlidir.
- İstifadəçi həmin Bakı günü artıq məşq edibsə `FRIEND_STREAK_PARTNER_DONE`, `FRIEND_STREAK_RISK` və `FRIEND_NUDGE` göndərilməməlidir (`409` / suppression).

---

## 3. Bütün Digər Modullar Üzrə Kampaniya və Hadisə Siyahısı

### 3.1. Şəxsi seriya və gündəlik ritm (`daily_study_v2`)
- `DAILY_REMINDER` *(mövcud)* — istifadəçinin `reminderTime`-ı (`Asia/Baku`). Günün məşqi bitibsə göndərilməsin.
- `STREAK_RISK` *(mövcud)* — axşam yumşaq xəbərdarlıq + son 2 saat xəbərdarlığı.
- `STREAK_MILESTONE` *(mövcud)* — 3, 7, 14, 30, 50, 100, 365 gün.
- `STREAK_FROZEN` *(yeni)* — dondurma (freeze) seriyanı qoruduqda səhər mesajı.
- `STREAK_FREEZE_LOW` *(yeni)* — freeze sayı `0`-a düşdükdə.
- `STREAK_REPAIR_WINDOW` *(yeni)* — seriya qırılıbsa və bərpa müddəti açıqdırsa (`screen=streak_repair`).
- `MORNING_GENTLE_NUDGE` *(yeni)* — son 2+ gündə fasilə verən, lakin geri qayıda biləcək istifadəçilər üçün yumşaq səhər xatırlatması.

### 3.2. Sosial, lent və ictimai profil (`social_v1`)
- `FOLLOW` *(mövcud activity)* — push + Activity (`screen=profile`, `userId`).
- `KUDOS` *(mövcud activity)* — qruplaşdırılmış push (*"Nərgiz və 4 nəfər təbrik etdi"*, `screen=post`, `postId`). Bir istifadəçi + bir post = maksimum 1 bildiriş.
- `COMMENT` *(mövcud activity)* — push + Activity (`screen=post`, `postId`, `openComments=true`).
- `DAILY_QUESTION` *(yeni)* — günün sualı əlavə edildikdə (`screen=feed`).
- `SHARED_QUESTION` *(yeni)* — qarşılıqlı dost sual paylaşdıqda (gündə max 1).
- `FRIEND_MILESTONE` *(yeni)* — dostun seriya mərhələsi / medalı / liqa yüksəlişi (`screen=feed` və ya `friend_streak_invite` sheet).
- `CONTACT_JOINED` *(yeni)* — kontakt sinxronizasiyasını açmış istifadəçinin kontaktı qatıldıqda (`screen=profile`, `userId`).

### 3.3. Liqa, reytinq və mini-oyunlar (`leagues_v1`)
- `LEAGUE_ENDING` *(mövcud)* — son 24 saat və son 2 saat (`screen=leaderboard`).
- `LEAGUE_RESULT` *(mövcud)* — həftəlik yekun və podium mükafatı (`screen=league_result`).
- `RANK_UP` *(mövcud)* — yeni rank pilləsi (`screen=leaderboard`).
- `LEADERBOARD_OVERTAKEN` *(yeni)* — Top-3 / yüksəlmə / düşmə xəttində kimsə keçəndə (gündə max 1–2, `screen=leaderboard`).
- `LEAGUE_CLOSE_TO_PROMOTION` *(yeni)* — yüksəlmə zonasına 1–2 yer / az XP qalanda (`screen=leaderboard`).
- `LEAGUE_DEMOTION_RISK` *(yeni)* — bazar günü düşmə zonasındadırsa (`screen=leaderboard`).
- `LEAGUE_STARTED` *(yeni)* — bazar ertəsi yeni liqa qrupu başlayanda.
- `GAME_IN_PROGRESS` *(yeni)* — yarımçıq mini-oyun / Cütünü tap cəhdi.

### 3.4. Enerji, sandıqlar, boost və nailiyyətlər (`rewards_energy_v1`)
- `ENERGY_FULL` *(yeni — mobilda lokal da işləyir)* — `max_energy`-yə çatanda (`screen=energy`).
- `DAILY_FREE_ENERGY` *(yeni)* — günün pulsuz enerjisi istifadə edilməyibsə (`screen=energy`).
- `CHEST_UNCLAIMED` *(yeni)* — gündəlik / məqsəd / mövzu sandığı hazırdır, açılmayıb (`screen=rewards`).
- `XP_BOOST_EXPIRING` *(yeni)* — aktiv XP boost-un son 5 dəqiqəsi (`screen=daily_study`).
- `ACHIEVEMENT_UNLOCKED` / `MEDAL_EARNED` *(mövcud activity)* — paylaşım təklifli push/in-app (`screen=achievements`).
- `ACHIEVEMENT_NEAR` *(yeni)* — hədəfə ≥ 85% çatıbsa (`screen=achievements`).
- `PERSONAL_RECORD` *(yeni)* — yeni şəxsi rekord (əsasən in-app / opsional push).

### 3.5. İmtahan, sınaq, esse və tədris (`exams_study_v1`)
- `WEEKLY_SUMMARY` *(mövcud)* — Bazar ertəsi 09:00 (`Asia/Baku`, `screen=weekly_report`).
- `WEAK_TOPIC` *(mövcud)* — zəif mövzu təkrarı (`screen=weak_topics`, `subjectId`, `topicId`).
- `ESSAY_REVIEWED` *(mövcud)* — esse qiymətləndirildikdə (`screen=essay_result`, `attemptId`).
- `EXAM_90_DAYS` *(mövcud)* → **`EXAM_COUNTDOWN`** *(genişləndirilmiş)* — `90, 60, 30, 14, 7, 3, 1` gün və imtahan günü (`screen=exams`).
- `ATTEMPT_IN_PROGRESS` *(yeni)* — yarımçıq sınaq qalıb (2 saat və 24 saat sonra, `screen=resume_attempt`, `attemptId`).
- `MISTAKES_DUE` *(yeni)* — həll edilməmiş səhv sual sayı ≥ 5 olduqda (`screen=mistakes`).
- `NEW_CONTENT` *(yeni)* — istifadəçinin track-ında yeni sınaq / mövzu dəsti çıxanda (`screen=exams`).

### 3.6. Almaz, təkliflər, promo, referral və abunə (`offers_v1`)
- `REFERRAL_REWARD` *(mövcud)* — `REWARDED` statusunda (`screen=referral`).
- `REFERRAL_PENDING` *(yeni)* — dost kodu tətbiq edib, ilk testini bitirəndə mükafat veriləcək (`screen=referral`).
- `ENTITLEMENT_GRANTED` *(mövcud)* — paket/icazə verildikdə (`screen=store`).
- `MONTHLY_TO_YEARLY` *(mövcud)* — illik plana keçid təklifi (`screen=subscription`).
- `PERSONAL_OFFER` *(mövcud)* — fərdi endirim (`screen=store` / `promo`).
- `PROMO_RECEIVED` *(yeni)* — yeni promo kod verildikdə (`screen=promo`, `promoCode`).
- `PROMO_EXPIRING` *(yeni)* — bitməsinə 24 saat qalanda (`screen=promo`, `promoCode`).
- `SUBSCRIPTION_EXPIRING` / `SUBSCRIPTION_RENEWED` *(yeni)* — abunəlik xatırlatması (`screen=subscription`).
- `WALLET_ADJUSTED` *(yeni)* — admin almaz düzəlişi / bonus (`screen=store`).

### 3.7. Onboarding və Geri çağırma (`daily_study_v2` / `offers_v1`)
- `ONBOARDING_FIRST_LESSON` *(yeni)* — qeydiyyatdan 2 saat və 24 saat sonra hələ ilk test yoxdursa.
- `DIAGNOSTIC_READY` *(yeni)* — diaqnostik tövsiyə hazırdır, mövzuya başlanmayıb.
- `REACTIVATION` *(mövcud)* — 3 / 7 / 14 / 30 gün fasilə mərhələləri; 30 gündən sonra tezlik avtomatik azaldılır.

### 3.8. Sistem, təhlükəsizlik, dəstək və moderasiya (`system_v1` — transactional)
- `SUPPORT_REPLIED` *(yeni)* — dəstək müraciətinə admin cavab yazanda (`screen=support`). **Söndürülmür, həmişə Inbox + Push gedir.**
- `QUESTION_REPORT_RESOLVED` *(yeni)* — bildirilən suala baxılanda (`screen=notifications_inbox`).
- `PAYMENT_SUCCEEDED` / `PAYMENT_FAILED` *(yeni)* — ödəniş təsdiqi və ya uğursuz yeniləmə (`screen=subscription`).
- `NEW_DEVICE_LOGIN` / `PASSWORD_CHANGED` *(yeni)* — təhlükəsizlik xəbərdarlığı (`screen=devices`).
- `MODERATION_ACTION` / `IDENTITY_RESET` *(yeni)* — moderasiya nəticəsi (`screen=profile`).
- `APP_UPDATE_REQUIRED` *(yeni)* — kritik yeniləmə (yalnız in-app banner / admin broadcast).

---

## 4. Android Kanalları və iOS Kateqoriyaları

| Android `channel_id` | Ad (AZ) | iOS `categoryIdentifier` | Action-lar |
|---|---|---|---|
| `daily_study_v2` *(mövcud)* | Gündəlik məşq | `izi_reminder` | `start_practice`, `remind_later` |
| `hazirol_push_v2` *(mövcud, legacy default)* | HazırOl bildirişləri | `izi_push` | `start_practice` |
| `friend_streaks_v1` | Dost seriyaları | `izi_friend_streak` | `start_practice`, `accept_friend_streak` (`streakId`), `open_friend_streaks` |
| `social_v1` | Sosial və lent | `izi_social` | `open_post`, `open_comments` |
| `leagues_v1` | Liqa və reytinq | `izi_league` | `open_leaderboard` |
| `exams_study_v1` | Sınaqlar və tədris | `izi_study` | `start_practice` |
| `rewards_energy_v1` | Enerji və mükafatlar | `izi_rewards` | `open_energy` |
| `offers_v1` | Təkliflər və promo | `izi_offers` | `open_store` |
| `system_v1` | Sistem və təhlükəsizlik | `izi_system` | `open_support` |

---

## 5. FCM `data` Payload və Deep-Link Kontraktı

```json
{
  "notificationId": "uuid",
  "campaign": "FRIEND_STREAK_INVITE",
  "kind": "FRIEND_STREAK_INVITE",
  "category": "FRIEND_STREAKS",
  "channel": "friend_streaks_v1",
  "screen": "friend_streak_invite",
  "title": "Aylin səni ortaq seriyaya dəvət edir!",
  "body": "Hər gün birlikdə məşq edib seriyanı qoruyun.",
  "streakId": "uuid",
  "userId": "uuid",
  "postId": "uuid",
  "attemptId": "uuid",
  "subjectId": "uuid",
  "topicId": "uuid",
  "promoCode": "YENI2027",
  "openComments": "false"
}
```

**Dəstəklənən `screen` dəyərləri (mobil whitelist):**
`daily_study`, `weekly_report`, `streak`, `streak_friends`, `streak_repair`, `friend_streak_invite`, `feed`, `post`, `profile`, `find_friends`, `leaderboard`, `league_result`, `exams`, `essay_result`, `resume_attempt`, `weak_topics`, `mistakes`, `energy`, `rewards`, `store`, `promo`, `referral`, `subscription`, `achievements`, `support`, `devices`, `notifications_inbox`, `home`.

> Backend-in göndərdiyi köhnə/böyük hərfli dəyərlər (`HOME`, `STORE`, `WEEKLY_SUMMARY`, `REFERRAL`, `LEADERBOARD` və s.) mobildə `NotificationRoute.fromMessageData()` tərəfindən avtomatik normalizasiya olunur.

---

## 6. Genişləndirilmiş API Kontraktı (Geri uyğun!)

### 6.1. `GET/PUT /api/v1/notifications/preferences`
Mövcud `streak`, `study`, `offers`, `revision` sahələri **dəyişmir**. Aşağıdakı yeni opsional sahələr əlavə olunmalıdır (partial PUT — göndərilməyən dəyər qorunur):

```json
{
  "revision": 4,
  "streak": true,
  "study": true,
  "offers": false,
  "reminders": true,
  "friendStreaks": true,
  "social": true,
  "leagues": true,
  "studyProgress": true,
  "energyAndRewards": true,
  "quietHoursEnabled": true,
  "quietHoursStart": "23:00",
  "quietHoursEnd": "08:30"
}
```

- `streak=false` göndəriləndə legacy klientlər üçün `reminders` də `false` edilir.
- Transactional kateqoriya (`SECURITY`, `PAYMENT`, `SUPPORT_REPLIED`, `MODERATION_ACTION`) istifadəçi tərəfindən söndürülmür.

### 6.2. `GET /api/v1/notifications` (Ümumi Inbox)
Mövcud cavab list-i (`[{ id, title, body, data, sentAt }]`) dəstəklənir. Gələcək əlavələr:
- `read: boolean` sahəsi hər elementdə
- `GET /api/v1/notifications/unread-count` → `{ "unreadCount": 3 }`
- `POST /api/v1/notifications/read` (hamısını oxunmuş say) və `POST /api/v1/notifications/read-batch` (`{ "ids": [...] }`)

### 6.3. `GET /api/v1/social/activity`
Mövcud `FOLLOW`, `KUDOS`, `COMMENT`, `FRIEND_STREAK_NUDGE`, `ACHIEVEMENT`, `MEDAL` növlərinə əlavə olunmalıdır:
- `FRIEND_STREAK_INVITE` (optional `streakId` sahəsi ilə)
- `FRIEND_STREAK_ACCEPTED`
- `FRIEND_STREAK_DECLINED`
- `FRIEND_STREAK_EXPIRED`
- `FRIEND_STREAK_PARTNER_DONE`
- `FRIEND_STREAK_MILESTONE`
- `FRIEND_STREAK_RISK`
- `FRIEND_STREAK_ENDED`

---

## 7. Verilənlər Bazası və Anti-Spam / Rate-Limit Qaydaları

### Yeni / yenilənən cədvəllər və sütunlar
- `notifications`: `+ category`, `+ campaign`, `+ dedup_key UNIQUE (user_id, dedup_key)`, `+ read_at TIMESTAMPTZ`, `+ channel_id`, `+ group_key`.
- `notification_preferences`: `+ reminders`, `+ friend_streaks`, `+ social`, `+ leagues`, `+ study_progress`, `+ energy_and_rewards`, `+ quiet_hours_enabled`, `+ quiet_hours_start`, `+ quiet_hours_end`.
- `notification_delivery_log`: `(user_id, campaign, target_id, baku_day, sent_at, status, fcm_message_id)` — analitika və təkrar qoruyucusu üçün.

### Məcburi Anti-Spam qaydaları
1. **Dedup açarı:** `"{campaign}:{target_id}:{baku_day}"` — eyni gündə təkrar push göndərilmir.
2. **Günlük limit:** Avtomatik aktivləşdirmə/marketinq kampaniyaları üçün maksimum **3–4 push / istifadəçi / Bakı günü**. İstifadəçi-tetikləyən `FRIEND_NUDGE`, `FRIEND_STREAK_INVITE`, `COMMENT`, `ESSAY_REVIEWED`, `SUPPORT_REPLIED`, `SECURITY` bu limitdən kənardır.
3. **Sakit saatlar (`Asia/Baku`):** Default `23:00–08:30`. `SECURITY`, `PAYMENT`, `ESSAY_REVIEWED` xaric qalan bütün push-lar səhər `quietHoursEnd`-ə təxirə salınır və ya skip edilir.
4. **Ağıllı susdurma (Suppression):**
   - İstifadəçi həmin gün məşq edibsə: `DAILY_REMINDER`, `STREAK_RISK`, `FRIEND_STREAK_RISK`, `FRIEND_STREAK_PARTNER_DONE`, `FRIEND_NUDGE` getmir.
   - İstifadəçi son 5 dəqiqədə tətbiqdə aktivdirsə: tədris/təklif push-u əvəzinə in-app banner.
   - Qarşılıqlı blok / mute varsa: sosial və friend streak bildirişləri tam dayanır.
   - 30+ gün qeyri-aktiv istifadəçi: yalnız həftədə 1 yumşaq `REACTIVATION` (sonra 14 gündən bir).
5. **Admin Panel idarəetməsi:**
   - Hər yeni `campaign` üçün: `enabled` açarı, günlük limit, vaxt (`Asia/Baku`), başlıq/mətn şablonu (`{{firstName}}`, `{{streak}}`, `{{partnerName}}`, `{{xpGap}}`), `dry-run` önizləmə, göndərilmə/açılma/conversion metrikaları.
   - `custom` push formunda 8 kanaldan və `screen` whitelist-dən seçim.
