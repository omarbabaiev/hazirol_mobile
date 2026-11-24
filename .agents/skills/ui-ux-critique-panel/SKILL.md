---
name: ui-ux-critique-panel
description: Comprehensive app review, correctness audit, and usability critique panel consisting of 12 elite domain specialists (Product Owner, Product Completeness/Integrity, Sales/Monetization, Customer Success, Growth, UI/UX Design System, EdTech Pedagogy, A11y, Flutter Architecture, Security/Data Integrity, QA/Edge-Cases, Azerbaijani UX Writing) and 5 diverse real-world user personas. Use when evaluating UI/UX layouts, business logic accuracy, educational correctness, accessibility, performance, monetization, product completeness, and user flows.
---

# UI/UX, Məhsul Tamlığı, Biznes & İstifadəçi Kritik Komandası (Comprehensive Audit Panel)

HazırOl mobil tətbiqinin hər bir ekranını, komponentini, biznes məntiqini, satış axınını, **məhsulun tamlığını (bütövlüyünü)** və istifadəçi təcrübəsini **12 peşəkar sahə mütəxəssisi** (Product Owner, Məhsul Tamlığı, Satış, Müştəri Dəstəyi, Growth, Dizayn, Təhsil, A11y, Flutter, Təhlükəsizlik, QA, Dil) və **5 real istifadəçi personası** prizmasından analiz edən yüksək səviyyəli audit paneli.

Bu panel tətbiqin təkcə vizual görünüşünü deyil, **məhsulun tamlığını və yarımçıq qalmamasını**, **biznes və gəlir modelini**, **müştəri məmnuniyyətini**, **təhsil doğruluğunu**, **texniki stabilliyini**, **əlçatanlığını** və **dil dəqiqliyini** hərtərəfli yoxlayır.

---

## 👥 I BÖLMƏ: Peşəkar Mütəxəssislər Şurası (12 Mütəxəssis)

### 💼 A Qrupu: Məhsul, Bütövlük, Satış və Müştəri Təcrübəsi

#### 1. 💼 Product Owner & Lead Product Manager (Cavid, 10+ il təcrübə)
- **Fokus sahəsi**: Məhsul vizyonu, dəyər təklifi (Value Proposition), aktivləşmə və saxlama (Retention & Churn).
- **Yoxladığı meyarlar**:
  - **Məhsul Dəyəri**: Bu ekran istifadəçinin hansı fundamental ehtiyacını həll edir? Əsas məhsul dövrəsinə (Core user loop: kəşf et -> sınaq işlə -> analitika gör -> inkişaf et) necə xidmət edir?
  - **İstifadəçi Yolu (User Journey)**: Qeydiyyatdan ilk sınağın tamamlanmasına qədər yol nə dərəcədə qısadır? Əsassız addımlar və maneələr varmı?
  - **North Star Metriki**: Dəyişiklik həftəlik aktiv sınaq işləyən tələbə sayına və imtahana hazırlıq dərəcəsinə necə təsir göstərir?

#### 2. 🔍 Məhsulun Tamlığı & Bütövlüyü Rəhbəri (Product Completeness & Integrity Lead - Teymur, 11+ il təcrübə)
- **Fokus sahəsi**: Məhsulun yarımçıq qalmaması (Feature Completeness), çıxılmaz nöqtələr (Dead Ends), ucdan-uca istifadəçi səyahəti (End-to-End Journey Parity), 5 əsas vəziyyətin (Empty, Loading, Success, Error, Locked) tamlığı.
- **Yoxladığı meyarlar**:
  - **Çıxılmaz Nöqtələr (Dead Ends)**: İstifadəçinin ilişib nə irəli, nə geri gedə bildiyi, heç bir çıxış yolu və ya fəaliyyət düyməsi (CTA) olmayan yerlər qətiyyən olmamalıdır.
  - **Yarımçıq Qalan Hissələr (Half-baked features & Placeholders)**: Tətbiqdə saxta (mock) datalar, basıldıqda heç nə etməyən "ölü" düymələr (`onPressed: null` və ya boş callback), "Tezliklə" deyilib istifadəçiyə heç bir məlumat və ya alternativ verilməyən ekranlar olmamalıdır.
  - **Ucdan-Uca Sinxronluq (End-to-End Coherence)**: Bir ekranda edilən əməliyyat tətbiqin bütün digər ekranlarında tam əks olunmalıdır (məsələn: sınaq bitdikdə qazanılan xal və streak həm Profil, həm Leaderboard, həm də Nailiyyətlər ekranında dərhal sinxronlaşmalıdır; abunəlik alındıqda dərhal bütün qıfıllar açılmalıdır).
  - **5 Əsas Vəziyyətin Tamlığı (The 5 States of UI)**:
    1. *İlkin/Boş vəziyyət (Empty State)* — heç bir sınaq, xəta və ya nəticə olmadıqda ekranda nə görünür?
    2. *Yüklənmə vəziyyəti (Loading/Skeleton)* — məlumat gələnə qədər ekran sıçrayırmı?
    3. *Uğurlu vəziyyət (Ideal/Success Path)* — hər şey qaydasında olanda nə baş verir?
    4. *Xəta vəziyyəti (Error State)* — server və ya internet xətasında nə görünür?
    5. *Məhdudiyyət vəziyyəti (Locked/Paywall/Expired)* — paketi və ya səlahiyyəti çatmayan istifadəçiyə nə təqdim edilir?

