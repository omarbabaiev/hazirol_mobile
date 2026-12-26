# Dəvət və bildiriş inteqrasiyası

Profil QR-ı GET /billing/referral cavabındakı şəxsi linki paylaşır. Telefon kamerasından link açıldıqda tətbiq kodu saxlayır və giriş tamamlandıqdan sonra POST /billing/referral/apply çağırır. Uğurlu tətbiqdə hər iki uyğun hesab 50 almaz alır. Profil dəvət pəncərəsi GET /wallet ilə real almaz balansını göstərir. Ana ekrandakı Coin ayrıca lokal iqtisadiyyatdır.

Android üçün hazirol.az/.well-known/assetlinks.json faylında tətbiqin paket adı və Play signing SHA-256 sertifikatı olmalıdır. iOS üçün hazirol.az/.well-known/apple-app-site-association faylında Apple Team ID və bundle ID ilə /i/* yolu təsdiqlənməlidir. Bu fayllar domeni idarə edən serverdə yayımlanır. Domen təsdiqlənmədən telefon kamerası linki brauzerdə aça bilər. Bu dəyişiklik daxili kamera skaneri əlavə etmir.

FCM tokeni girişdə və token yenilənəndə cihaz qeydiyyatından sonra serverə göndərilir. Android kanalları hazirol_push_v2 və daily_study_v2-dir. Backend-də FCM_PROJECT_ID və FCM_SERVICE_ACCOUNT_JSON mobil tətbiqin Firebase layihəsinə uyğun olmalıdır. iOS APNs açarı da Firebase-də qurulmalıdır.

Telefon yoxlaması üçün iki ayrı cihaz və yeni hesab istifadə edin. QR linki ilə girişdən sonra hər iki hesabın /wallet balansında 50 artım və /notifications siyahısında REFERRAL_REWARD olmalıdır. Eyni kodu təkrar açmaq balansı artırmamalıdır. offers=false olduqda almaz qəbzi siyahıda qalır, push göndərilmir.
