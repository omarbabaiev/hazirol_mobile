# Magistratura üçün gündəlik məşq və sınaqlar

**Təklif.** [Sınaq kataloqu planını](magistratura-sinaq-planlari.md) bir almaz balansı ilə işə salaq. Beş sual bir məşq mərhələsi olsun. Tələbə gündəlik hədəfinə qədər ardıcıl məşq edə, çətinlik çəkdiyi mövzulardan yeni suallar seçə və ayrıca vaxtlı sınağa girə bilsin. Pul yalnız almaz paketi alınanda tutulur. Aşağıdakı yeni qiymətləri ilk buraxılışda yoxlamağı təklif edirəm.

Məsələn, 20 sual seçən tələbə həmin gün 10 məntiq, 5 informatika və 5 ingilis dili sualı işləyir. Dörd mərhələ ərzində xəritəyə qayıtmağa ehtiyac yoxdur. Açıq dərslər, seçdiyi fənlər və əvvəl gördüyü suallar növbəti beşliyi müəyyən edir. Hədəfə çatanda adi məşq yenə açıq qalır.

## Tələbə nə alır?

| Seçim | Tələbənin əldə etdiyi imkan | Almaz |
|---|---|---:|
| Xəritədə məşq | Hər mərhələdə 5 sual, dərhal izah, səhvlərin pulsuz təkrarı. 10, 20 və 30 suallıq hədəflərdən sonra da davam etmək olur | Giriş pulsuzdur |
| Tam enerji | İndiki qayda ilə enerjini 25-ə çatdırır | 60 |
| Fərdi məşq | Çətinlik çəkdiyi mövzulardan 20 yeni sual, 4 qısa mərhələ, dərhal izah, yarımçıq yerdən davam | 50 |
| Mövzu sınağı | Bir mövzu üzrə 15 sual, 20 dəqiqə, nəticə və izahlar. Alınmış variant həmişə açıq qalır | 70 |
| Mövzu dəsti | Eyni mövzunun 3 fərqli variantı. Əvvəlki alışlar qiymətdən çıxılır | Cəmi 170 |
| Ümumi sınaq · test hissəsi | 3 fənn, 95 sual, 180 dəqiqə, 1 vaxtlı cəhd, fənn və mövzu təhlili. Esse daxil deyil | 350 |

Üçlük dəst hazırdırsa, tək-tək alan tələbə ardıcıl 70, 70 və 30 almaz ödəyir. İlk alışdan sonra qalan iki variantı birlikdə 100 almaza da aça bilər. Təkrarda əvvəlki nəticə qalır, yeni nəticədə “Təkrar” yazılır. Ümumi sınağın cavablarını yenidən oxumaq və səhvləri işləmək pulsuzdur. Yeni ödəniş yalnız yeni variant seçiləndə təklif edilir.