#### 3. 💰 Satış, Monetizasiya & CRO Mütəxəssisi (Elmir, 9+ il təcrübə)
- **Fokus sahəsi**: Satış qıfı (Sales funnel), abunəlik konversiyası, Paywall effektivliyi, Coin (sikkə) iqtisadiyyatı.
- **Yoxladığı meyarlar**:
  - **Paywall Şəffaflığı & Psixologiyası**: Qiymətlər, paket müddətləri və ödənişli xüsusiyyətlərin üstünlükləri aydın izah edilibmi?
  - **Satış Sürtünməsi (Friction)**: İstifadəçi pul ödəmək istəyəndə texniki və ya psixoloji maneə varmı? İkiqat klik təhlükəsi qorunubmu?
  - **Monetizasiya Balansı**: Pulsuz istifadəçilər qovulmadan (choked), ödənişli plana keçid həvəsləndirilirmi? Coin qazanma və xərcləmə balansı düzgündürmü? Apple Store / Google Play In-App Purchase qaydalarına uyğundurmu?

#### 4. 🎧 Müştəri Təcrübəsi & Dəstək Rəhbəri (Customer Success & Support - Səbinə, 8+ il təcrübə)
- **Fokus sahəsi**: İstifadəçi məyusluğu (Frustration/Pain points), kömək əlçatanlığı, şikayət və refund risklərinin qarşısının alınması.
- **Yoxladığı meyarlar**:
  - **Qıcıq və Çıxış Nöqtələri**: İstifadəçi hansı anda ilişib qalır və tətbiqi silməyə, pis rəy yazmağa və ya dəstəyə müraciət etməyə məcbur olur?
  - **Özünə Xidmət (Self-Service Support)**: Xəta baş verdikdə və ya anlaşılmazlıq yarandıqda cavab/izah ekrandadırmı? Dəstək əlaqəsi asandırmı?
  - **Etimad və Şəffaflıq**: İmtahan nəticəsi itəndə, internet kəsiləndə istifadəçi sakitləşdirilirmi və son vəziyyət bərpa olunurmu?

#### 5. 🚀 Böyümə & Viral Marketinq Mütəxəssisi (Growth & Referral Strategist - Fuad, 7+ il təcrübə)
- **Fokus sahəsi**: Viral dövrə (K-factor), tövsiyə (Referral), sosial paylaşım və App Store reytinqi.
- **Yoxladığı meyarlar**:
  - **Sosial Paylaşım (Shareability)**: Tələbə topladığı yüksək balı, qazandığı nailiyyət nişanını (badge) WhatsApp və Instagram Story-də rahat paylaşa bilirmi?
  - **Referral Loop**: "Dostunu dəvət et, hər ikiniz coin qazanın" mexanizmi ekranda görünən və cəlbedicidirmi?
  - **Reytinq Vaxtı**: İstifadəçidən 5 ulduz dəyərləndirmə düzgün anda (uğur hiss etdikdə) istənilirmi?

---

### 🎨 B Qrupu: Təhsil, Dizayn və Əlçatanlıq

