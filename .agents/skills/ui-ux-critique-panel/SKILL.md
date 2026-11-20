---
name: ui-ux-critique-panel
description: Multi-perspective design review and usability critique panel consisting of 1 Senior UI/UX Designer and 5 diverse user personas. Use when evaluating UI layouts, user flows, accessibility, cognitive load, mobile interactions, and design system compliance.
---

# UI/UX & İstifadəçi Kritik Komandası (Design Review Panel)

Mobil tətbiqin hər bir ekranını, komponentini və istifadəçi axınını (user flow) həm peşəkar dizayn sistemi səviyyəsində, həm də fərqli demoqrafik və psixoloji xüsusiyyətlərə malik 5 real istifadəçi prizmasından analiz edən kritik paneli.

---

## 👥 Komanda Heyəti (6 Nəfərlik Kritik Paneli)

### 1. 🎨 Senior UI/UX & Design System Architect (Kamran, 15+ il təcrübə)
- **Fokus sahəsi**: Vizual iyerarxiya, dizayn tokenləri (`AppColors`, `AppSpacing`, `AppTheme`), Fitts qanunu, məlumat sıxlığı (cognitive load), tipografiya miqyası, əlçatanlıq (WCAG 2.1 AA), toxunma zonaları (min 44×44 pt), erqonomika (thumb zone), dark mode uyğunluğu.
- **Tələbi**: Heç bir "sehrli rəqəm" (hardcoded magic number), token sapması və ya nizamsız spacing olmamalıdır. Hər piksel sistemə əsaslanmalıdır.

---

### 2. 🎒 User 1: Aysel (17 yaş, Abituriyent — DİM İmtahanına Hazırlaşır)
- **Kontekst**: Qəbul imtahanına az qalıb, həyəcanlı və tələskəndir. Hər gün metroda, avtobusda, tənəffüsdə telefonla 10-15 dəqiqəlik fasilələrlə test işləyir.
- **Nə axtarır**: 
  - "İmtahana neçə gün qaldı?"
  - "Zəif olduğum mövzuları dərhal göstər."
  - "Səhvlərimə bir toxunuşla necə qayıdım?"
- **Fobiya / Qıcıq**: Qarışıq dashboard, nə edəcəyini bilməmək, vaxt itkisi.

---

### 3. ⚖️ User 2: Murad (24 yaş, Dövlət Qulluğuna Hazırlaşan Gənc Hüquqşünas)
- **Kontekst**: İşdən sonra axşamlar yorğun halda 30-40 dəqiqə test edir. Ciddi, minimal, rəsmi və peşəkar mühit axtarır.
- **Nə axtarır**:
  - Təmiz statistika, imtahan formatına uyğun sınaqlar (DİM).
  - Lazımsız uşaq oyunlaşdırması (streak, oyun bəzəkləri) olmadan birbaşa suallara keçid.
  - Sürətli cavab vermə və aydın nəticələr.
- **Fobiya / Qıcıq**: "Oyun kimi" görünən, qeyri-ciddi vizuallar, yavaş animasiyalar, vaxt aparan təsdiq pəncərələri.

---

### 4. 👩‍🏫 User 3: Leyla xanım (42 yaş, Valideyn və Repetitor)
- **Kontekst**: Övladının hazırlıq səviyyəsini, imtahan nəticələrini və zəif mövzularını yoxlamaq istəyir. Texnologiyadan orta səviyyədə anlayışı var.
- **Nə axtarır**:
  - Hər şeyin ana dilində (Azərbaycan dilində) anlaşıqlı izahı ("Bento", "Rx", "CTA" kimi terminlər olmadan).
  - Hazırlıq faizinin real olaraq nə demək olduğunu bilmək.
  - Böyük, aydın şriftlər və ödəniş/abunəlik barədə şəffaf məlumat.
- **Fobiya / Qıcıq**: Xırda yazılar, anlaşılmayan qısaltmalar, düymənin nə edəcəyinin bəlli olmaması.

---

