# Hazır Ol · İzi — Sıfırdan İdeal Backend Arxitekturası və Tələblər Sənədi

**Versiya:** 1.0 (Greenfield Blueprint)  
**Tarix:** 2026-12-24  
**Status:** Köhnə backend/Swagger-dən tam müstəqil — sıfırdan optimal dizayn  
**Hədəf tətbiq:** Hazır Ol · İzi (`iOS` & `Android`, Flutter `0.6.0+22`)  
**Auditoriya:** Backend Arxitektor / Lead Engineer, Security, DevOps, QA, Product

---

## 1. İcra Xülasəsi və Ən Yaxşı Texniki Seçimlər

Bu sənəd **köhnə backend-i tamamilə kənara qoyub**, Hazır Ol · İzi tətbiqinin bütün ekranlarını, oyunlaşdırma mexanikalarını, DİM sınaqlarını, monetizasiyasını və sosial funksiyalarını sıfırdan **təhlükəsiz, sürətli, ucuz saxlanılan və miqyaslana bilən** şəkildə qurmaq üçün seçilmiş **ən optimal texniki qərarları** ehtiva edir.

### Seçilmiş Stack (Final Qərarlar)

| Qat | Seçilmiş Variant | Niyə ən yaxşı seçimdir? |
|---|---|---|
| **Arxitektura** | **Modular Monolith** (1 API servisi + 1 Async Worker prosesi) | Premature microservices qarışıqlığı yoxdur. Almaz + Enerji + Sınaq + Seriya kimi əməliyyatlar **tək ACID DB tranzaksiyasında** icra olunur. Gələcəkdə yük artarsa modullar asan ayrılır. |
| **Dil & Framework** | **Go 1.24+** (`chi` + `pgx` + `sqlc` + OpenAPI 3.1) | Çox aşağı yaddaş/CPU xərci, əla concurrency (canlı sınaqlarda və paralel enerji/cüzdan sorğularında), compile-time SQL tip təhlükəsizliyi. *(Qeyd: komanda yalnız JS/TS və ya Kotlin-də güclüdürsə, eyni modular monolith dizaynı **NestJS/Fastify** və ya **Kotlin + Spring Boot 3** ilə də 1:1 qurula bilər.)* |
| **Əsas Verilənlər Bazası** | **PostgreSQL 17** (Primary + Read Replica lazım olanda) | Maliyyə səviyyəli double-entry cüzdan jurnalı, `CHECK` constraint-lər, `JSONB` (avatar, sınaq bölmələri), `SELECT ... FOR UPDATE`, PITR backup. |
| **Keş / Queue / Reytinq** | **Redis 7** (Managed) | Rate limiting, isti kataloq keşi, real-time həftəlik reytinq Sorted Sets (Postgres source of truth olmaqla), distributed lock. |
| **Etibarlı Event Növbəsi** | **Transactional Outbox Pattern** (Postgres `outbox_events` + Worker) | Push bildiriş, nailiyyət, sosial post, audit və analitika eventləri Redis çöksə belə **heç vaxt itmir**. |
| **Auth & Sessiya** | **Daxili Auth Modulu** (Argon2id + Ed25519 JWT + Rotating Refresh Token) | Ağır Keycloak administrasiyasına, ekstra RAM-a və vendor lock-in-ə ehtiyac yoxdur. OTP e-poçt, Google/Apple Sign-In, tək/çox cihaz sessiya idarəsi və `DELETE /v1/account` tam nəzarətdədir. |
| **Fayl & Media Saxlama** | **Cloudflare R2** (S3-uyğun) + **CDN** | Egress trafik xərci sıfıra yaxındır (şəkil, 512×512 avatar, İngilis dili dinləmə audio faylları üçün böyük qənaət). Private bucket + presigned URL. |
| **Ödəniş & Abunəlik** | **Apple StoreKit 2 + Google Play Billing v7** (server-side təsdiq + webhook) | Birbaşa mağaza doğrulaması, sıfır üçüncü tərəf komissiyası *(alternativ olaraq komanda sürəti üçün **RevenueCat** istifadə edilə bilər, amma double-entry almaz jurnalı yenə öz Postgres-də qalmalıdır).* |
| **Push & E-poçt** | **FCM HTTP v1 + APNs** (push), **AWS SES / Resend** (transactional OTP) | Yüksək deliverability (SPF/DKIM/DMARC), aşağı qiymət, şablon dəstəyi. |
| **WAF / CDN / DNS** | **Cloudflare** (Full Strict TLS 1.3) | DDoS müdafiəsi, bot/credential-stuffing filtri, geo/rate qaydaları. |
| **Hosting & Region** | **EU Central (Frankfurt — `eu-central-1`)** | Bakıya ən yaxşı gecikmə (~45–60 ms) + GDPR uyğunluğu. Managed Cloud Run / ECS Fargate + Managed Postgres. |
| **Observability** | **OpenTelemetry + Grafana Cloud/Sentry** | Correlation ID, strukturlaşdırılmış JSON log (PII maskalanmış), p95 gecikmə, ledger uyğunsuzluq alertləri. |