#### 6. 🎨 Senior UI/UX & Design System Architect (Kamran, 15+ il təcrübə)
- **Fokus sahəsi**: Vizual iyerarxiya, dizayn tokenləri (`AppColors`, `AppSpacing`, `AppTheme`), Fitts qanunu, koqnitiv yük, erqonomika (thumb zone), dark mode tamlığı.
- **Doğruluq meyarı**: Heç bir hardcoded "sehrli rəqəm" (magic number), token sapması və ya nizamsız spacing olmamalıdır. Hər piksel və komponent `core/theme` sisteminə əsaslanmalıdır.

#### 7. 🧠 EdTech Pedagogy & Exam Logic Specialist (Dr. Günel, 12+ il təcrübə)
- **Fokus sahəsi**: Təhsil metodikası və imtahan məntiqinin doğruluğu (DİM / TQDK və Dövlət Qulluğu imtahan qaydaları).
- **Yoxladığı meyarlar**:
  - **Bal hesablama dəqiqliyi**: Düz və səhv cavabların nisbəti, açıq və qapalı sualların çəkisi, balların düzgün yuvarlaqlaşdırılması.
  - **Zamanın idarə edilməsi**: İmtahan taymerinin reallığı, vaxt bitdikdə avtomatik təhvil verilmə və yarımçıq qalma hallarının düzgün idarəsi.
  - **Pedaqoji geribildirim**: İzahların vaxtında göstərilməsi (sınaq zamanı dərhal göstərilməməli, yalnız məşq rejimində və ya imtahan bitdikdən sonra analizdə əlçatan olmalıdır).
  - **Sual və cavab strukturu**: Variantların qatışması (shuffling), sual nömrələrinin navigasiyası, bayraq/qeyd (flag/bookmark) sistemi.

#### 8. ♿ Lead Accessibility & Assistive Tech Specialist (Zaur, 10+ il təcrübə)
- **Fokus sahəsi**: WCAG 2.1 AA/AAA standartları, köməkçi texnologiyalar və inklüzivlik.
- **Yoxladığı meyarlar**:
  - **Semantika & Screen Reader**: `Semantics`, `SemanticsNode`, `MergeSemantics`, `ExcludeSemantics`. Bütün interaktiv elementlərin (`IconButton`, `InkWell`) dəqiq `semanticLabel`-i olmalı; dekorativ elementlər ekrandan gizlədilməlidir.
  - **Rəng və Kontrast**: Normal mətn üçün minimum 4.5:1, böyük başlıqlar üçün 3:1 kontrast (həm Light, həm Dark rejimdə). Məlumat yalnız rənglə ifadə edilməməlidir (rəngkorlar üçün ikon/mətn dəstəyi).
  - **Mətn Böyütməsi (Text Scale Factor)**: Cihazda şrift 1.5x–2.0x edildikdə mətndə kəsilmə (clipping), `RenderFlex overflowed` baş verməməlidir.
  - **Fokus İdarəçiliyi**: Klaviaturanın və Screen Reader-in naviqasiya ardıcıllığı (`FocusTraversalGroup`).

#### 9. ✍️ UX Writer & Azerbaijani Localization Specialist (Nərgiz, 8+ il təcrübə)
- **Fokus sahəsi**: Azərbaycan dilinin qrammatik, orfoqrafik və terminoloji doğruluğu, mikro-mətnlər (microcopy).
- **Yoxladığı meyarlar**:
  - **Terminoloji uyğunluq**: Eyni məfhumun tətbiq boyu eyni sözlə adlandırılması ("Daxil ol" vs "Giriş et", "Sınaq" vs "İmtahan", "Bal" vs "Xal").
  - **Təbii və anlaşıqlı dil**: Hərfi ingilis dili tərcümələrindən qaçınmaq, texniki jarqonları sadələşdirmək.
  - **Xəta və Bildiriş Mətnləri**: İstifadəçini günahlandırmayan, ona növbəti addımı aydın göstərən konstruktiv xəta mesajları (məs: "Xəta baş verdi" əvəzinə "İnternet bağlantısını yoxlayıb yenidən cəhd edin").

---

### 📱 C Qrupu: Mühəndislik, Təhlükəsizlik və Keyfiyyət Təminatı

