# Admin Panel — Dəyişikliklər və Backend Çatışmazlıqları

**Tarix:** 25 dekabr 2026  
**Məqsəd:** Backend-ə qoşulmuş admin paneldə düzəldilməli olan məqamları, əlavə edilməli idarəetmə funksiyalarını və backend API-si hələ hazır olmayan imkanları bir sənəddə toplamaq.

---

## 1. Tələb olunan dəyişikliklər və əlavələr

| # | Bölmə / Ekran | Dəyişiklik / Tələb | Növ |
|---|---|---|---|
| 1 | `Sual Bankı` (Magistratura) | Variantlı, açıq tipli və əlavə olaraq **uyğunlaşdırma** (məs. `1 → A`, `2 → B`, `3 → C, D`) sual formalarının dəstəyi | Yeni funksiya |
| 2 | `İstifadəçilər` (İmtiyazlar) | İstifadəçiyə imtiyaz veriləndə həmin istifadəçiyə avtomatik bildiriş göndərilməsi | Yeni funksiya |
| 3 | `Almaz & Mağaza` (`HINT`) | «İpucu» təsvirinin düzəldilməsi (səhv variantların yarısını silmir, yalnız mətnlə ipucu verir) | Mətn / uyğunsuzluq düzəlişi |
| 4 | `Almaz & Mağaza` | Seriya dondurma və almazla alınan bütün mağaza əşyalarının almaz qiymətini paneldən dəyişmək | Yeni funksiya / API tələbi |
| 5 | `Oyunlaşdırma` (Liqalar) | Liqaların XP hədlərini və keçid şərtlərini paneldən idarə etmək | Yeni funksiya / API tələbi |
| 6 | `Oyunlaşdırma` (Nailiyyət və medallar) | Hər nailiyyət/medalın üzərinə klikləyəndə açılan dialoq/ekran vasitəsilə verilmə şərtlərini idarə etmək | Yeni funksiya / API tələbi |
| 7 | `İstifadəçilər` | İstifadəçinin üzərinə klikləyəndə ona birbaşa bildiriş göndərmək | Yeni funksiya / API tələbi |
| 8 | `Giriş / Sessiya (Auth)` | Token müddətinin uzadılması (1–2 dəqiqədən sonra çıxıb qayıdanda yenidən giriş tələb edir) | Düzəliş / Backend konfiqurasiyası |
| 9 | `İstifadəçilər` | Profil kartında/ekranında istifadəçinin enerjisinin də göstərilməsi | Yeni funksiya / UI + API tələbi |
| 10 | `İstifadəçilər` | İstifadəçilərin həm siyahıda, həm də profilinə daxil olanda avatarı ilə birlikdə göstərilməsi | Yeni funksiya / UI + API tələbi |
| 11 | `Kataloq & Xəritə` | Mövzuların içindəki «Adi dərslər» / «Dərs əlavə et» terminlərinin «Bölmə» olaraq dəyişdirilməsi | Mətn / terminologiya düzəlişi |

### Detallı təsvir

1. **Magistratura üçün sual formaları (`Sual Bankı`)**
   - Hazırkı lokal admin panel tip modelində (`admin_panel/src/types/admin.ts`) `MCQ` (variantlı / A–E Test), `OPEN_ENDED` (açıq cavab), `LISTENING` və `ESSAY` tipləri mövcuddur.
   - Magistratura üçün **variantlı** (`MCQ`), **açıq tipli** (`OPEN_ENDED`) və əlavə olaraq **uyğunlaşdırma** (məsələn: `1 → A`, `2 → B`, `3 → C, D` formatında bir-birə və ya bir-çoxa uyğunlaşdırma) tipli sual forması dəstəklənməlidir.
   - Admin paneldə yaratma/redaktə forması, canlı önizləmə, backend sxemi və cavab yoxlama məntiqi uyğunlaşdırma tipini dəstəkləməlidir.

2. **İmtiyaz veriləndə avtomatik bildiriş (`İstifadəçilər`)**
   - Admin tərəfindən istifadəçiyə imtiyaz (`entitlement` — abunəlik, sınaq variantı, paket və s.) veriləndə həmin istifadəçiyə bildiriş göndərilməlidir.

3. **«İpucu» (`HINT`) təsvirinin düzəldilməsi (`Almaz & Mağaza`)**
   - Backend-ə qoşulmuş admin paneldə «İpucu» əşyasının təsvirində (*description*) **«dərsdə səhv variantların yarısını silir»** yazılıb. Bu yanlışdır.
   - Lokal `admin_panel/src/data/mockSeed.ts` faylındakı təsvir kimi (*«Çətin sualda həllə haradan başlamağı göstərir.»*), real davranışa uyğunlaşdırılmalıdır: **ipucu səhv variantları silmir, sadəcə yazı (mətn) şəklində ipucu verir**.