### Nəyə görə vahid biznes qərarları qəbul edildi?
1. **Tək virtual valyuta — Almaz (`diamonds`):** Köhnə `coins` konsepti ləğv edilir. Hər alış, mükafat və xərcləmə tək double-entry jurnaldan keçir.
2. **Tək vaxt zonası qaydası — `Asia/Baku` (UTC+4):** Bütün gündəlik/həftəlik seriya, hədəf, reklam limiti, pulsuz enerji və liqa sıfırlanmaları Bakı vaxtı ilə hesablanır (DST yoxdur).
3. **Server həmişə Single Source of Truth-dur:** Klientdən gələn XP, bal, ulduz, almaz, enerji, qiymət, sınaq vaxtı və reklam mükafatına **heç vaxt** etibar edilmir.
4. **Liqa eligibility qaydası:** Həftəlik reytinqə qoşulmaq üçün **`2` fərqli dərsi keçmək (`>= 50%`)** tələb olunur (testə girib çıxmaqla spama qarşı).

---

## 2. Sistem Arxitekturası

```mermaid
flowchart LR
  Mobile["Flutter App (iOS / Android)"] --> CF["Cloudflare WAF / CDN / TLS 1.3"]
  Admin["Admin Web Panel (MFA + IP Allowlist)"] --> CF
  Webhooks["Apple / Google / AdMob SSV"] --> CF

  CF --> API["Modular Monolith API (Go 1.24+)"]
  CF --> R2["Cloudflare R2 (Media / Audio / Avatars)"]

  API --> PG["PostgreSQL 17 (Source of Truth)"]
  API --> Redis["Redis 7 (Cache / RateLimit / ZSET)"]
  API --> R2

  Worker["Async Worker + Baku Scheduler"] --> PG
  Worker --> Redis
  Worker --> FCM["FCM / APNs Push"]
  Worker --> SES["AWS SES / Resend (OTP Email)"]
  Worker --> IAP["App Store / Play Integrity APIs"]
```

### Bounded Context-lər (Kod Modul Strukturu)
1. `identity` — auth, OTP, Google/Apple Sign-In, cihaz sessiyaları, hesab silmə, data export.
2. `profile` — profil, username, hibrid avatar JSON/PNG, onboarding diaqnostika, `study_preferences`, public profil.
3. `catalog` — istiqamətlər (tracks), fənlər, mövzular, dərslər, sual bankı (MCQ/Open/Listening/Essay), CMS, sual bildirişləri.
4. `learning` — adi dərslər, cavab yoxlama, pulsuz təkrar növbəsi, səhv arxivi, spaced repetition, günlük plan/proqnoz.
5. `exams` — DİM tipli mövzu/fənn/ümumi sınaqlar, fərdi məşq, vaxtlı sessiyalar, auto-submit, esse yoxlanışı.
6. `energy` — enerji balansı (`25`), saatlıq bərpa, gündəlik pulsuz claim, combo bonus, almaz refill.
7. `economy` — double-entry almaz cüzdanı, mağaza, sandıqlar, gücləndiricilər (`freeze`, `xp_boost`, `hint`), IAP/abunəlik, AdMob SSV.
8. `gamification` — seriya/freeze/repair, 10 liqa, reytinq, 30×3 nailiyyət, 12 medal, 17 şəxsi rekord, home widget snapshot.
9. `social` — izləmə, dost axtarışı, lent, 24s hekayələr, kudos, gündəlik lent sualı, referral/QR.
10. `notifications` — push tokenlər, şablonlar, `Asia/Baku` kampaniyalar, bannerlər.
11. `support` — FAQ, hüquqi sənədlər (az), dəstək müraciətləri, sual şikayətləri.
12. `admin` — rol əsaslı idarəetmə, CMS publish validasiyası, esse qiymətləndirmə növbəsi, audit log, maliyyə uzlaşması.

---

## 3. Təhlükəsizlik, Məxfilik və Store Uyğunluğu (Tam Checklist)

### 3.1 Autentifikasiya və Sessiya Təhlükəsizliyi
- **Parol saxlanması:** `Argon2id` (memory `64 MB`, iterations `3`, parallelism `1`, unique salt). Minimum uzunluq `8`, zəif/sızmış parol yoxlaması (HaveIBeenPwned k-anonymity).
- **Access Token:** **Ed25519 (EdDSA)** imzalı JWT, qısa ömür: **`15 dəqiqə`**. Public key-lər `kid` ilə rotasiya olunur.
- **Refresh Token:** **Opaque 256-bit CSPRNG** token, DB-də yalnız **`SHA-256` hash** saxlanır. Ömür: `30 gün`.
  - **Rotation + Reuse Detection:** Hər refresh köhnə tokeni ləğv edir. Əgər ləğv edilmiş token təkrar göndərilərsə → bütün **token ailəsi** dərhal ləğv olunur (`401 SESSION_COMPROMISED`).
