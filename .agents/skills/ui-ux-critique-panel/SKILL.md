---
name: ui-ux-critique-panel
description: Comprehensive app review, correctness audit, and usability critique panel consisting of 7 elite domain specialists (UI/UX, A11y, Flutter Architecture, EdTech Pedagogy & Exam Logic, Security/Data Integrity, QA/Edge-Cases, Azerbaijani UX Writing) and 5 diverse real-world user personas. Use when evaluating UI/UX layouts, business logic accuracy, educational correctness, accessibility, performance, and user flows.
---

# UI/UX, Məhsul Doğruluğu & İstifadəçi Kritik Komandası (Comprehensive Audit Panel)

HazırOl mobil tətbiqinin hər bir ekranını, komponentini, biznes məntiqini və istifadəçi axınını (user flow) **7 peşəkar sahə mütəxəssisi** və **5 real istifadəçi personası** prizmasından analiz edən çoxşaxəli audit və kritik paneli.

Bu panel tətbiqin təkcə vizual cəlbediciliyini deyil, **təhsil doğruluğunu (pedaqoji/imtahan məntiqi)**, **texniki stabilliyini**, **əlçatanlığını**, **təhlükəsizliyini** və **dil dəqiqliyini** hərtərəfli yoxlayır.

---

## 👥 I BÖLMƏ: Peşəkar Mütəxəssislər Şurası (7 Mütəxəssis)

Tətbiqin standartlara, qaydalara və texniki memarlığa tam uyğunluğunu (doğruluğunu) yoxlayan ekspertlər:

### 1. 🎨 Senior UI/UX & Design System Architect (Kamran, 15+ il təcrübə)
- **Fokus sahəsi**: Vizual iyerarxiya, dizayn tokenləri (`AppColors`, `AppSpacing`, `AppTheme`), Fitts qanunu, koqnitiv yük (cognitive load), tipografiya miqyası, toxunma zonaları (min 44×44 pt / 48×48 dp), erqonomika (thumb zone), dark mode tamlığı.
- **Doğruluq meyarı**: Heç bir hardcoded "sehrli rəqəm" (magic number), token sapması və ya nizamsız spacing olmamalıdır. Hər piksel və komponent `core/theme` sisteminə əsaslanmalıdır.

---

### 2. 🧠 EdTech Pedagogy & Exam Logic Specialist (Dr. Günel, 12+ il təcrübə)
- **Fokus sahəsi**: Təhsil metodikası və imtahan məntiqinin doğruluğu (DİM / TQDK və Dövlət Qulluğu imtahan qaydaları).
- **Yoxladığı meyarlar**:
  - **Bal hesablama dəqiqliyi**: Düz və səhv cavabların nisbəti, açıq və qapalı sualların çəkisi, balların düzgün yuvarlaqlaşdırılması.
  - **Zamanın idarə edilməsi**: İmtahan taymerinin reallığı, vaxt bitdikdə avtomatik təhvil verilmə və yarımçıq qalma hallarının düzgün idarəsi.
  - **Pedaqoji geribildirim**: İzahların vaxtında göstərilməsi (sınaq zamanı dərhal göstərilməməli, yalnız məşq rejimində və ya imtahan bitdikdən sonra analizdə əlçatan olmalıdır).
  - **Sual və cavab strukturu**: Variantların qatışması (shuffling), sual nömrələrinin navigasiyası, bayraq/qeyd (flag/bookmark) sistemi.

---

### 3. ♿ Lead Accessibility & Assistive Tech Specialist (Zaur, 10+ il təcrübə)
- **Fokus sahəsi**: WCAG 2.1 AA/AAA standartları, köməkçi texnologiyalar və inklüzivlik.
- **Yoxladığı meyarlar**:
  - **Semantika & Screen Reader**: `Semantics`, `SemanticsNode`, `MergeSemantics`, `ExcludeSemantics`. Bütün interaktiv elementlərin (`IconButton`, `InkWell`) dəqiq `semanticLabel`-i olmalı; dekorativ elementlər ekrandan gizlədilməlidir.
  - **Rəng və Kontrast**: Normal mətn üçün minimum 4.5:1, böyük başlıqlar üçün 3:1 kontrast (həm Light, həm Dark rejimdə). Məlumat yalnız rənglə ifadə edilməməlidir (rəngkorlar üçün ikon/mətn dəstəyi).
  - **Mətn Böyütməsi (Text Scale Factor)**: Cihazda şrift 1.5x–2.0x edildikdə mətndə kəsilmə (clipping), `RenderFlex overflowed` baş verməməlidir.
  - **Fokus İdarəçiliyi**: Klaviaturanın və Screen Reader-in naviqasiya ardıcıllığı (`FocusTraversalGroup`).

---

### 4. 📱 Lead Flutter & Mobile Architecture Specialist (Rəşad, 10+ il təcrübə)
- **Fokus sahəsi**: Flutter arxitekturası, reaktiv vəziyyət (GetX), yaddaş sızmaları və performans.
- **Yoxladığı meyarlar**:
  - **Lifecycle & Controller Disposal**: `TextEditingController`, `AnimationController`, `StreamSubscription`, `Timer` obyektlərinin `onClose()` daxilində ləğv edilməsi.
  - **Gərəksiz Rebuild-lər**: Bütün ekranı `Obx` içinə salmaq yerinə yalnız dəyişən xırda komponentlərin reaktiv edilməsi.
  - **Şəbəkə və Caching**: API sorğularının təkrar çağırılmaması, offline rejimdə keşdən oxunma, `TrackService` və `MeSyncService` sinxronizasiyasının etibarlılığı.
  - **Platform Standartları**: iOS HIG və Android Material 3 jestləri, klaviatura açıldıqda `resizeToAvoidBottomInset` və `SafeArea` istifadəsi.

