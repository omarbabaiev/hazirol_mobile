---
name: duo-commission
description: Duolingo Parity & Event Flow Commission (Duo Komissiyası) for HazırOl/İzi. Audits how closely the app matches Duolingo's UX, design system, gamification loops, learning path, lesson mechanics, audio/haptics, social features, and end-to-end event flow correctness. Use whenever checking Duolingo similarity, identifying deviations/mismatches, or auditing state transitions and user flows.
---

# Duo Komissiyası — Duolingo Uyğunluq və Hadisə Axını Audit Şurası

HazırOl / İzi mobil tətbiqinin **Duolingo-ya vizual, funksional, psixoloji və texniki bənzərliyini**, **uyğun gəlməyən / fərqlənən nöqtələrini**, eləcə də **bütün hadisə axınlarının (event flows) düzgünlüyünü** yoxlayan **7 ixtisaslaşmış komissiya üzvündən** ibarət daimi audit şurası.

> Qeyd: HazırOl / İzi imtahan hazırlığı tətbiqidir (DİM, Magistratura, Dövlət Qulluğu). Məqsəd Duolingo-nun **sınanmış oyunlaşdırma, erqonomika və hadisə axını mexanikalarını** kor-koranə deyil, məhsulun öz brendinə (İzi) və yerli imtahan məntiqinə uyğun, lakin qüsursuz və ardıcıl şəkildə tətbiq etməkdir.

---

## 🏛️ Komissiyanın 7 Bölməsi

### 1. 🚀 İlk Açılış, Onboarding & Naviqasiya Qabığı (Launch & Shell)
- **Yoxlanan sahələr**: `lib/main.dart`, `lib/app/*`, `lib/core/navigation/app_shell.dart`, `lib/features/onboarding/*`, `lib/features/auth/*`
- **Duolingo meyarları**:
  - İlk açılış ekranı (Mascot + "Başla" + "Artıq hesabım var").
  - Onboarding ardıcıllığı: istiqamət/kurs seçimi → mənbə/motivasiya → gündəlik hədəf → xatırlatma icazəsi → diaqnostik/ilk dərs → qeydiyyat/hesab saxlama (guest-first).
  - İlk suala qədər toxunuş sayı (sürtünmə).
  - Aşağı tab çubuğunun (Bottom Navigation Bar) sayı, sırası, ikon üslubu və aktiv vəziyyəti (Duolingo: Home/Path, Quests/Rewards, Leaderboard, Feed, Profile, Shop və s.).
- **Hadisə axını yoxlaması**:
  - Geri (Back) düyməsinin bütün addımlarda proqnozlaşdırılan davranışı.
  - Onboarding zamanı toplanmış XP, cavablar, hədəf və istiqamət seçiminin OTP/qeydiyyat/yenidən giriş sonrası qorunması.
  - OTP geri sayımı, yenidən göndərmə, e-poçt dəyişmə və sessiya bitmə axınları.

### 2. 🗺️ Öyrənmə Yolu, Fənlər & Bölmə Xəritəsi (Learning Path & Units)
- **Yoxlanan sahələr**: `lib/features/subjects/*`, `lib/features/topics/*`, `lib/core/design_system/subject_visuals.dart`, `lib/data/models/exam_track.dart`, `subject.dart`, `topic.dart`
- **Duolingo meyarları**:
  - Sabit yuxarı statistikalar zolağı (Kurs/Bayraq, Seriya, Sikkə/Almaz, Enerji/Ürək).
  - Rəngli bölmə (Unit) banneri + Qayda/Qeyd dəftəri (Guidebook) düyməsi.
  - İlanvari (serpentine S-curve) dərs yolu, dekorativ maskotlar, sandıq qovşaqları, mövzu kubok/baxış qovşaqları.
  - Aktiv qovşağın üzərində "BAŞLA" üzən balonu (tooltip), dairəvi 3D qalın kənarlı düymələr və tərəqqi halqası.
  - Qovşaq klikləndikdə popover/bottom sheet, kurs dəyişdirici (dropdown), bölmə icmalı (Unit Overview).