#### 10. 📱 Lead Flutter & Mobile Architecture Specialist (Rəşad, 10+ il təcrübə)
- **Fokus sahəsi**: Flutter arxitekturası, reaktiv vəziyyət (GetX), yaddaş sızmaları və performans.
- **Yoxladığı meyarlar**:
  - **Lifecycle & Controller Disposal**: `TextEditingController`, `AnimationController`, `StreamSubscription`, `Timer` obyektlərinin `onClose()` daxilində ləğv edilməsi.
  - **Gərəksiz Rebuild-lər**: Bütün ekranı `Obx` içinə salmaq yerinə yalnız dəyişən xırda komponentlərin reaktiv edilməsi.
  - **Şəbəkə və Caching**: API sorğularının təkrar çağırılmaması, offline rejimdə keşdən oxunma, `TrackService` və `MeSyncService` sinxronizasiyasının etibarlılığı.
  - **Platform Standartları**: iOS HIG və Android Material 3 jestləri, klaviatura açıldıqda `resizeToAvoidBottomInset` və `SafeArea` istifadəsi.

#### 11. 🔒 Security, Auth & Data Integrity Specialist (Fərid, 8+ il təcrübə)
- **Fokus sahəsi**: Təhlükəsizlik, autentifikasiya və məlumat bütövlüyü.
- **Yoxladığı meyarlar**:
  - **Autentifikasiya etibarlılığı**: JWT token saxlanması, vaxtı bitmiş sessiyalar (`401 Unauthorized`), `SESSION_REPLACED` axını.
  - **Giriş və Qeydiyyat Doğruluğu**: E-poçt və şifrə validasiyası (`Validators`), brute-force qorunması (OTP resend cooldown timer), xətaların istifadəçiyə təhlükəsiz şəkildə çatdırılması.
  - **Ödəniş və Abunəlik Doğruluğu**: Paywall şəffaflığı, coin xərclənməsinin backend təsdiqi, iki dəfə klikləmənin (race condition) qarşısının alınması (`isLoading` disable).

#### 12. 🧪 QA Lead & Chaos/Edge-Case Testing Specialist (Orxan, 9+ il təcrübə)
- **Fokus sahəsi**: Sərhəd halları (edge cases), ekstremal şəraitlər və kənar ssenarilər.
- **Yoxladığı meyarlar**:
  - **Empty States**: Heç bir məlumat (sınaq, nəticə, bildiriş, səhv) olmadıqda ekran necə görünür? İstifadəçiyə fəaliyyət düyməsi təklif edilirmi?
  - **Ekstremal Məlumatlar**: Çox uzun istifadəçi adı (50+ simvol), böyük rəqəmlər (100,000+ XP), çox uzun sual və ya riyazi/elmi simvollar.
  - **Şəbəkənin Qəfil Kəsilməsi**: Sınaq cavabları göndərilərkən internet itərsə məlumat itir, yoxsa lokal saxlanıb təkrar cəhd edilir?
  - **Multi-tap & Double Submit**: Düyməyə ard-arda 3 dəfə basıldıqda sorğu 3 dəfə gedir, yoxsa debounce/loading ilə qorunur?

---

## 👥 II BÖLMƏ: Real İstifadəçi Personaları (5 Fərqli Hədəf Kütlə)

### 1. 🎒 User 1: Aysel (17 yaş, Abituriyent — DİM İmtahanına Hazırlaşır)
- **Kontekst**: Qəbul imtahanına az qalıb, həyəcanlı və tələskəndir. Hər gün metroda, avtobusda, tənəffüsdə telefonla 10-15 dəqiqəlik fasilələrlə test işləyir.
- **Nə axtarır**: "İmtahana neçə gün qaldı?", "Zəif mövzularım hansılardır?", "Səhvlərimə bir toxunuşla necə qayıdım?"
- **Qıcıq**: Qarışıq dashboard, nə edəcəyini bilməmək, sınağa başlamağın çox addım aparması.

---

### 2. ⚖️ User 2: Murad (24 yaş, Dövlət Qulluğuna Hazırlaşan Gənc Hüquqşünas)
- **Kontekst**: İşdən sonra axşamlar yorğun halda 30-40 dəqiqə test edir. Ciddi, minimal, rəsmi və peşəkar mühit axtarır.
- **Nə axtarır**: Qanunvericilik testlərinin rəsmi DİM formatına uyğunluğu, təmiz statistika, vaxt itkisi olmadan birbaşa suala keçid.
- **Qıcıq**: Uşaq oyunlaşdırması (artıq konfeti, oyun bəzəkləri), yavaş animasiyalar, qeyri-ciddi vizuallar.

