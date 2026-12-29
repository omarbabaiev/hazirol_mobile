# Testə girişdə enerji təklifləri

Adi, vaxt məhdudiyyəti olmayan testdə 0–10 enerji qaldıqda üç seçim açılır. Enerji sıfırdırsa, “Enerji ilə başla” düyməsi gizlənir. Paneli bağlamaq testi başlatmır. Enerji bərpa olunanda panel ikinci dəfə açılmır. Gündəlik pulsuz bonus enerji ekranında ayrıca qalır.

## Reklamın aktivləşdirilməsi

Android və iOS üçün SDK nümunə tətbiq ID-ləri ilə qurulub. Real reklam vahidi təyin edilməyibsə, server hesabında kart “Reklam · Tezliklə” göstərir. Lokal rejimdə üç saniyəlik demo sona çatanda +5 enerji verilir. Gündə üç dəfə istifadə etmək olar.

1. Android üçün Gradle-da `ADMOB_APP_ID` parametrini öz tətbiq ID-nə dəyiş. Məsələn, mühit dəyişəni kimi `ORG_GRADLE_PROJECT_ADMOB_APP_ID` təyin et.
2. iOS üçün `ios/Flutter/AdMob.xcconfig` faylına `ADMOB_APP_ID = <iOS tətbiq ID-si>` yaz.
3. AdMob mükafatlı reklam vahidində SSV ünvanını serverin `/api/v1/public/ads/admob/ssv` yoluna yönəlt. Tətbiq istifadəçi ID-sini `user_id`, hər reklam üçün yeni UUID-ni `custom_data` kimi göndərir. Server təsdiqi gecikəndə tətbiq eyni UUID ilə sorğunu təkrarlayır.
4. Android yığımında `--dart-define=ADMOB_ENERGY_ANDROID=<reklam vahidinin ID-si>`, iOS yığımında `--dart-define=ADMOB_ENERGY_IOS=<reklam vahidinin ID-si>` istifadə et. Tətbiq ID-si və reklam vahidinin ID-si fərqlidir.
5. Test cihazında reklamı yarıda bağlamağı, tam izləməyi, gecikmiş server təsdiqini və gündəlik limiti yoxla. Canlı balans yalnız `/energy/claim-ad-reward` cavabından yenilənir.

## İzi PRO

PRO kartı `/billing/store` cavabındakı `FULL_MONTHLY` və `FULL_YEARLY` planlarının platformaya uyğun məhsul ID-lərini sorğulayır. Qiymət cihazın mağazasından gəlir. Alış və bərpa zamanı `/billing/purchases` Apple əməliyyat ID-sini və ya Google alış tokenini təsdiqləyir. Limitsiz enerji üçün serverin enerji cavabında `unlimited` aktiv olmalıdır.

Buraxılışdan əvvəl App Store sandbox və Google Play test hesablarında alış, ləğv və bərpanı yoxla. Gecikmiş alışın təsdiqi zamanı panel bağlanıbsa, PRO panelini açıb “Alışları bərpa et” düyməsindən istifadə et.