- **Hadisə axını yoxlaması**:
  - Testdən mövzuya keçid və kilid açılma şərtləri (məs. 3/5 keçid, 5/5 tamamlanma).
  - Kursun/fənnin son testində səhv olduqda belə yekun mesajının və səhv məşqinin göstərilməsi.
  - Boş, yüklənmə, xəta və kilidli vəziyyətlər; dərsdən qayıdanda yolun dərhal yenilənməsi.

### 3. 🎯 Dərs, Sual, Geribildirim & Nəticə (Lesson Loop & Juice)
- **Yoxlanan sahələr**: `lib/features/quiz/*`, `lib/core/sounds.dart`, `lib/core/app_haptics.dart`, `lib/core/design_system/widgets/question_slide_transition.dart`, `chunky_progress_bar.dart`, `hazirol_mascot.dart`, `izi_exit_dialog.dart`
- **Duolingo meyarları**:
  - Yuxarı panel: X çıxış, parıltılı qalın animasiyalı tərəqqi zolağı, enerji/ürək sayğacı.
  - Maskot dialoq balonu və fərqli sual tiplərinin müxtəlifliyi.
  - Aşağı sabit əməliyyat paneli (Yoxla / Keç / Davam et), yaşıl/qırmızı geribildirim banneri, izah və şikayət/bayraq düyməsi.
  - **Səhv cavab dövrəsi**: Duolingo-da səhv cavablanan sualın dərsin sonunda "Əvvəlki səhvlər" kimi yenidən soruşulması.
  - Ardıcıl düzgün cavab komboları (5, 10 ardıcıl) — overlay, səs, haptika.
  - Çıxış təsdiqi modalı ("Getmə! Tərəqqin itəcək").
  - Dərs bitmə ardıcıllığı: Qələbə animasiyası → XP / Dəqiqlik / Vaxt kartları → Kombo/Seriya → Tapşırıq irəliləyişi → Sandıq → Təhlil.
- **Hadisə axını yoxlaması**:
  - Enerji bitməsi (başlanğıcda və dərs ortasında), ikiqat klik qoruması, XP boost tətbiqi, təkrar test XP qaydaları.
  - Səhv məşqi rejiminin real XP, rekord və statistikaya təsir edib-etməməsinin şəffaflığı.
  - Göndərmə xətasında bərpa və təhlil ekranından bütün cavablara qayıdış.

### 4. 🔥 Oyunlaşdırma: Enerji, Seriya, Tapşırıqlar, Mağaza & Liqa
- **Yoxlanan sahələr**: `lib/features/energy/*`, `lib/features/streak/*`, `lib/features/rewards/*`, `lib/features/shop/*`, `lib/features/leaderboard/*`, `lib/features/achievements/*`, `lib/data/models/daily_records.dart`
- **Duolingo meyarları**:
  - **Enerji/Ürək**: Maksimum limit, bərpa taymeri, məşq edərək ürək qazanma, sikkə ilə doldurma, Plus/Super limitsiz enerji.
  - **Seriya (Streak)**: Alov animasiyası, 7 günlük zolaq, təqvim, dondurma/bərpa (Freeze/Repair) qiyməti və qaydası, mərhələ bayramları (7, 30, 100, 365 gün).
  - **Tapşırıqlar & Sandıqlar**: Gündəlik missiyalar, aylıq medal, dost tapşırığı, 15 dəqiqəlik XP boost sayğacı, sandıq açılış animasiyası.
  - **Mağaza**: Sikkə/almaz iqtisadiyyatı, gücləndiricilər, Plus/Super təklifi, "Tezliklə" bağlı kartlar.
  - **Liqa & Reytinq**: Həftəlik liqa pillələri, yüksəlmə/düşmə zonaları, həftəlik geri sayım, giriş şərti.
  - **Nailiyyətlər**: Kateqoriyalar, pillələr, tərəqqi zolağı, paylaşım.
- **Hadisə axını yoxlaması**:
  - Həftə dəyişəndə (bazar 23:59 → bazar ertəsi 00:00, Bakı UTC+4) açıq reytinqin dərhal yenilənməsi.
  - Nailiyyət liqa meyarının həftəlik XP ilə ümumi XP arasında ziddiyyətsizliyi.
  - Təkrar mükafat alma (double-claim) qoruması, gündəlik hədəf dəyişikliyinin nə vaxt qüvvəyə minməsi, sikkə balansında race condition.