**Gündəlik alışın səbəbi.** [Hazırkı məşqdə](../lib/features/quiz/quiz_screen.dart#L139) ilk cavab səhv olanda 1 enerji gedir. [Ardıcıl 5 düzgün cavab](../lib/features/energy/energy_controller.dart#L192) 6-dək enerji qaytarır. Buna görə güclü tələbənin tam enerji almağa az ehtiyacı ola bilər. Fərdi məşq ona vaxt qazandırır. Məsələn, 20 sualın 10-u say sistemlərindən, 5-i alqoritmlərdən, 5-i qarışıq təkrardan seçilir. Alışdan əvvəl bölgü görünür və tələbə mövzunu dəyişə bilir. Məlumat azdırsa, mövzunu özü seçir. Ödənişsiz səhv təkrarı isə artıq gördüyü suallarla işləyir.

## Ekranlarda nə dəyişir?

1. **Fənlər.** Xəritə, İzi, enerji, almaz və gündəlik hədəf eyni yerdə qalır. Tələbə “Məşqə başla · 5 sual” seçir. Hər beşlikdən sonra “Bu gün 5/20 · Daha 5 sual” və “Səhvlərim” görünür. Növbəti açıq dərsə bir toxunuşla keçir. Eyni suallar qalıbsa, düymədə “Təkrar et” yazılır. Hər beşlik saxlanır, uzun mükafat ardıcıllığı sessiyanın sonuna yığılır.
2. **Hədəf tamamlananda.** Əsas seçim “Məşqə davam et” qalır. Həmin gün bir dəfə “Sənin üçün 20 yeni sual · 50 almaz” təklifi görünür. Tələbə istədiyi vaxt “Tapşırıqlar”dakı gündəlik hədəfdən də bu seçimi aça bilər. Təklif avtomatik ödəniş pəncərəsi açmır.
3. **Sınaqlar.** [Alt menyuda](../lib/app/hazirol_app.dart#L220) dördüncü yerdə “Lent” əvəzinə “Sınaqlar” gəlir. “Lent” “Daha çox”a keçir. Beləliklə, Fənlər, Tapşırıqlar və Liderlər keçidləri yerində qalır. Sınaqlar ekranında əvvəl aktiv cəhd üçün “Davam et”, sonra “Mövzu sınaqları”, “Ümumi sınaqlar” və “Nəticələrim” görünür. İlk tanışlıq üçün bir dəfə 19 suallıq pulsuz nümunə təklif olunur.
4. **Mövzudan giriş.** [“Bütün testlər” panelində](../lib/features/topics/widgets/quiz_picker_sheet.dart#L204) “Say sistemləri üzrə sınaq” keçidi birbaşa həmin mövzunu açır. Dərs bitəndə də bu keçid görünür. Kataloqdan gələn tələbə ilk dərsi keçmədən sınaq seçə bilər. Xəritədə gizlətdiyi fənn ümumi sınaqda qalır.
5. **Nəticədən məşqə qayıdış.** “67/95 · İnformatika 13/25 · Say sistemlərində 3 səhv” → “3 səhvi təkrar et” → istəsə “20 yeni sual” və ya növbəti mövzu variantı. İzahlara giriş mükafat ekranı və əlavə ödəniş tələb etmir.

**Ödəniş nümunəsi.** Mövzu sınağı 70 almazdır, balans 45-dir. Mövcud [almaz paneli](../lib/features/shop/diamond_sheet.dart#L34) “25 almaz çatmır” göstərir. Tələbə 50 almaz alarsa, əvvəlcə seçdiyi varianta qayıdır. “Başla · 70 almaz” düyməsinin yanında “25 almaz qalacaq” yazılır. Yalnız bu təsdiqdən sonra vaxt başlayır. Vaxtlı sınaqda çıxışdan əvvəl vaxtın davam edəcəyi bildirilir.

## Həftəlik hesab

[Demo cüzdanında](../lib/data/mock/local_reward_repository.dart#L12) 50 almaz 0,99 ₼, 120 almaz 1,99 ₼, 350 almaz 4,99 ₼, 800 almaz 9,99 ₼, 2 000 almaz 19,99 ₼ göstərilir. Bir fərdi məşq və bir mövzu sınağı birlikdə 120 almaza düşür. Bir ümumi sınağı 350 almazlıq paket tam qarşılayır.

Tələbə hər gün sandığı açıb hədəf mükafatını götürsə, 7 × (10 + 10) = 140 almaz yığır. Hər gün könüllü olaraq 3 demo reklama baxsa, həftədə əlavə 105 almaz qazanır. Hesab sıfır balansdan başlayır, birdəfəlik bonuslar və başqa xərclər nəzərə alınmır. Həftə ərzində qazanılan almazların alışdan əvvəl əlçatan olduğu fərz edilir.

| Bir tələbənin həftəlik seçimi | Xərc | 140 almaz yığanda çatmır | 245 almaz yığanda çatmır |
|---|---:|---:|---:|
| Yalnız xəritə və səhv təkrarı, enerji almadan | 0 | 0 | 0 |
| 5 fərdi məşq | 250 | 110 | 5 |
| 1 mövzu dəsti | 170 | 30 | 0 |
| 2 fərdi məşq, 1 mövzu variantı və 1 ümumi sınaq | 520 | 380 | 275 |

Sonuncu nümunədə reklama baxmayan tələbə 350 və 50 almazlıq paketlərlə 5,98 ₼ ödəyib 20 almaz saxlaya bilər. Bütün reklamlara baxan tələbəyə 4,99 ₼-lik paket yetər və 75 almaz qalar. İstifadəçi gözləməyi də seçə bilər. Almaz çatışmazlığı satış proqnozu vermir.

**Paket seçimi.** [Hazırkı seçim qaydası](../lib/data/mock/local_reward_repository.dart#L27) bir əməliyyatda çatışmazlığı örtən ilk paketi göstərir. Məsələn, balans sıfırdırsa, 170 almazlıq mövzu dəsti üçün 350 almaz təklif edər. Paneldə 120 + 50 almazın iki ayrı alışla 2,98 ₼-ə başa gəldiyini də göstərək. Hər alış ayrıca təsdiqlənir. İkinci alış ləğv edilərsə, alınmış 120 almaz balansda qalır.

**Əsas biznes riski.** Reklamla həftədə beş fərdi məşqin demək olar bütün xərcini qarşılamaq olur. İlk təcrübədə pulsuz mükafatları eyni saxlayıb 20 suallıq fərdi məşqi 50 və 60 almazla ayrı qruplarda yoxlamaq olar. 60 almaz olduqda beş məşq üçün maksimum reklamla da 55 almaz çatmır. Qiyməti qaldırmazdan əvvəl məşq sayı, enerji satışları, reklam gəliri və geri qayıdışa birlikdə baxmaq lazımdır.

## Buraxılış üçün beş qərar

1. **Ödəniş xəritəni bağlamasın.** [Mövzunun tamamlanması](../lib/data/models/topic.dart#L54) bütün dərslərdən ulduz tələb edir. Ödənişli variantları `topic.quizzes` siyahısına salmayaq. Kataloqda `topicId` ilə əlaqə saxlayaq. Sınaq balı tarixçədə qalsın. Əlavə məşq və sınaq üçün liqa XP-si, yeni ulduz və ayrıca almaz mükafatı verilməsin. Cavablandırılmış suallar ilk cəhddə gündəlik sayğaca bir dəfə yazılsın, fəaliyyət günü qorunsun.
2. **Alınmış sessiya yarıda kəsilməsin.** Enerji yalnız adi məşqdə işləsin. Almazla açılmış məşqdə və sınaqda enerji tutulmasın. Sınaqda ipucu, reklam, dərhal cavab yoxlaması və təkrar növbəsi olmasın. Suallara qayıtmaq, işarələmək, cavabı dəyişmək və vaxt bitəndə avtomatik təhvil vermək mümkün olsun. Şəbəkə kəsiləndə cavablar cihazda qorunsun. Server vaxtı və vaxtında qəbul edilmiş cavablar bərpa zamanı göstərilsin.
3. **Bir alış bir dəfə tutulsun.** [Əsas tətbiq](../lib/main.dart#L44) yerli cüzdan və nümunə suallar işlədir. [Alış hazırda simulyasiyadır](../lib/features/shop/diamond_sheet.dart#L114). Mağaza qəbzini server yoxlasın. Qiymət, mövcud alış, abunə və cəhd hüququ serverdən gəlsin. Almazın çıxılması ilə giriş hüququ eyni əməliyyatda saxlanılsın. Təkrar toxunuşda və bərpada eyni hüquq qaytarılsın. Hüquq verilməyibsə, almaz tutulmasın.
4. **Köhnə tariflər ayrıca yoxlanılsın.** [API sxemində](../api-docs.json) `payWithCoins` fənn və ümumi sınaq üçün 12 və 30 coin təsvir edir. Bu rəqəmlər yeni almaz tarifləri kimi istifadə edilməsin. [Mobil cəhd sorğusu](../lib/data/api/api_quiz_repository.dart#L21) indi yalnız `quizId` göndərir. Mövzu variantı, dəstə keçid və fərdi məşq üçün server hüquqları əlavə edilməlidir. [Pulsuz hesabın ilk 5 izah məhdudiyyəti](../MOBILE_API.md#7-test--sınaq-həlli) alınmış məzmuna tətbiq edilməsin.
5. **Əvvəl məzmun, sonra satış.** [Aktiv üç fənn](../lib/data/mock/mock_catalog_repository.dart#L32) üzrə [yerli bankda](../lib/data/mock/mock_seed_data.dart#L342) 9 mövzu və 50 sual var. Gündə 20 fərqli sualla bir həftəyə 140 adi məşq sualı lazımdır. Əvvəl bu bankı genişləndirib ardıcıl məşqi və 19 suallıq nümunəni yoxlayaq. Sonra hər fəndən bir mövzuya 3 × 15 sual, ayrıca fərdi məşq bankı və bir 95 suallıq variant hazırlayaq. Nümunə və sınaqlar birlikdə 249 fərqli sual tələb edir. Həftədə beş fərdi məşq üçün də əlavə 100 uyğun sual lazımdır. 20 yeni uyğun sual yoxdursa, fərdi məşq satılmasın. Sadəcə variantların sırasını dəyişmək yeni sual sayılmasın.

[DİM-in 2026 qəbul modelində](https://dim.gov.az/index.php/az/metbuat/xeberler/magistraturaya-sened-qebulu-elan-edilir-3) məntiq üzrə 50, informatika üzrə 25, xarici dil üzrə 20 tapşırıq var. Açıq cavab və [dinləmə](https://dim.gov.az/az/metbuat/xeberler/ali-tehsil-muessiselerinin-magistraturalarina-qebul-imtahani-kecirilecek-3) işləyəndə “Ümumi sınaq · test hissəsi”ni 95 üzərindən göstərək. “Tam sınaq” adı ayrıca 30 dəqiqəlik esse və qiymətləndirmə hazır olanda istifadə edilsin. Buraxılışdan əvvəl müvafiq qəbul ilinin formatını yoxlayaq.

## Uğuru necə ölçək?

Hər 100 aktiv tələbəyə düşən təsdiqlənmiş paket satışını, reklam gəlirini, geri ödənişləri, mağaza və məzmun xərclərini müqayisə edək. Balans ekranda bir olsun. Hesabatda alınan və qazanılan almazlar, eləcə də enerji, fərdi məşq, mövzu və ümumi sınaq xərcləri ayrıca izlənilsin. Almaz xərclənəndə həmin paketin pulunu ikinci dəfə gəlirə yazmayaq.

Əvvəl yeni pulsuz məşq axını ilə başlanğıc göstəricilərini ölçək. Sonra bir qrupda yalnız sınaqları, digərlərində sınaqlarla birlikdə 50 və ya 60 almazlıq fərdi məşqi açaq. 7 gün sonra qayıdış, həftəlik fərqli sual sayı, sınağı bitirmə, səhvlərdən məşqə keçid və 30 gündə ikinci paket alışı əsas göstəricilər olsun. Gündəlik məşq satışının ümumi gəliri artırdığını enerji və sınaq satışlarındakı dəyişikliklə birlikdə qiymətləndirək.
