# Liderlər · Təkrar Duo auditi

[İlkin audit](liderler-duo-audit-2026-12-29.md) · [Backend tələbləri](liderler-backend-2026-12-29.md)

## 1. Qiymət

| Meyar | İlkin | Təkrar |
|---|---:|---:|
| Naviqasiya | 78 | 78 |
| Öyrənmə yolu | 72 | 82 |
| Məşq | 42 | 77 |
| Oyunlaşdırma | 53 | 70 |
| Dizayn və əlçatanlıq | 82 | 82 |
| Sosial | 54 | 59 |
| Məlumat bütövlüyü | 60 | 77 |
| **Orta** | **63** | **75** |

Kod və avtomatlaşdırılmış testlər üzrə ekspert qiymətidir. İstifadəçinin son göstərişi ilə yeni vizual elementlər geri götürüldü.

## 2. Saxlanan üstünlüklər

Həftəlik siyahı, podium, liqa başlığı, ilk on yeri ayıran xətt və vurma misalları ilə oynanan oyun əvvəlki görünüşdə saxlanılır. Serverin enerji dəyəri və XP məlumatları mövcud elementlərə ötürülür.

## 3. Müqayisə

Qısa fayl yolları lib/features/leaderboard qovluğuna aiddir.

| Sahə | HazırOl | Duo meyarı | Status | Sübut |
|---|---|---|---|---|
| Məşq | Cütlər serverdə təsdiq olunur | Təsdiqli mükafat | 🟡 real server sınağı qalır | pair_challenge.dart:184–268 |
| Liqa | Server pilləsi üstün tutulur | Vahid pillə | ✅ | league_header.dart:26–50 |
| Sıra | Bərabər yer və siyahıdan kənar istifadəçi | Düzgün şəxsi mövqe | ✅ | leaderboard_screen.dart:412–444 |
| Sosial | Bloklanmış sətirlər süzülür | Məxfilik | ✅ cari siyahı | leaderboard_screen.dart:136–142,244 |
| Görünüş | Həftəlik seçim saxlanılıb | Əlavə filtrlər | 🔵 istifadəçi seçimi | leaderboard_screen.dart:239–245 |

## 4. Axınlar

- Giriş → serverin uyğunluq həddi → həftəlik sıra. Lokal iki test həddi yalnız lokal rejimdə ilkin maneədir. Server cavabı ziddiyyətlidirsə təkrar yoxlama mümkündür.
- Oyun → başlama → beş cüt → təsdiq → növbəti səviyyə. Sorğu açarının saxlanması, yarımçıq cavab, düzgün cütlər, hesab dəyişməsi və XP cavabı yerli HTTP testləri ilə yoxlandı. Sübut — test/leaderboard_contract_test.dart.
- Həftə keçidi → yeniləmə → pillə müqayisəsi. Eyni həftənin ən yaxşı nəticəsinin təkrar qeyd olunması əlavə təbrik yaratmır. Sübut — test/weekly_changes_test.dart.
- Ekran ölçüsü → ilk onluq → podium → paylaşma. Dar ekran, böyük mətn və animasiya seçimləri üzrə testlər keçdi. Sübut — test/promotion_zone_test.dart və test/pair_challenge_test.dart.

## 5. Qalan işlər

- **P0** — test serverində bir enerji tutulması və bir XP yazılışını təsdiqləmək. lib/data/api/api_pair_challenge.dart:51–119.
- **P1** — həftəlik yüksəlmə qaydasını, identifikatoru və rəsmi yekun podiumu backend ilə dəqiqləşdirmək. leaderboard_screen.dart:414–433,611. Yeniləmə xətasında saxlanan nəticə üçün əlavə vaxt paneli geri götürülüb.
- **P2** — dövr və dost filtrləri, şəxsi yer və XP fərqi paneli, istifadəçi adı və profil keçidi bu versiyanın interfeysinə daxil edilməyib.

Yekun hədəfli yoxlamada 18/18 test keçdi. Liderlər, oyun API-si və reytinq repozitoriyasının statik analizində problem tapılmadı.

Tam Flutter sınağında 576 testdən 565-i keçdi. 11 uğursuz sınağın 7-si feed_regression_test.dart, 2-si feed_screen_test.dart, 1-i Lent addımında mvp_flow_widget_test.dart, 1-i salamlaşma üçün izi_motion_test.dart faylındadır.