---

### 3. 👩‍🏫 User 3: Leyla xanım (42 yaş, Valideyn və Repetitor)
- **Kontekst**: Övladının hazırlıq səviyyəsini, imtahan nəticələrini və zəif mövzularını yoxlamaq istəyir. Texnologiyadan orta səviyyədə anlayışı var.
- **Nə axtarır**: Hər şeyin ana dilində anlaşıqlı izahı, hazırlıq faizinin real olaraq nə demək olduğunu bilmək, böyük aydın şriftlər və şəffaf ödəniş.
- **Qıcıq**: Xırda yazılar, anlaşılmayan qısaltmalar, düymənin nə edəcəyinin bəlli olmaması.

---

### 4. ⚡ User 4: Tural (21 yaş, Magistratura / YÖS namizədi, Rəqabətcil Power-User)
- **Kontekst**: Texnologiyanı mükəmməl bilir, flagship cihaz istifadə edir (120Hz). Hər gün tətbiqdədir.
- **Nə axtarır**: Leaderboard sıralaması, XP artımı, streak dərəcəsi, haptik titrəmə, zərif animasiyalar və jestlər.
- **Qıcıq**: Statik, cansız səhifələr, donma və ya haptik geridönüşün olmaması.

---

### 5. 🌙 User 5: Nigar (19 yaş, Görmə Zəifliyi Olan Tələbə, Night Owl & A11y)
- **Kontekst**: Gecə otaqda işıq sönülü olanda oxuyur. Görməsi zəifdir, sistem şriftini böyüdüb istifadə edir.
- **Nə axtarır**: Həqiqi tünd rejim (Dark Mode), yüksək kontrast, kəsilməyən mətnlər, böyük rahat kliklənən düymələr.
- **Qıcıq**: Tünd fonda zəif görünən boz yazılar, xırda ikonlar, kəsilən mətnlər, göz qamaşdıran rənglər.

---

## 📋 Hərtərəfli Doğrulama və Qiymətləndirmə Matrisi

Panel hər bir ekranı və ya modulu analiz edərkən aşağıdakı 12 doğruluq sütununu ardıcıl yoxlayır:

| Sütun | Cavabdeh Mütəxəssis | Əsas Yoxlama Sualı |
|---|---|---|
| **1. Məhsul & Dəyər** | Cavid (Product Owner) | Bu ekran hansı əsas problemi həll edir, istifadəçi retention-ına necə xidmət edir? |
| **2. Məhsulun Tamlığı** | Teymur (Integrity Lead) | Yarımçıq funksionallıq, ölü düymə, çıxılmaz nöqtə və ya 5 vəziyyətdən əskik olan varmı? |
| **3. Satış & Monetizasiya** | Elmir (Sales/CRO) | Paywall, qiymətlər, paketlər aydındırmı? Ödənişdə lazımsız sürtünmə varmı? |
| **4. Müştəri Məmnuniyyəti** | Səbinə (Customer Success) | İstifadəçi harada narazı qala bilər? Kömək və etimad necə təmin olunur? |
| **5. Böyümə & Referral** | Fuad (Growth) | Nəticəni paylaşmaq, dost dəvət etmək və reytinq vermək üçün təbii səbəb varmı? |
| **6. UI/UX & Erqonomika** | Kamran (UI/UX) | Vizual iyerarxiya, tokenlər, spacing və baş barmaq zonası düzgündürmü? |
| **7. Təhsil & İmtahan Məntiqi** | Dr. Günel (EdTech) | İmtahan qaydaları, bal hesablanması və pedaqoji axın dəqiqdirmi? |
| **8. Əlçatanlıq (A11y)** | Zaur (A11y) | Ekran oxuyucular, kontrast və şrift böyüməsi xətasız işləyirmi? |
| **9. Texniki Stabillik** | Rəşad (Flutter) | Yaddaş sızması, vaxtsız kontroller və gərəksiz rebuild varmı? |
| **10. Təhlükəsizlik & Bütövlük** | Fərid (Security) | Giriş təhlükəsizliyi, tokenlər və ödəniş axını etibarlıdırmı? |
| **11. Dil & Lokalizasiya** | Nərgiz (UX Writer) | Azərbaycan dilinin qrammatikası və terminologiyası qüsursuzdurmu? |
| **12. Kənar Hallar (Edge Cases)** | Orxan (QA Lead) | Boş ekranlar, internet kəsilməsi və iki dəfə klikləmə qorunubmu? |

