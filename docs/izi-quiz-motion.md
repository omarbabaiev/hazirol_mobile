# İzi ilə testin sonu

[Məşq nümunəsinə səsli baxış](../output/quiz/izi-quiz-preview.mp4) beş suallıq testin son cavabını, enerji bonusunu və nəticəni göstərir. Video Flutter testindən çıxarılıb. Səslər tətbiqin effektləri çağırdığı anlara yerləşdirilib.

| Videodakı vaxt | Əvvəl İzi-də | İndi İzi-də |
| --- | --- | --- |
| 00:04.2–00:04.8 | Kartın basılması, rəng dəyişikliyi, bir parıltı və 440 ms böyümə | Düz seçilən kart 5 piksel qalxır, üzərindən işıq keçir və iki küncdə ulduz yanır. Hərəkət 560 ms çəkir. Səhv cavabdan sonra göstərilən düzgün variant parıldamır. |
| 00:11.4–00:12.5 | Ardıcıl düzgün cavablar üçün ildırım və zolağın ucunda hissəciklər | İlk cəhddə bütün suallar düz olduqda 1040 ms ərzində düymədən zolağa ildırım qalxır. Zolaq qızılı-narıncı rəng alır və “QÜSURSUZ!” görünür. Eyni anda ikinci kombo göstərilmir. |
| 00:15.4–00:17.2 | İzi-nin sıçrayışı, kubok və konfeti | Ulduz qazanılan testdə narıncı lent, iri planda İzi və günəş şüaları nəticəyə keçid yaradır. Adi giriş 1,75 saniyə çəkir. XP əmsalı aktivdirsə, ilk sayğaca yer açmaq üçün giriş 780 ms çəkir. |
| 00:17.6–00:20.0 | XP, dəqiqlik və vaxt kartları, ayrıca nəticə səhifəsində paylaşım | Adi nəticədə sayğaclar 750 ms ara ilə başlayır. Əvvəl rəqəm və işarə, sonra çərçivə görünür. İcmaldan da paylaşmaq olur. |
| 00:22.3–00:25.6 | Videoda ayrıca tanıtım başlayır | Tanıtımı test axınına əlavə etmədim. |

İzi-də suallar variant seçimi ilə işləyir. Videodakı cütləşdirmə hərəkətini bu seçimlərə uyğunlaşdırdım. Sual növləri, qiymətləndirmə və XP hesablanması dəyişməyib.

İstinad videosunun səs treki səssizdir. İzi-nin yekun səsi icmal açılarkən başlayır. XP səsi yalnız müsbət qazanc təsdiqlənəndə səslənir. Dəqiqlik və vaxt kartlarına ayrıca qısa səslər bağlanıb. Səs söndürüləndə effektlər susur. Hərəkət azaldılanda yekun rəqəmlər dərhal göstərilir.