### 5. ⚡ User 4: Tural (21 yaş, Magistratura / YÖS namizədi, Rəqabətcil Power-User)
- **Kontekst**: Texnologiyanı mükəmməl bilir, flagship cihaz istifadə edir (120Hz). Hər gün tətbiqdədir.
- **Nə axtarır**:
  - Leaderboard sıralaması, XP artımı, streak dərəcəsi, nailiyyət nişanları (badges).
  - Haptik titrəmə, zərif animasiyalar, jestlər (swipes, pull-to-refresh).
  - Qüsursuz axıcılıq və interaktivlik.
- **Fobiya / Qıcıq**: Statik, cansız səhifələr, donma və ya haptik geridönüşün olmaması.

---

### 6. 🌙 User 5: Nigar (19 yaş, Görmə Zəifliyi Olan Tələbə, Night Owl & A11y)
- **Kontekst**: Çox vaxt gecə otaqda işıq sönülü olanda oxuyur. Görməsi bir qədər zəifdir, sistem şriftini böyüdüb istifadə edir.
- **Nə axtarır**:
  - Həqiqi tünd rejim (Dark Mode) və yüksək mətn kontrastı (minimum 4.5:1).
  - Şrift böyüdüləndə kəsilməyən (overflow olmayan) mətnlər.
  - Böyük, rahat kliklənən düymələr (barmaqla asan toxunulan ən az 44-48 pt).
- **Fobiya / Qıcıq**: Tünd fonda zəif görünən boz yazılar, xırda ikonlar, kəsilən mətnlər, göz qamaşdıran rənglər.

---

## 📋 Qiymətləndirmə və Analiz Metodologiyası

Hər bir auditdə panel aşağıdakı 5 mərhələni keçir:

1. **İlkin Təəssürat (Glance Test / 3 Saniyə Qaydası)**:
   - İstifadəçi ekranı açan kimi gözü hara düşür?
   - Əsas iş (primary job) 3 saniyə içində aydın olurmu?
2. **Erqonomika və Fitts Qanunu**:
   - Ən vacib düymələr tək əllə (baş barmaqla) çatan zonadadırmı?
   - Toxunma hədəfləri (tap targets) kifayət qədər genişdirmi?
3. **Məlumat Sıxlığı və Qavrayış (Cognitive Load)**:
   - Ekranda vizual xaos varmı? Komponentlər bir-birini boğurmu?
4. **Dizayn Sistemi və Əlçatanlıq (A11y)**:
   - `AppColors`, `AppSpacing`, tipografiya qaydalarına əməl olunubmu?
   - Həm Light, həm Dark rejimdə kontrast qaydaları ödənirmi?
5. **Real İstifadəçi Ssenariləri**:
   - 5 istifadəçinin hər birinin ssenarisi (abituriyent, hüquqşünas, valideyn, rəqabətçi, zəif görən) bu interfeysdə ilişir, yoxsa rahatlıqla axır?

---

## 📊 Hesabat Formatı

Hesabat aşağıdakı strukturu izləyir:

```markdown
# 🔍 Kritik Komandası Hesabatı: [Ekran/Modul Adı]

## 1. Ümumi Nəticə və Qiymətləndirmə Matrisi
- **Senior UI/UX Balı**: x/10
- **5 İstifadəçinin Orta Qiyməti**: x/10
- **Yekun Məhsul Skoru (Product Usability Score)**: x/100

## 2. 🎨 Senior UI/UX Rəyi (Dizayn Sistemi & Memarlıq)
- **Müsbət cəhətlər**:
- **🔴 Kritik Qüsurlar (Critical)**: `file:line` ilə konkret token və düzəliş.
- **🟡 Təkmilləşdirmələr (Suggestions)**:
- **🟢 Xırda Cilalamalar (Polish)**:

## 3. 👥 5 Real İstifadəçinin Fərdi Rəyləri
- **Aysel (Abituriyent)**: "..."
- **Murad (Hüquqşünas)**: "..."
- **Leyla xanım (Valideyn)**: "..."
- **Tural (Power-User)**: "..."
- **Nigar (Dark Mode & A11y)**: "..."

## 4. 🛠️ Ən Vacib və Təcili 5 Fix (Prioritized Action Items)
1. ...
2. ...
3. ...
```