- **Tək/Aktiv cihaz nəzarəti:** İstifadəçi cihazlarını görə/çıxara bilər. Eyni anda aktiv sessiya limiti aşılarsa köhnə sessiya `401 SESSION_REPLACED` alır.
- **OTP Təhlükəsizliyi:**
  - `6` rəqəmli **CSPRNG** kod, DB-də `HMAC-SHA256(code, otp_pepper)` kimi saxlanır.
  - TTL: **`5 dəqiqə`**. Max səhv cəhd: **`5`** (sonra lockout + yeni kod tələb olunur).
  - Resend cooldown: **`60 san`**, maksimum `5/saat` per email və `10/saat` per IP.
  - User enumeration müdafiəsi: `forgot-password` və `resend-otp` hər halda standart `200 OK` mesajı qaytarır.
- **Google Sign-In:** Server `idToken`-i Google JWKS ilə imzasını, `iss`, `exp`, `aud` (Web/iOS client IDs) və `email_verified == true` sahələrini yoxlayır.
- **Apple Sign-In (iOS App Store MƏCBURİDİR):**
  - Server `identityToken` JWT-sini Apple JWKS ilə imzasını, `iss`, `aud` (bundle ID), `exp` və **`nonce`** dəyərini yoxlayır.
  - Private relay (`@privaterelay.appleid.com`) tam dəstəklənir; `fullName` yalnız ilk girişdə gəldiyi üçün server ilk dəfə yazır, sonra boş gələrsə üstünə yazmır.
- **Hesab birləşdirmə (Account Linking):** Eyni təsdiqlənmiş e-poçtla həm Google/Apple, həm parol girişi olarsa, yeni dublikat hesab yaratmaq əvəzinə yalnız **provider e-poçtu verified etdikdə** təhlükəsiz birləşdirilir (pre-account takeover qarşısı).

### 3.2 Avtorizasiya (OWASP API1 / API3 / API5)
- **Deny-by-default:** Hər endpoint açıq şəkildə `public` və ya `auth` + `role/permission` elan edilir.
- **BOLA / IDOR müdafiəsi:** Hər `:attemptId`, `:reportId`, `:fileId`, `:notificationId` sorğusunda `WHERE id = $1 AND user_id = $current_user` məcburidir.
- **Public profil sızıntısızlığı:** Public DTO-larda heç vaxt `email`, `phone`, `deviceId`, `ip`, `passwordHash`, `walletBalance`, `subscriptionDetails` olmur.
- **Admin təcridi:** Admin endpointlər ayrı prefix/host (`admin-api.hazirol.az` və ya ayrı RBAC guard), **məcburi MFA (TOTP/Passkey)**, opsional IP allowlist və **dəyişməz `admin_audit_log`** ilə qorunur.

### 3.3 İqtisadiyyat, Ödəniş və Anti-Cheat Təhlükəsizliyi
- **Double-Entry Ledger:** `diamond_wallets.balance` heç vaxt birbaşa `UPDATE` edilmir; yalnız `diamond_ledger`-ə sətir əlavə edilməsi ilə eyni tranzaksiyada dəyişir. `CHECK (balance >= 0)`. Gecəlik **reconciliation job** `SUM(ledger.delta) == wallet.balance` yoxlayır; 1 almaz fərq varsa P0 alert!
- **İdempotentlik (`Idempotency-Key`):** Bütün `POST`/`PUT` mutasiyalarında (alış, refill, chest claim, repair, exam start, ad claim, answer) `(user_id, key)` DB-də saxlanır, **request payload hash** yoxlanılır:
  - Eyni key + eyni payload → keşlənmiş cavab qaytarılır (ikinci dəfə tutulmur/yazılmır).
  - Eyni key + fərqli payload → `422 IDEMPOTENCY_KEY_REUSED`.
- **Race Condition müdafiəsi:** Enerji və almaz mutasiyaları `SELECT ... FROM ... WHERE user_id = $1 FOR UPDATE` ilə seriyalaşdırılır.
- **IAP Qəbz Doğrulaması:**
  - **Apple:** App Store Server API / StoreKit 2 **JWS imzalı** əməliyyat doğrulaması + App Store Server Notifications V2 webhook.
  - **Google:** Google Play Developer API (`purchases.products.get` / `subscriptionsv2.get`) + Real-time Developer Notifications (Pub/Sub push).
  - DB-də `UNIQUE(provider, external_transaction_id)`. Refund/Revoke webhook-u gəldikdə avtomatik ledger `REFUND` qeydi və entitlement ləğvi.
