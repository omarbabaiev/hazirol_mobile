import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hazirol_mobile/app/bindings/initial_binding.dart';
import 'package:hazirol_mobile/app/routes/app_pages.dart';
import 'package:hazirol_mobile/app/translations/az_az.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_scroll_behavior.dart';
import 'package:hazirol_mobile/core/theme/app_theme.dart';
import 'package:hazirol_mobile/core/theme/theme_controller.dart';
import 'package:hazirol_mobile/firebase_options.dart';
import 'package:hazirol_mobile/services/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    GetStorage.init(),
    Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ),
  ]);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  InitialBinding().dependencies();
  unawaited(Get.find<PushNotificationService>().init());
  runApp(const HazirolApp());
}

class HazirolApp extends StatelessWidget {
  const HazirolApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();

    return Obx(
      () => GetMaterialApp(
        title: 'Hazırol',
        scrollBehavior: AppScrollBehavior(),
        debugShowCheckedModeBanner: false,
        initialRoute: AppPages.initial,
        getPages: AppPages.routes,
        translations: AzAz(),
        locale: const Locale('az', 'AZ'),
        fallbackLocale: const Locale('az', 'AZ'),
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeController.themeMode,
        // Solid underlay only — each GetPage paints the full gradient itself
        // so slide/fade transitions never flash a transparent gap.
        builder: (context, child) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return ColoredBox(
            color:
                isDark ? AppColors.darkBackground : AppColors.lightBackground,
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