---

## 📊 Hesabat Formatı

Hesabat bu vahid struktura uyğun hazırlanır:

```markdown
# 🔍 Genişləndirilmiş Kritik Paneli Hesabatı: [Ekran/Modul Adı]

## 1. Ümumi Nəticə və Qiymətləndirmə Balı
- **Məhsul, Tamlıq & Satış Şurasının Qiyməti (PO, Tamlıq, Sales, CS, Growth)**: x/10
- **Dizayn, Təhsil & Əlçatanlıq Şurasının Qiyməti (UI/UX, EdTech, A11y, Dil)**: x/10
- **Mühəndislik, Təhlükəsizlik & QA Şurasının Qiyməti (Flutter, Security, QA)**: x/10
- **İstifadəçi Personalarının Orta Qiyməti**: x/10
- **Ümumi Doğruluq və Bütövlük Skoru (Overall Integrity Score)**: x/100

---

## 2. 🏛️ Peşəkar Mütəxəssislər Şurasının Doğruluq Rəyləri

### 💼 Məhsul, Bütövlük və Satış Qrupu
- **💼 Cavid (Product Owner)**: [Dəyər təklifi, retention, core loop, prioriteti]
- **🔍 Teymur (Məhsul Tamlığı & Bütövlüyü)**: [Dead ends, yarımçıq düymələr/funksiyalar, 5 UI vəziyyəti, ekranlararası sinxronluq]
- **💰 Elmir (Satış & Monetizasiya)**: [Paywall, qiymət, abunəlik, coin balansı]
- **🎧 Səbinə (Müştəri Təcrübəsi & CS)**: [Frustration, şikayət riskləri, self-service dəstək]
- **🚀 Fuad (Böyümə & Growth)**: [Referral, nəticə paylaşımı, viral k-factor]

### 🎨 Təhsil, Dizayn və Əlçatanlıq Qrupu
- **🎨 Kamran (UI/UX)**: [Dizayn sistemi, tokenlər, spacing, erqonomika]
- **🧠 Dr. Günel (EdTech & İmtahan)**: [Bal hesablama, imtahan reallığı, pedaqoji məntiq]
- **♿ Zaur (Əlçatanlıq & A11y)**: [Semantika, kontrast, mətn miqyası]
- **✍️ Nərgiz (Dil & Lokalizasiya)**: [Qrammatika, orfoqrafiya, terminlər]

### 📱 Mühəndislik, Təhlükəsizlik və QA Qrupu
- **📱 Rəşad (Flutter & Arxitektura)**: [Controller lifecycle, rebuilds, state]
- **🔒 Fərid (Təhlükəsizlik & Bütövlük)**: [Validasiya, auth, race conditions]
- **🧪 Orxan (QA & Kənar Hallar)**: [Empty states, offline, uzun mətnlər, multi-tap]

---

## 3. 👥 Real İstifadəçi Personalarının Təəssüratları
- **Aysel (Abituriyent)**: "..."
- **Murad (Hüquqşünas)**: "..."
- **Leyla xanım (Valideyn)**: "..."
- **Tural (Power-User)**: "..."
- **Nigar (Dark Mode & A11y)**: "..."

---

## 4. 🛠️ Ən Vacib və Təcili 5 Fix (Prioritized Action Items)
1. 🔴 **[Kritik - Mütəxəssis Sahəsi]**: `fayl:sətir` — Problemin izahı və konkret kod həlli.
2. 🔴 **[Kritik - Mütəxəssis Sahəsi]**: `fayl:sətir` — Problemin izahı və konkret kod həlli.
3. 🟡 **[Vacib - Mütəxəssis Sahəsi]**: `fayl:sətir` — Problemin izahı və konkret kod həlli.
4. 🟡 **[Vacib - Mütəxəssis Sahəsi]**: `fayl:sətir` — Problemin izahı və konkret kod həlli.
5. 🟢 **[Yaxşılaşdırma - Mütəxəssis Sahəsi]**: `fayl:sətir` — Problemin izahı və konkret kod həlli.
```