- **Rewarded Ad Anti-Fraud:** Klientdən gələn "reklama baxdım" sorğusuna inanılmır! Yalnız **AdMob SSV (Server-Side Verification)** ECDSA imzası, `transaction_id UNIQUE` (replay müdafiəsi) və gündəlik Bakı limiti (`3/gün`) yoxlandıqdan sonra `+5 almaz` və ya `+5 enerji` yazılır.
- **Quiz / Sınaq Anti-Cheat:**
  - Düzgün cavablar və izahlar **sual verilən an klientə GÖNDƏRİLMİR** (yalnız `/check` və ya `/finish` zamanı).
  - Təkrar sual/gün üzrə XP farm limiti; ödənişli sınaqlar liqa XP-si vermir.
  - Sınaq taymeri **yalnız server `expires_at`**-a əsaslanır; vaxt bitəndən sonra gələn cavablar `409 EXAM_EXPIRED` alır.
  - Eyni istifadəçidən anormal sürət (məs., 200 ms-dən tez ardıcıl 10 düzgün cavab) `fraud_signals`-a düşür (leaderboard shadow-flag).
- **Referral Anti-Abuse:** `+50 almaz` yalnız dəvət olunan istifadəçi: (a) email/OAuth təsdiqlədikdə, (b) **ilk dərsini bitirdikdə**, (c) dəvət edənin cihaz/ödəniş/hesab izi ilə üst-üstə düşmədikdə, (d) aylıq maksimum referral cap-i aşmadıqda verilir.

### 3.4 Məlumat, Fayl, Şəbəkə və İnput Təhlükəsizliyi
- **TLS & Şifrələmə:** Hər yerdə TLS 1.3 (+ HSTS preload). Postgres/R2/Backup **AES-256 at-rest encryption**. Bütün sirrlər **Secret Manager / KMS**-də saxlanır (heç vaxt `.env` və ya git-də yox!).
- **SQL & Injection:** Yalnız parameterized SQL (`sqlc` / prepared statements). Dinamik SQL string concat **qadağandır**.
- **Fayl Upload Təhlükəsizliyi:**
  - **Presigned PUT** və ya stream upload (max ölçü: şəkil `5 MB`, audio `25 MB`).
  - Faylın uzantısına yox, **magic bytes**-a baxılır (`PNG/JPEG/WebP`, `MP3/M4A/AAC`).
  - İstifadəçi şəkilləri serverdə **yenidən kodlanır** (`512×512 PNG/WebP`, bütün EXIF/GPS metadata təmizlənir).
  - SVG upload istifadəçilər üçün **qadağandır** (XSS riski).
  - Admin sual import faylları (CSV/XLSX) sandboxed parser + formula injection müdafiəsi ilə emal olunur.
- **Rate Limiting (Redis Sliding Window + Cloudflare WAF):**
  | Qrup | Limit (nümunə) |
  |---|---|
  | Login / Register | `10 req / 15 dəq` per IP + `5 req / 15 dəq` per email |
  | OTP Verify | `5 cəhd` per OTP kodu |
  | OTP Resend / Forgot Password | `1 req / 60 san`, `5 req / saat` per email |
  | Public Read / Catalog | `120 req / dəq` per user/IP |
  | Answer / Check / Exam | `60 req / dəq` per user |
  | Wallet / Shop / Ad SSV | `20 req / dəq` per user |
  | Friend Search / Report | `30 req / dəq` per user |
