# Dəvət və bildiriş inteqrasiyası

Profil QR-ı `GET /api/v1/billing/referral` cavabındakı şəxsi linki paylaşır. Telefon kamerasından link açıldıqda tətbiq kodu saxlayır və giriş tamamlandıqdan sonra `POST /api/v1/billing/referral/apply` çağırır. Yalnız REWARDED statusunda təsdiqlənmiş məbləğ göstərilir. QR pəncərəsində şərtlər və dəvət statistikası görünür. [Profil üzrə backend tələbləri](profil-backend-2026-12-29.md) statusların davranışını izah edir. Ana ekrandakı Coin ayrıca lokal iqtisadiyyatdır.

Android üçün `hazirol.az/.well-known/assetlinks.json` faylında tətbiqin paket adı və Play signing SHA-256 sertifikatı olmalıdır. iOS üçün `hazirol.az/.well-known/apple-app-site-association` faylında Apple Team ID və bundle ID ilə `/i/*` yolu təsdiqlənməlidir. Bu fayllar domeni idarə edən serverdə yayımlanır. Domen təsdiqlənmədən telefon kamerası linki brauzerdə aça bilər. Bu dəyişiklik daxili kamera skaneri əlavə etmir.

FCM tokeni girişdə və token yenilənəndə cihaz qeydiyyatından sonra serverə göndərilir. Android kanalları `hazirol_push_v2` və `daily_study_v2`-dir. Backend-də `FCM_PROJECT_ID` və `FCM_SERVICE_ACCOUNT_JSON` mobil tətbiqin Firebase layihəsinə uyğun olmalıdır. iOS APNs açarı da Firebase-də qurulmalıdır.

Telefon yoxlaması üçün iki ayrı cihaz və yeni hesab istifadə edin. REWARDED təsdiqindən sonra uyğun hesabların `/api/v1/wallet` balansında təsdiqlənmiş məbləğ qədər artım və `/api/v1/notifications` siyahısında `REFERRAL_REWARD` olmalıdır. Eyni kodu təkrar açmaq balansı artırmamalıdır. `offers=false` olduqda almaz qəbzi siyahıda qalır, push göndərilmir.
