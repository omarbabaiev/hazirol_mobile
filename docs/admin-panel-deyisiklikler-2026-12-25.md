# Admin Panel — Yekun Vəziyyət və Çatışmazlıqlar

**Yenilənmə tarixi:** 27 dekabr 2026 *(ilkin versiya: 25 dekabr 2026)*  
**Məqsəd:** Canlı test mühitinin ekran görüntülərinə əsasən artıq tamamlanan imkanları bağlamaq, qalan çatışmazlıqları və içi təsdiqlənməli bölmələri bir yerdə toplamaq.

---

## 1. Əlavə edilməli xüsusiyyətlər

| Prioritet | Bölmə / Ekran | Tələb |
|---|---|---|
| Yüksək | `Almaz & Mağaza` / `PRO` | **Dəvət (referral) və PRO mətn idarəsi:** dəvət mükafatını (hazırda 50 almaz) paneldən dəyişmək, aylıq/illik PRO kartlarının mətnlərini və üstünlüklərini redaktə etmək |
| Yüksək | `Kataloq & Xəritə` | **Dinamik sıralama:** fənn, mövzu və bölmələri sürükləyib-buraxmaqla (drag-and-drop) sıralamaq |
| Orta | `Kataloq & Xəritə` | **Xəritə və sandıq qaydaları:** öyrənmə xəritəsində hansı addımlardan sonra bonus sandıqların düşəcəyini və mükafatını təyin etmək |
| Orta | `İcmal` | **Dərin analitika:** ən çox səhv edilən suallar/mövzular, enerjinin bitdiyi əsas nöqtələr və reklam/PRO dönüşüm göstəriciləri |

---

## 2. İçərisi yoxlanmalı bölmələr (təsdiq siyahısı)

> Bu tab və pəncərələr 27 dekabr 2026 ekran görüntülərində bağlı olduğu üçün daxili imkanları ayrıca yoxlanmalıdır:

- [ ] **`Sual Bankı` → `+ Yeni sual`:** uyğunlaşdırma (`1 → A, 2 → B, 3 → C, D`) sual tipinin və canlı mobil önizləmənin mövcudluğu.
- [ ] **`Almaz & Mağaza` → `Enerji və limitlər`:** maksimum enerji, bərpa müddəti, 0–10 enerji təklif həddi, reklamla verilən enerji (+5) və gündəlik reklam limitinin redaktəsi.
- [ ] **`Oyunlaşdırma` → `Nailiyyətlər` və `Medallar`:** hər birinə kliklədikdə açılan pəncərədə verilmə şərtinin, ikonun və mükafatın idarəsi.
- [ ] **`Oyunlaşdırma` → `Sosial lent`:** paylaşımları gizlətmək və bərpa etmək imkanı.
- [ ] **`Bildiriş & Banner` → `Kampaniyalar`:** avtomatik bildiriş cədvəlini yaratmaq və paneldən açıb-söndürmək (toggle).
- [ ] **`Sistem & Audit`:** baxım rejimi (*maintenance mode*), məcburi yeniləmə (minimum versiya), reklam kill-switch, admin rol bölgüsü (super-admin, redaktor, dəstək) və audit jurnalı.
- [ ] **`Giriş / Sessiya (Auth)`:** 1–2 dəqiqədən sonra sessiyanın düşüb-düşmədiyi və token/refresh axınının stabilliyi.

---

## 3. Görünən kiçik düzəlişlər

- **`Sınaqlar` şablonu:** `INFORMATICS` və `FOREIGN_LANGUAGE` kodlarının `İnformatika` və `Xarici dil` kimi azərbaycan dilində göstərilməsi (`Məntiq` artıq azərbaycancadır).
- **`Bildiriş & Banner`:** aktiv qalan test bannerinin (`,mm,m`) deaktiv edilməsi və ya silinməsi.

---

## 4. 27 dekabr 2026 tarixində tamamlandığı təsdiqlənənlər

| Bölmə | Təsdiqlənən imkan |
|---|---|
| `İcmal` | Aktiv tələbə (günlük / 7g / 30g), yeni qeydiyyat, dərc olunmuş suallar, gözləyən esselər, sual şikayətləri, aktiv abunəçilər və gündəlik qrafiklər (`7 / 30 / 90 gün`) |
| `Kataloq & Xəritə` | `İstiqamət → Fənn → Mövzu → Bölmə` strukturu, yaratma/redaktə/aktiv-deaktiv və «Bölmə» terminologiyası |
| `Sual Bankı` | Mətn/xarici ID/tam ID axtarışı, fənn/mövzu/status filtri, `CSV / JSON idxalı`, kütləvi seçim və silmə ikonu |
| `Sınaqlar` | `Ümumi`, `Fənn`, `Mövzu` sınaqları və `DİM magistratura 2026` şablonundan yaratma |
| `Şikayət & Dəstək` | `Sual şikayətləri`, `Müraciətlər`, `FAQ`, `Hüquqi` bölmələri və status filtrləri (`Açıq`, `Baxılır`, `Düzəldildi`, `Rədd edildi`) |
| `İstifadəçilər` | Siyahıda və profildə avatar, `ALMAZ`, `ENERJİ (25 / 25)`, `LİQA`, `SERİYA`, `ÜMUMİ XP`, `İmtiyazlar` və fərdi `Bildiriş` tabı |
| `Almaz & Mağaza` | `Promo kodlar`, ümumi `Almaz jurnalı`, `Enerji və limitlər` tabı, almazla alınan əşyaların redaktəsi və düzəldilmiş «İpucu» təsviri (*“Çətin sualda həllə haradan başlamağı mətnlə göstərir.”*) |
| `Oyunlaşdırma` | `Liqa hədləri` (`Hədləri dəyiş`), reytinq (günlük/həftəlik/aylıq/illik/bütün dövr), `Anti-cheat` siqnalları və `Shadow-flag` / `Təmizlə` əməliyyatları |
| `Bildiriş & Banner` | `Bannerlər` (redaktə/silmə/aktiv-deaktiv), `Kampaniyalar` və `Xüsusi push` tabları |