- **HTTP Security Headers & CORS:** `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, JSON body max size (`256 KB`), JSON depth limit, API üçün dar CORS allowlist.
- **SSRF Müdafiəsi:** Banner `deepLink` və xarici URL-lər strict allowlist-dən keçir; server heç vaxt istifadəçidən gələn arbitrar URL-i fetch etmir.

### 3.5 Store, GDPR və Azərbaycan Qanunvericiliyi Uyğunluğu
- **App Store / Google Play Məcburi:**
  - **Hesab silinməsi (`DELETE /v1/account`):** Tətbiq daxilində 2 addımlı təsdiq + ayrıca **web deletion URL** (Google Play Data Safety tələbi).
  - **Apple Sign-In** (Google ilə giriş olduğu üçün) + **Apple token revocation** (hesab silinəndə).
  - **Restore Purchases** və abunə ləğv/idarə etmə linki.
  - Real IAP qiymətləri mağazadan gəlir; pulsuz sınaq müddəti və avtomatik yeniləmə şərtləri açıq göstərilir.
- **Fərdi məlumatların qorunması (Azərbaycan Qanunu + GDPR prinsipləri):**
  - **Razılıq jurnalı (`consent_records`):** Terms/Privacy versiyası, tarix, IP hash (qeydiyyatda və yeniləmədə).
  - **Data Export (`GET /v1/account/export`):** İstifadəçi öz profil, nəticə, nailiyyət və əməliyyat məlumatlarını JSON kimi yükləyə bilər.
  - **Silinmə axını:** Dərhal sessiya/push ləğvi + PII anonimləşdirmə + **30 gün** ərzində hard purge (yalnız qanuni maliyyə jurnalı anonim `user_ref` ilə saxlanır).
  - **Log təmizləmə:** Loglarda heç vaxt JWT, OTP, parol, email, IP (hash istisna) və ya tam qəbz yazılmır.

---

## 4. Domen Qaydaları və Dəqiq Parametrlər

| Modul | Dəqiq Parametr / Qayda |
|---|---|
| **Vaxt zonası** | `Asia/Baku` (UTC+4). Gün ordinalı = `floor(epoch_ms(YYYY-MM-DD 00:00Z)/86400000)`. Həftə = Bazar ertəsi `00:00`. |
| **Gündəlik hədəf** | Seçimlər: `10`, `20`, `30` (ümumi aralıq `1..200`, default `10`). |
| **Ulduz & Keçid** | `>= 90% → 3★`, `>= 70% → 2★`, `>= 50% → 1★ (keçdi)`, `< 50% → 0★`. |
| **Mövzu tamamlama** | Mövzudakı **bütün adi dərslər** `>= 1★` almalıdır. Ödənişli sınaqlar xəritəni **bağlamır**. |
| **Spaced repetition** | Səhv intervalları: **`[1, 2, 4, 7, 14]` gün**. |
| **Enerji** | `max=25`, `initial=6`, bərpa `1 / 60 dəq`, pulsuz günlük claim `+5` (1/gün), 5 ardıcıl düzgün `+5`, video `+5`, tam doldurma **`60 almaz`**. Adi dərsdə yalnız ilk səhvdə `-1`; təkrarda/sınaqda/Plus-da **`0`**. |
| **Almaz paketləri** | `50 (0.99₼)`, `120 (1.99₼)`, `350 (4.99₼)`, `800 (9.99₼)`, `2000 (19.99₼)`. *(Real qiymət store-dan gəlir.)* |
| **Mağaza əşyaları** | `STREAK_FREEZE = 30`, `XP_BOOST = 25` (`+15 dəq 2× XP`, stack olunur), `HINT = 10`, `STREAK_REPAIR = 20`, `ENERGY_REFILL = 60`. |
| **Pulsuz almaz** | Gündəlik sandıq `+10`, Gündəlik hədəf sandığı `+10 + 15 dəq 2× XP`, Mövzu sandığı `+25` (tək indeksli & sonuncu olmayan mövzuda, 1 dəfə), Reklam `+5` (max `3/gün`), Referral `+50` (anti-abuse ilə). |
| **Seriya (Streak)** | `covered = practice ∪ repair ∪ freeze`. Donma ehtiyatı **yalnız bütün boşluğu bağlaya bilirsə** xərclənir. `repair` yalnız `1` günlük qırılmada (`today` məşq edilib, `today-1` boş, `today-2` aktiv). |
| **DİM 2026 Magistratura** | Pulsuz diaqnostika `19` sual / `36 dəq` (`10+5+4`). Fərdi məşq `20` yeni sual / `50` almaz (`60` A/B). Mövzu sınağı `15` sual / `20 dəq` / `70` almaz (`3`-lü dəst `170`, əvvəlki alışlar çıxılır). Ümumi sınaq test `95` sual / `180 dəq` / `350` almaz (`50` Məntiq [5 açıq], `25` İnf [5 açıq], `20` Xarici dil [2 açıq + dinləmə]). Esse `30 dəq` / max `5` bal (`PENDING_REVIEW` → `0` göstərilmir!). |
| **Liqa (10 pillə)** | Bürünc `0`, Gümüş `250`, Qızıl `500`, Zümrüd `750`, Almaz `1000`, Yaqut `1250`, Safir `1500`, Ametist `1750`, Obsidian `2000`, İzi `2500 XP`. Eligibility: `2` fərqli keçilmiş dərs. |
| **Avatar (16 parametr)** | `version>=1`, `look 0..1`, `fabric 0..4`, `skin 0..14`, `shirt 0..9`, `top 0..23`, `eyes 0..17`, `mouth 0..17`, `hairColor 0..9`, `hair 0..27`, `glasses 0..19`, `accessory 0..18`, `detail 0..5`, `beard 0..13`, `mustache 0..13`, `backdrop 0..9`, `outfit 0..39` (`outfit=4` → `>=250 XP`, `outfit=5` → `>=1000 XP`). |
| **Nailiyyət / Medal / Rekord** | **`30` nailiyyət × `3` pillə (`90` hədəf)**, **`12` daimi medal**, **`17` şəxsi rekord** (`11` günlük + `6` həftəlik + `recoveries`/`steadyWeeks`/`strongDays`). |
| **Push kanalları** | Android: `hazirol_push_v2`, `daily_study_v2`; iOS: `izi_push`, `izi_reminder`; action: `start_practice`, `remind_later`; səs: `izi_notif` / `izi_notif.caf`. |

---

## 5. Təmiz Greenfield API Səthi (`/v1/*`)

### 5.1 Auth & Account (`/v1/auth/*`, `/v1/account/*`)
```http
POST   /v1/auth/register                  # email, password, name, surname, onboardingDraft?
POST   /v1/auth/otp/verify                # email, code
POST   /v1/auth/otp/resend                # email
POST   /v1/auth/login                     # email, password, deviceInfo
POST   /v1/auth/oauth/google              # idToken, deviceInfo
POST   /v1/auth/oauth/apple               # identityToken, nonce, fullName?, deviceInfo
POST   /v1/auth/refresh                   # refreshToken (rotating!)
POST   /v1/auth/logout                    # current device
POST   /v1/auth/password/forgot           # email
POST   /v1/auth/password/reset            # token/code, newPassword
POST   /v1/auth/password/change           # oldPassword, newPassword

GET    /v1/account                        # Tam öz profil + preferences + activeTrack + avatar
PATCH  /v1/account                        # name, surname, username, avatar(JSONB), avatarFileId
DELETE /v1/account                        # Self-deletion (Apple/Google Play məcburi)
GET    /v1/account/export                 # JSON data export (GDPR)
GET    /v1/account/devices                # Aktiv sessiyalar
DELETE /v1/account/devices/:deviceId      # Cihaz sessiyasını ləğv et
PUT    /v1/account/onboarding/diagnostic  # 3 sual diaqnostika + dailyGoal + reminderTime → recommendedTopicId
GET    /v1/account/preferences            # StudyPreferences + hiddenSubjectIdsByTrack
PUT    /v1/account/preferences
POST   /v1/account/avatar/upload-url      # Presigned R2 PUT URL (512×512 PNG)
```

### 5.2 Catalog, Home & Learning (`/v1/catalog/*`, `/v1/home`, `/v1/lessons/*`, `/v1/mistakes/*`)
```http
GET    /v1/home                           # Bundle: continueCard, recommendedTopic, overallPreparationPercent, banners, widgetSummary
GET    /v1/catalog/tracks                 # İstiqamətlər (active / coming_soon)
GET    /v1/catalog/tracks/:trackId/subjects
GET    /v1/catalog/subjects/:subjectId/topics    # Progress, stars, locked/completed, topicChestState
GET    /v1/catalog/topics/:topicId/quizzes       # YALNIZ adi dərslər (ödənişli sınaqlar ayrı!)

POST   /v1/lessons/sessions               # quizId → questions (correctOptionId gizli!)
POST   /v1/lessons/sessions/:id/check     # questionId, optionId, isRetry → correct/explanation/energyDelta/xpDelta
POST   /v1/lessons/sessions/:id/finish    # Server authoritative yekun: firstAttemptScore, stars, xp, streak, achievements, medals, records
POST   /v1/lessons/sessions/:id/hint      # questionId → hintText (-1 hint inventory, idempotent)

GET    /v1/mistakes                       # Səhv arxivi (filter: subjectId, dueOnly, status)
GET    /v1/mistakes/:questionId           # selectedLabel, correctLabel, explanation, nextReviewAt, mistakeCount
POST   /v1/mistakes/replay                # subjectId?, questionIds[]?

POST   /v1/questions/:questionId/report   # reason, note, quizId?, sessionId?
GET    /v1/content/saved                  # Yadda saxlanan sual/mövzular
POST   /v1/content/saved
DELETE /v1/content/saved/:type/:targetId
```

### 5.3 DİM / Magistratura Sınaqları (`/v1/exams/*`)
```http
GET    /v1/exams/catalog                  # diagnostic, custom_practice(availableNewCount!), topic_mocks, general_mocks
POST   /v1/exams/attempts                 # Idempotency-Key; planId/variantId → atomik almaz debit + frozen question order
GET    /v1/exams/attempts/active          # Yarımçıq cəhdlər ("Davam et")
GET    /v1/exams/attempts/history         # Bütün bitmiş cəhdlər (isRetake işarəsi ilə)
GET    /v1/exams/attempts/:id             # Bərpa (sections, questions, answers, flags, expiresAt)
PUT    /v1/exams/attempts/:id/answers/:qId # { label } və ya { answerText } (auto-save, idempotent)
PUT    /v1/exams/attempts/:id/flags/:qId  # { flagged: bool }
POST   /v1/exams/attempts/:id/submit      # Yekun təhvil (server vaxtında expired-dirsə autoSubmitted=true)
GET    /v1/exams/attempts/:id/result      # sectionScores, topicScores, recommendations, essayStatus (izahlar pulsuz!)
```

### 5.4 Energy, Wallet, Shop, Rewards & Billing (`/v1/energy/*`, `/v1/wallet/*`, `/v1/shop/*`, `/v1/rewards/*`, `/v1/billing/*`)
```http
GET    /v1/energy
POST   /v1/energy/claim-daily-free        # +5 (1/Baku day)
POST   /v1/energy/refill                  # Idempotency-Key, -60 almaz → 25 enerji

GET    /v1/wallet                         # balance, recentTransactions, adRemainingToday
GET    /v1/wallet/transactions            # cursor pagination, reason enum
GET    /v1/shop/items                     # packs, powerups, subscription plans, coming_soon
POST   /v1/shop/purchase                  # Idempotency-Key; STREAK_FREEZE|XP_BOOST|HINT

GET    /v1/rewards/state                  # streak, freezeCount, hintCount, xpBoostUntil, calendarDays, chests
POST   /v1/rewards/chests/daily/claim     # +10 (1/gün)
POST   /v1/rewards/chests/goal/claim      # +10 + 15 dəq 2× XP (1/gün, server dailySolved yoxlayır)
POST   /v1/rewards/chests/topic/claim     # subjectId, topicId → +25 (1 dəfə)
POST   /v1/rewards/streak/repair          # dayOrdinal, Idempotency-Key, -20 almaz

POST   /v1/billing/verify/apple           # signedTransactionInfo (StoreKit 2 JWS)
POST   /v1/billing/verify/google          # productId, purchaseToken
POST   /v1/billing/webhooks/apple         # ASN V2 (public, JWS signature verified)
POST   /v1/billing/webhooks/google        # RTDN Pub/Sub (public, OIDC JWT verified)
POST   /v1/billing/ads/ssv-callback       # AdMob ECDSA signature verified → +5 almaz / enerji
GET    /v1/billing/entitlements           # İzi Plus status, owned exam variants, expiry
```

### 5.5 Gamification, Leaderboard, Widget & Social
```http
GET    /v1/leaderboard/:period            # daily|weekly|monthly|all_time (displayName=ad+soyad, avatar, me, eligible)
GET    /v1/achievements                   # 30 × 3 pilləli vəziyyət + unlockedAt
GET    /v1/medals                         # 12 daimi medal
GET    /v1/records                        # 17 şəxsi rekord + activeDays/totalCorrect/longestStreak
GET    /v1/widget/snapshot                # Yığcam bitmask kalendar + streak + dailySolved/goal

GET    /v1/users/:userId/public           # PII-siz public profil
GET    /v1/social/search?q=...
GET    /v1/social/suggestions
POST   /v1/social/users/:userId/follow
DELETE /v1/social/users/:userId/follow
GET    /v1/social/feed?cursor=...
GET    /v1/social/stories
POST   /v1/social/stories/:storyId/seen
POST   /v1/social/posts/:postId/kudos
POST   /v1/social/posts/:postId/answer
GET    /v1/social/activity
GET    /v1/referral                       # code, shareUrl (QR), invitedCount, earnedDiamonds
POST   /v1/referral/apply                 # code
```

### 5.6 Notifications, Support & Admin
```http
GET    /v1/notifications
PUT    /v1/notifications/preferences
POST   /v1/notifications/push-tokens
DELETE /v1/notifications/push-tokens/:token
GET    /v1/support/faqs
GET    /v1/support/legal/:type
POST   /v1/support/tickets
GET    /v1/support/tickets

# Ayrı Admin API (MFA + RBAC + Audit Log)
# /admin/v1/catalog/*, /admin/v1/questions/* (bulk import + publish validation)
# /admin/v1/reports/questions/*, /admin/v1/essays/review-queue/*
# /admin/v1/users/*, /admin/v1/ledger/adjust (two-person approval tövsiyə olunur)
# /admin/v1/campaigns/*, /admin/v1/banners/*, /admin/v1/reconciliation/*
```

---

## 6. Məlumat Bazası Prinsipi (Əsas Cədvəl Qrupları)

- **Identity:** `users`, `user_identities (provider, subject UNIQUE)`, `sessions (refresh_token_hash UNIQUE, family_id)`, `otp_challenges`, `consent_records`, `account_deletions`.
- **Profile & Prefs:** `user_avatars (config JSONB, photo_key)`, `user_preferences`, `user_onboarding`.
- **Catalog:** `tracks`, `subjects`, `topics`, `quizzes`, `questions` (sabit UUID, `type`, `difficulty`, `status`, `audio_key`, `image_key`, `rubric JSONB`), `question_options` (sabit option UUID), `question_reports`.
- **Learning & Exams:** `lesson_sessions`, `lesson_answers`, `user_quiz_progress`, `user_mistakes (spaced repetition next_review_at)`, `exam_products`, `exam_attempts (frozen_order JSONB, expires_at, auto_submitted)`, `exam_answers`, `user_exam_entitlements`.
- **Economy (IMMUTABLE):** `diamond_wallets (CHECK balance >= 0)`, `diamond_ledger (idempotency_key UNIQUE)`, `user_energy (version INT)`, `store_receipts (UNIQUE provider, external_tx_id)`, `subscriptions`, `ad_rewards (UNIQUE tx_id)`, `idempotency_keys`, `referral_claims`.
- **Gamification:** `reward_state`, `calendar_days (user_id, day_ordinal, kind)`, `topic_chest_claims`, `xp_ledger`, `leaderboard_snapshots`, `user_achievements`, `user_medals`, `user_records`.
- **Social & System:** `user_follows`, `feed_posts`, `feed_kudos`, `story_views`, `push_tokens`, `notifications`, `banners`, `support_tickets`, `outbox_events`, `admin_audit_log`, `fraud_signals`.

---

## 7. Reliability, Performans, SLO və DevOps

| Metrika | Hədəf |
|---|---|
| **Availability** | `99.9%` (ayda ~43 dəq max downtime) |
| **API Latency (p95)** | Read/Catalog/Energy `< 200 ms`, Lesson check/Exam answer `< 150 ms` |
| **Backup & DR** | Continuous WAL archiving + gündəlik snapshot (**RPO ≤ 5 dəq**, **RTO ≤ 30 dəq**), rüblük restore testi |
| **Peak hazırlıq** | Bazar günü eyni vaxtlı canlı ümumi sınaq yükünə görə k6 load test (min `1,000` concurrent session) |
| **CI/CD** | Avtomatik lint + unit + **real Postgres Testcontainers** integration + **parallel race-condition testləri** (energy/wallet) + OpenAPI 3.1 contract check + zero-downtime `expand/contract` migration |
| **Mühit təcridi** | `dev`, `staging`, `prod` tam ayrı DB/Redis/R2/Apple Sandbox/Google Play License Tester açarları ilə |
| **Kritik Alertlər** | Ledger fərqi `!= 0`, payment webhook xətası, 5xx `> 1%`, outbox lag `> 2 dəq`, disk `> 80%`, push bounce spike |

---

## 8. Mərhələli Qurulum Planı (Sıfırdan Buraxılışa)

### Mərhələ 1 — Təməl + MVP Core (4–5 həftə)
- Repo, CI/CD, Terraform (Frankfurt), Postgres 17 + Redis 7 + R2 + OpenTelemetry + Cloudflare WAF.
- `identity` (email/OTP, Google, Apple, rotating refresh, `DELETE /v1/account`, data export).
- `profile` (avatar JSON/PNG, onboarding diaqnostika, preferences).
- `catalog` + `learning` (xəritə, adi dərs, ilk cəhd balı, pulsuz təkrar növbəsi, səhvlər, sual bildirimi) + minimal Admin CMS.
- `energy` (atomik `25` limit, saatlıq bərpa, pulsuz günlük claim).

### Mərhələ 2 — İqtisadiyyat, Oyunlaşdırma & Monetizasiya (3–4 həftə)
- `economy` (double-entry almaz cüzdanı, mağaza, sandıqlar, `freeze`, `xp_boost`, `hint`, `repair`).
- Real Apple StoreKit 2 + Google Play Billing v7 + webhooklar + AdMob SSV.
- `gamification` (seriya, 10 liqa, Redis ZSET leaderboard, 30×3 nailiyyət, 12 medal, 17 rekord, widget snapshot).
- `notifications` (FCM/APNs, `Asia/Baku` scheduler, bannerlər) + `support` + FAQ/Legal.

### Mərhələ 3 — DİM Sınaqları & Sosial (3–4 həftə)
- `exams` (19q diaqnostika, mövzu 3×15, fərdi məşq 20q, 95q ümumi sınaq + açıq cavab + audio dinləmə + esse yoxlama növbəsi + `isRetake` + topic/section analitika).
- `social` (izləmə, axtarış, lent, 24s hekayə, kudos, referral anti-abuse).
- Pen-test / OWASP API Top 10 audit, k6 load test, DR restore drill, App Store / Play Store buraxılış yoxlaması.

---

## 9. Buraxılışdan Əvvəl Mütləq Təsdiqlənəcək Yoxlama Siyahısı

- [ ] Heç bir klient sorğusu `price`, `xp`, `diamonds`, `energy`, `isCorrect` və ya `expiresAt` dəyərini özü diktə edə bilmir.
- [ ] Eyni anda 20 paralel `energy/consume` və `wallet/debit` sorğusunda balans mənfiyə düşmür və double-spend olmur.
- [ ] `SUM(diamond_ledger.delta) == diamond_wallets.balance` 100% bərabərdir (gecəlik job yaşıl).
- [ ] Duplicate `Idempotency-Key` və duplicate Apple/Google/AdMob webhook heç vaxt ikiqat kredit yazmır.
- [ ] `DELETE /v1/account` bütün sessiya, push token, R2 avatar və PII-ni təmizləyir; köhnə JWT dərhal `401` verir.
- [ ] `GET /v1/users/:id/public` cavabında sıfır PII (`email`, `phone`, `deviceId`).
- [ ] Bütün admin endpointlər MFA + RBAC + `admin_audit_log` arxasındadır.
- [ ] Staging-də Apple Sandbox, Google License Tester və AdMob Test SSV tam dövrə (alış → kredit → refund/cancel) keçib.
- [ ] `eu-central-1` Postgres backup restore testi real vaxtda uğurla icra olunub (`RTO ≤ 30 dəq`).
- [ ] OpenAPI 3.1 spesifikasiyası bütün endpointlərlə 100% uyğundur və Flutter client SDK/modelləri ondan yoxlanıb.