### 5. 🎨 Dizayn Sistemi, Mikro-hərəkət & Əlçatanlıq (Feather Parity)
- **Yoxlanan sahələr**: `lib/core/design_system/*`
- **Duolingo meyarları**:
  - Rəng palitrası (Feather yaşıl, göy, qırmızı, narıncı, bənövşəyi, qızılı), tünd rejim harmoniyası.
  - 3D qalın alt haşiyə (bevel/lip) və klik zamanı sıxılma (press travel) mexanikası.
  - Yuvarlaq şrift (`IziRounded`), tipografik iyerarxiya, ikon tutarlılığı.
  - WCAG kontrast nisbətləri (xüsusən yaşıl/qırmızı/bənövşəyi düymələrdə mətn kontrastı) və 2× mətn miqyası.

### 6. 👥 Sosial Lent, Dostlar & Profil (Social & Identity)
- **Yoxlanan sahələr**: `lib/features/feed/*`, `lib/features/profile/*`, `lib/core/network/push_notifications.dart`
- **Duolingo meyarları**:
  - Lent: təbriklər (kudos), high-five, dost seriyaları, hekayələr, paylaşım.
  - Profil: avatar redaktoru, 2×2 statistika şəbəkəsi, nailiyyət önizləməsi, dost təklifləri, QR/dəvət kodu, ayarlar, səs/haptika/xatırlatma açarları, hesab silmə/çıxış.
- **Hadisə axını yoxlaması**:
  - Ayarlar dəyişikliyinin dərhal bütün ekranda və səsdə/haptikada tətbiqi.
  - Real bildiriş icazəsi vaxtı və cədvəli (Bakı UTC+4).
  - QR və dəvət linklərinin real işləməsi.

### 7. 🔗 Məlumat Bütövlüyü & Ekranlararası Sinxronizasiya (State & Data Integrity)
- **Yoxlanan sahələr**: `lib/data/mock/*`, `lib/data/api/*`, `lib/data/repositories/*`, `lib/app/app_scope.dart`
- **Yoxlanan meyarlar**:
  - Mock/API mənbələrinin bir-birinə zidd olmaması (məs. Lent vs Reytinq vs Profil eyni istifadəçi üçün eyni seriya/XP göstərməlidir).
  - Lokal yaddaş (`key_value_store.dart`) yazı xətalarının itirilməməsi.
  - Partial API + lokal tərəqqi qarışığında məlumat itkisi və ya ikiqat XP riskləri.
  - Ölü düymələr (`onPressed: null` / boş callback) və çıxılmaz nöqtələr.

---

## 📊 Təsnifat Etiketləri

Hər bir tapıntı konkret `fayl:sətir` sübutu ilə aşağıdakı etiketlərdən biri ilə işarələnir:
- 🔴 **Kritik**: Sınmış hadisə axını, yanlış/ziddiyyətli data, ikiqat mükafat, çıxılmaz nöqtə və ya ciddi kontrast/UX xətası.
- 🟡 **Vacib**: Duolingo-dan ciddi sapma, eksik əsas dövrə mexanikası və ya qismən işləyən axın.
- 🟢 **Xırda**: Vizual cilalama, mikro-mətn, xırda animasiya/səs və ya kiçik UX düzəlişi.
- 🔵 **Məqsədli Fərq (İzi / İmtahan)**: Duolingo-dan fərqlənir, lakin HazırOl/İzi-nin imtahan hazırlığı məntiqinə görə şüurlu və ya müzakirəyə açıq qərardır.

---

## 📋 Hesabat Formatı

1. **Ümumi Duolingo Uyğunluq və Axın Qiymətləndirməsi** (7 bölmə üzrə 0–100 bal + ümumi orta bal).
2. **Duolingo-ya Bənzəyən Güclü Tərəflər** (nə artıq yüksək səviyyədədir).
3. **Bənzəməyən və Uyğun Gəlməyən Yerlər (Gap Matrix)** — `Sahə | HazırOl/İzi | Duolingo | Status | Sübut`.
4. **Hadisələrin Gedişatı (Event Flow) Auditi** — hər axın üzrə addım-addım yoxlama və qırıq/səhv keçidlər.
5. **Prioritetləşdirilmiş Düzəliş Siyahısı (P0 / P1 / P2)** — `fayl:sətir` və konkret həll təklifi.