4. **Almazla alınan mağaza əşyalarının qiymətini dəyişmək (`Almaz & Mağaza`)**
   - **Seriya dondurma** (`STREAK_FREEZE`) və almazla alınan digər mağaza əşyalarının neçə almazla alındığını (almaz qiymətini) birbaşa `Almaz & Mağaza` ekranından dəyişmək mümkün olmalıdır.
   - *Əlaqə:* 2-ci bölmədəki **«Mağaza və enerji parametrləri»** maddəsinə baxın — hazırda bu qiymətlər yalnız backend konfiqurasiyasından dəyişir, redaktə üçün API əlavə olunmalıdır.

5. **Liqaların XP hədlərinin idarə olunması (`Oyunlaşdırma`)**
   - `Oyunlaşdırma` ekranında liqaların hansı XP/səviyyə həddinə çatanda hansı liqaya keçdiyini (`minXp` və keçid şərtləri) birbaşa admin paneldən idarə etmək mümkün olmalıdır.

6. **Nailiyyətlərin və medalların idarə olunması (`Oyunlaşdırma`)**
   - `Oyunlaşdırma` ekranında nailiyyətlərin və medalların nə zaman (hansı şərtlə) veriləcəyi də admin paneldən idarə edilməlidir.
   - Bütün nailiyyət və medalların üzərinə kliklədikdə/basdıqda onları idarə etmək üçün ayrıca **dialoq və ya ekran** açılmalıdır.

7. **İstifadəçiyə birbaşa bildiriş göndərmək (`İstifadəçilər`)**
   - `İstifadəçilər` ekranında istifadəçinin üzərinə kliklədikdə açılan hissədə həmin istifadəçiyə birbaşa bildiriş göndərmək imkanı olmalıdır.

8. **Token müddətinin qısa olması (`Giriş / Sessiya`)**
   - Hazırda admin panelə giriş etdikdən 1–2 dəqiqə sonra çıxıb yenidən qayıtdıqda sistem təkrar giriş tələb edir.
   - Token / sessiya müddəti uzadılmalıdır (həmçinin səhifədən çıxıb qayıtdıqda tokenin itməsi və ya refresh axını problemi varsa yoxlanıb düzəldilməlidir).

9. **İstifadəçi ekranında enerjinin göstərilməsi (`İstifadəçilər`)**
   - Hazırda istifadəçi ekranında profil, almaz, XP, seriya və imtiyazlar göstərilir.
   - Həmin ekranda istifadəçinin **enerjisi** də göstərilməlidir.

10. **İstifadəçilərin avatarları ilə göstərilməsi (`İstifadəçilər`)**
    - Admin paneldə ümumiyyətlə istifadəçilər siyahısında və konkret istifadəçinin profilinə daxil olanda istifadəçi **avatarı ilə birlikdə** göstərilməlidir.

11. **«Dərs» yerinə «Bölmə» termininin istifadə olunması (`Kataloq & Xəritə`)**
    - Mövzuların içində (məs. *İnformatika*, *Ədədi ardıcıllıqlar*) hazırda «Adi dərslər» və «Dərs əlavə et» yazılıb.
    - «Dərs» sözü əvəzinə **«Bölmə»** yazılmalıdır (məs. «Bölmələr», «Bölmə əlavə et», «Bölmə adı», «Bölməni redaktə et» və silmə/xəbərdarlıq mətnləri).
    - *Qeyd:* Lokal [CatalogView.tsx](file:///Users/omarbabayev/StudioProjects/hazirol_mobile/admin_panel/src/views/CatalogView.tsx#L799-L805) faylında da eyni «Adi dərslər» / «Dərs əlavə et» yazıları (eləcə də modal başlıqları və silmə təsviri) mövcuddur; ayrıca 627-ci sətirdə fənn başlığında da `BÖLMƏ {ordinal}` yazıldığı üçün terminlərin qarışmamasına diqqət edilməlidir.

---

## 2. Backend-də hələ olmayanlar

> Bu imkanlar yeni dizaynda var idi. API əlavə olunanda paneldə açıla bilər.

- **Admin audit jurnalı** — Hansı adminin nəyi dəyişdiyini göstərən siyahı.
- **Anti-cheat siqnalları və shadow-flag** — Şübhəli hesabların siyahısı və işarələnməsi.
- **Sosial lentin moderasiyası** — Paylaşımları gizlətmək və bərpa etmək.
- **Mağaza və enerji parametrləri** — Qiymətlər və limitlər yalnız backend konfiqurasiyasından dəyişir.
- **Kampaniyanı açıb-söndürmək** — Cədvəl backend-dədir. Paneldən yalnız əl ilə göndərmək olur.
- **Sualı silmək və mətnə görə axtarmaq** — Sual arxivlənir, axtarış isə yalnız tam ID ilədir.
- **Ümumi almaz jurnalı** — Jurnal hər istifadəçi üçün ayrıca açılır.