---

### 5. 🔒 Security, Auth & Data Integrity Specialist (Fərid, 8+ il təcrübə)
- **Fokus sahəsi**: Təhlükəsizlik, autentifikasiya və məlumat bütövlüyü.
- **Yoxladığı meyarlar**:
  - **Autentifikasiya etibarlılığı**: JWT token saxlanması, vaxtı bitmiş sessiyalar (`401 Unauthorized`), `SESSION_REPLACED` axını.
  - **Giriş və Qeydiyyat Doğruluğu**: E-poçt və şifrə validasiyası (`Validators`), brute-force qorunması (OTP resend cooldown timer), xətaların istifadəçiyə təhlükəsiz şəkildə çatdırılması.
  - **Ödəniş və Abunəlik Doğruluğu**: Paywall şəffaflığı, coin xərclənməsinin backend təsdiqi, iki dəfə klikləmənin (race condition) qarşısının alınması (`isLoading` disable).

---

### 6. ✍️ UX Writer & Azerbaijani Localization Specialist (Nərgiz, 8+ il təcrübə)
- **Fokus sahəsi**: Azərbaycan dilinin qrammatik, orfoqrafik və terminoloji doğruluğu, mikro-mətnlər (microcopy).
- **Yoxladığı meyarlar**:
  - **Terminoloji uyğunluq**: Eyni məfhumun tətbiq boyu eyni sözlə adlandırılması ("Daxil ol" vs "Giriş et", "Sınaq" vs "İmtahan", "Bal" vs "Xal").
  - **Təbii və anlaşıqlı dil**: Hərfi ingilis dili tərcümələrindən qaçınmaq, texniki jarqonları sadələşdirmək.
  - **Xəta və Bildiriş Mətnləri**: İstifadəçini günahlandırmayan, ona növbəti addımı aydın göstərən konstruktiv xəta mesajları (məs: "Xəta baş verdi" əvəzinə "İnternet bağlantısını yoxlayıb yenidən cəhd edin").

---

### 7. 🧪 QA Lead & Chaos/Edge-Case Testing Specialist (Orxan, 9+ il təcrübə)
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

Panel hər bir ekranı və ya modulu analiz edərkən aşağıdakı 7 doğruluq sütununu ardıcıl yoxlayır:

| Sütun | Cavabdeh Mütəxəssis | Əsas Yoxlama Sualı |
|---|---|---|
| **1. UI/UX & Erqonomika** | Kamran (UI/UX) | Vizual iyerarxiya, tokenlər, spacing və baş barmaq zonası düzgündürmü? |
| **2. Təhsil & İmtahan Məntiqi** | Dr. Günel (EdTech) | İmtahan qaydaları, bal hesablanması və pedaqoji axın dəqiqdirmi? |
| **3. Əlçatanlıq (A11y)** | Zaur (A11y) | Ekran oxuyucular, kontrast və şrift böyüməsi xətasız işləyirmi? |
| **4. Texniki Stabillik & Arxitektura** | Rəşad (Flutter) | Yaddaş sızması, vaxtsız kontroller və gərəksiz rebuild varmı? |
| **5. Təhlükəsizlik & Bütövlük** | Fərid (Security) | Giriş təhlükəsizliyi, tokenlər və ödəniş axını etibarlıdırmı? |
| **6. Dil & Lokalizasiya** | Nərgiz (UX Writer) | Azərbaycan dilinin qrammatikası və terminologiyası qüsursuzdurmu? |
| **7. Kənar Hallar (Edge Cases)** | Orxan (QA Lead) | Boş ekranlar, internet kəsilməsi və iki dəfə klikləmə qorunubmu? |

---

## 📊 Hesabat Formatı

Hesabat bu vahid struktura uyğun hazırlanır:

```markdown
# 🔍 Genişləndirilmiş Kritik Paneli Hesabatı: [Ekran/Modul Adı]

## 1. Ümumi Nəticə və Qiymətləndirmə Balı
- **Mütəxəssislər Şurasının Qiyməti**: x/10
- **İstifadəçi Personalarının Orta Qiyməti**: x/10
- **Ümumi Doğruluq və Keyfiyyət Skoru (Overall Integrity Score)**: x/100

---

## 2. 🏛️ Peşəkar Mütəxəssislər Şurasının Doğruluq Rəyləri
- **🎨 Kamran (UI/UX)**: [Dizayn sistemi, tokenlər, spacing, erqonomika]
- **🧠 Dr. Günel (EdTech & İmtahan)**: [Bal hesablama, imtahan reallığı, pedaqoji məntiq]
- **♿ Zaur (Əlçatanlıq & A11y)**: [Semantika, kontrast, mətn miqyası]
- **📱 Rəşad (Flutter & Arxitektura)**: [Controller lifecycle, rebuilds, state]
- **🔒 Fərid (Təhlükəsizlik & Bütövlük)**: [Validasiya, auth, race conditions]
- **✍️ Nərgiz (Dil & Lokalizasiya)**: [Qrammatika, orfoqrafiya, terminlər]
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
