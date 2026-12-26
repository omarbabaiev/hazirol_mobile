# Hazır Ol · İzi — Admin Studio (Standalone Mock Panel)

Hazır Ol · İzi mobil tətbiqinin bütün biznes qaydaları, **DİM 2026 Magistratura** formatı, oyunlaşdırma mexanikaları və **İzi × Duolingo** dizayn sistemi ilə hazırlanmış müstəqil admin panel.

> **Vacib:** Panel **backende bağlı deyil**. Bütün əməliyyatlar `localStorage` üzərində işləyən `mockAdminApi` ilə icra olunur. Backend komandası yalnız `src/services/apiContract.ts` interfeysini real HTTP çağırışları ilə implementasiya edib `src/services/index.ts`-də bir sətiri dəyişməlidir.

## İşə salmaq

```bash
cd admin_panel
npm install
npm run dev
```

İstehsal build:
```bash
npm run build
```

## Dizayn və UX Xüsusiyyətləri

- **Hazır Ol · İzi brend dili:** `IziRounded` şriftləri, orijinal İzi maskot şəkilləri və fənn SVG ikonları `public/assets/` altında daxildir.
- **İşıqlı / İzi Qaranlıq Rejim:** Üst sağ düymə ilə rahat İşıqlı rejim və mobil tətbiqin orijinal qaranlıq palitrası (`#131F23`, `#1F2933`, `#29363F`) arasında keçid.
- **Taktil Duolingo 3D kart və düymələr:** Aydın iyerarxiya, yumşaq keçidlər, `⌘K` / `Ctrl+K` sürətli axtarış pəncərəsi.
- **Canlı Mobil Önizləmələr:**
  - Sual Bankı redaktorunda **canlı İzi quiz ekranı önizləməsi**
  - Banner və Push bölməsində **canlı mobil banner / iOS bildiriş önizləməsi**

## Bölmələr

1. **İcmal** — KPI kartları, 7 günlük aktivlik və almaz axını qrafikləri, DİM 2026 sual hazırlıq barı, double-entry uzlaşma zolağı.
2. **Kataloq & Xəritə** — İstiqamətlər, fənlər, mövzular, mövzu sandıqları (+25💎) və adi 5-suallıq dərslər (`topic.quizzes` — ödənişli sınaqlardan ayrı!). Placeholder başlıq validasiyası daxildir.
3. **Sual Bankı** — `MCQ`, `OPEN_ENDED`, `LISTENING`, `ESSAY` dəstəyi, hovuz filtri, canlı telefon önizləməsi və sandboxed import modalı.
4. **Sınaqlar (DİM 2026)** — 19q pulsuz diaqnostika, 20q fərdi məşq, 15q/70💎 mövzu sınağı, 3-lü dəst (170💎), 95q/180 dəq/350💎 ümumi sınaq və hazırlıq kilidi.
5. **Esse Yoxlanışı** — Anonimləşdirilmiş split-ekran yoxlanış, 0–5 bal rubrika slayderləri və hazır rəy şablonları.
6. **Şikayət & Dəstək** — Sual şikayətləri (birbaşa sual redaktoruna keçid), dəstək müraciətləri, FAQ və hüquqi sənədlər.
7. **İstifadəçilər (360°)** — `displayName = Ad Soyad` qaydası, 10 liqa, XP/almaz düzəlişi, imtiyaz hədiyyəsi, shadow-flag və bloklama.
8. **Almaz & Mağaza** — Double-entry jurnal, IAP paketləri (`diamonds_50..2000`), mağaza əşyaları (`30/25/10/20/60`), promo kodlar, `Asia/Baku` enerji/sandıq/reklam limitləri.
9. **Oyunlaşdırma & Sosial** — 10 liqa, 30×3 nailiyyət matrisi, 12 medal, sosial lent moderasiyası.
10. **Bildiriş & Banner** — `IN_APP` deepLink whitelist, `Asia/Baku` push kampaniyaları, canlı push önizləməsi.
11. **Sistem & Kontrakt** — Backend endpoint xəritəsi (`Greenfield` vs `Legacy Swagger`), dəyişməz audit jurnalı, fraud siqnalları və mock sıfırlama.

## Backend İnteqrasiya Planı

| Fayl | Rolu |
|---|---|
| `src/types/admin.ts` | Backend DTO-ları ilə 1:1 uyğun TypeScript modelləri |
| `src/services/apiContract.ts` | Bütün admin metodlarının interfeysi |
| `src/services/mockAdminApi.ts` | Aktiv mock implementasiya (`localStorage`) |
| `src/services/httpAdminApi.stub.ts` | Real API bağlantısı üçün hazır skeleton |
| `src/services/index.ts` | `mockAdminApi` → `httpAdminApi` keçid nöqtəsi |

İstinad sənədləri: `../docs/izi-greenfield-backend-blueprint.md`, `../docs/backend-service-specification.md`, `../docs/magistratura-almaz-modeli.md`.
