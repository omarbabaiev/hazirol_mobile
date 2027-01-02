import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_panel_skeletons.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/features/rewards/demo/reward_demo.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_exit_dialog.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/features/auth/widgets/legal_document_sheet.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_share.dart';
import 'settings/devices_settings.dart';
import 'settings/settings_widgets.dart';
import 'settings/learning_settings.dart';
import 'settings/licenses_screen.dart';
import 'settings/profile_settings.dart';
import 'settings/notification_settings.dart';
import 'settings/course_settings.dart';
import 'settings/subscription_notice.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key, this.notifications = false});
  final bool notifications;

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  void _help() {
    final progress = AppScope.of(context).progressRepository;
    final local = progress is LocalProgressRepository;
    final last =
        progress is LocalProgressRepository ? progress.lastResult : null;
    showIziPanel<void>(
        context,
        (ctx) => Padding(
            padding: const EdgeInsets.all(22),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              IziCloseHeader(
                  child: Image.asset('assets/images/izi_face.png', width: 72)),
              Text('Yardım və nəticələr',
                  style: Theme.of(ctx).textTheme.titleLarge,
                  textAlign: TextAlign.center),
              const SizedBox(height: 14),
              Text(last == null
                  ? 'Hələ saxlanmış nəticə yoxdur.'
                  : 'Son nəticən · $last'),
              const SizedBox(height: 12),
              Text(local
                  ? 'Nəticələr bu cihazda saxlanır. Nəticən görünmürsə, eyni hesabla daxil olduğunu yoxla. Tətbiqin məlumatlarını silmə. Saxlama xətası zamanı testdən çıxmadan “Yenidən saxla” düyməsinə bas.'
                  : 'Nəticələrin hesabında təhlükəsiz saxlanır. Eyni hesabla istənilən cihazdan daxil olub proqresini görə bilərsən.'),
              const SizedBox(height: 12),
              const Text(
                  'Tam məşqdə hər sualın gün ərzində ilk düzgün cavabı 10 XP verir. Təkrar cavablar günlük hədəfə daxildir. Həftəlik xal bazar ertəsi sıfırlanır. Ümumi xalın qalır.'),
              const SizedBox(height: 18),
              TactileButton(
                  label: 'Dəstək üçün paylaş',
                  variant: TactileButtonVariant.neutral,
                  onPressed: () async {
                    final detail =
                        'Son saxlanmış nəticə · ${last ?? "tapılmadı"}.';
                    await showIziShare(ctx,
                        heading: 'Dəstək üçün paylaş',
                        title: 'Nəticə ilə bağlı kömək lazımdır.',
                        detail: detail,
                        message:
                            'HazırOl · Nəticə ilə bağlı kömək lazımdır. $detail');
                  }),
            ])));
  }

  bool _isLoggingOut = false;

  Future<void> _confirmLogout(BuildContext context) async {
    if (_isLoggingOut) return;
    final auth = AppScope.of(context).authRepository;

    final confirm = await showIziExitDialog(
      context,
      title: 'Hesabdan çıxmaq istəyirsən?',
      signingOut: true,
      message:
          'İstənilən vaxt yenidən daxil olub qaldığın yerdən davam edə bilərsən.',
    );
    if (confirm == true && mounted) {
      setState(() => _isLoggingOut = true);
      try {
        await auth.logout();
      } catch (_) {
        if (context.mounted) {
          showIziNotice(context, 'Hesabdan çıxmaq alınmadı.');
        }
      } finally {
        if (mounted) setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.notifications) return const NotificationSettings();
    final deps = AppScope.of(context);
    final auth = deps.authRepository;
    final actionInk = settingsActionInk(context);
    final logoutInk = context.palette.brightness == Brightness.dark
        ? context.palette.error
        : context.palette.errorShadow;
    return ListenableBuilder(
        listenable: auth.changes,
        builder: (ctx, _) {
          final user = auth.currentUser;
          if (user == null) return const SizedBox.shrink();
          return SettingsPage(title: 'Ayarlar', close: true, children: [
            const SettingsHeading('HESAB', first: true),
            SettingsRow('Profil',
                onTap: () =>
                    openSettings(context, ProfileSettings(user: user))),
            SettingsRow('Parametrlər',
                onTap: () => openSettings(context, const LearningSettings())),
            SettingsRow('Bildirişlər',
                onTap: () => openSettings(context, const NotificationSettings())),
            SettingsRow('Kurslar',
                onTap: () => openSettings(context, const CourseSettings())),
            if (auth is ApiAuthRepository && auth.syncPostLoginWithServer)
              SettingsRow('Aktiv cihazlar',
                  onTap: () =>
                      openSettings(context, const ActiveDevicesScreen())),
            if (deps.extrasRepository != null)
              SettingsRow('Hazırkı planım',
                  onTap: () =>
                      openSettings(context, const SubscriptionScreen())),
            SettingsRow('Məxfilik',
                onTap: () => _legal('PRIVACY', 'Məxfilik siyasəti')),
            const SettingsHeading('DƏSTƏK'),
            SettingsRow('Yardım və nəticələr', onTap: _help),
            if (deps.extrasRepository != null)
              SettingsRow('Dəstək və suallar (FAQ)',
                  onTap: () => openSettings(context, const SupportScreen())),
            SettingsRow('Rəy paylaş',
                onTap: () => openSettings(context, const _FeedbackScreen())),
            const SizedBox(height: 16),
            TactileButton(
                label: 'Hesabdan çıx',
                variant: TactileButtonVariant.neutral,
                height: 44,
                foregroundColor: logoutInk,
                onPressed:
                    _isLoggingOut ? null : () => _confirmLogout(context)),
            const SizedBox(height: 6),
            for (final item in const [
              ('TERMS', 'İstifadə qaydaları'),
              ('PRIVACY', 'Məxfilik siyasəti'),
              ('LICENSE', 'Lisenziyalar')
            ])
              TextButton(
                  style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.zero,
                      foregroundColor: actionInk,
                      textStyle: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(
                              fontWeight: FontWeight.w500, letterSpacing: .5)),
                  onPressed: () => _legal(item.$1, item.$2),
                  child: Text(item.$2)),
            if (kDebugMode || deps.rewardDemoBuilder != null)
              TactileButton(
                  label: 'Mükafat demosu',
                  variant: TactileButtonVariant.neutral,
                  onPressed: () => Navigator.of(context, rootNavigator: true)
                      .push(MaterialPageRoute<void>(
                          builder: deps.rewardDemoBuilder ??
                              (_) => const RewardDemo()))),
          ]);
        });
  }

  void _legal(String type, String title) {
    if (type == 'LICENSE') {
      openSettings(context, const LicensesScreen());
    } else {
      showLegalDocumentSheet(
        context,
        type: type,
        title: title,
        extras: AppScope.of(context).extrasRepository,
      );
    }
  }
}

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  List<Map<String, dynamic>> _faqs = const [];
  List<Map<String, dynamic>> _tickets = const [];
  bool _loading = true;
  bool _sending = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final extras = AppScope.of(context).extrasRepository;
    if (extras == null) return;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        extras.fetchFaqs(),
        extras.fetchSupportMessages(),
      ]);
      if (!mounted) return;
      setState(() {
        _faqs = results[0];
        _tickets = results[1];
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _loadError = 'Məlumatlar yüklənmədi. İnterneti yoxla.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final extras = AppScope.of(context).extrasRepository;
    final body = _message.text.trim();
    if (extras == null || body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await extras.sendSupportMessage(
        subject: _subject.text.trim(),
        message: body,
      );
      _subject.clear();
      _message.clear();
      if (!mounted) return;
      showIziNotice(context, 'Müraciətin dəstək komandasına göndərildi.');
      await _load();
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Müraciət göndərilmədi.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SettingsPage(title: 'Dəstək və suallar', children: [
      const SettingsHeading('TEZ-TEZ VERİLƏN SUALLAR', first: true),
      if (_loading)
        const IziFaqSkeleton()
      else if (_loadError != null)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_loadError!, style: text.bodyMedium),
            const SizedBox(height: 8),
            TactileButton(
              label: 'Yenidən cəhd et',
              isExpanded: false,
              height: 48,
              onPressed: _load,
            ),
          ],
        )
      else if (_faqs.isEmpty)
        Text('Hazırda dərc olunmuş FAQ yoxdur.', style: text.bodyMedium)
      else
        for (final faq in _faqs)
          ExpansionTile(
            title: Text(faq['question']?.toString() ?? ''),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            children: [Text(faq['answer']?.toString() ?? '')],
          ),
      const SettingsHeading('YENİ MÜRACİƏT'),
      TextField(
        controller: _subject,
        decoration: InputDecoration(
          hintText: 'Mövzu (istəyə bağlı)',
          filled: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _message,
        minLines: 4,
        maxLines: 8,
        maxLength: 2000,
        decoration: InputDecoration(
          hintText: 'Sualını və ya problemi yaz',
          filled: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      const SizedBox(height: 12),
      ValueListenableBuilder(
        valueListenable: _message,
        builder: (_, value, __) => TactileButton(
          label: 'Göndər',
          height: 48,
          onPressed: (_sending || value.text.trim().isEmpty) ? null : _send,
        ),
      ),
      if (_tickets.isNotEmpty) ...[
        const SettingsHeading('ƏVVƏLKİ MÜRACİƏTLƏR'),
        for (final ticket in _tickets)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(ticket['subject']?.toString().isNotEmpty == true
                ? ticket['subject'].toString()
                : 'Dəstək müraciəti'),
            subtitle: Text(
              '${ticket['message'] ?? ''}'
              '${ticket['answer'] != null ? '\nCavab: ${ticket['answer']}' : ''}',
            ),
            trailing: Text(ticket['status']?.toString() ?? ''),
          ),
      ],
    ]);
  }
}

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  Map<String, dynamic>? _plan;
  List<Map<String, dynamic>> _payments = const [];
  bool _loading = true;
  bool _canceling = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final extras = AppScope.of(context).extrasRepository;
    if (extras == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object?>([
        extras.fetchSubscription(),
        extras.fetchPayments(),
      ]);
      if (!mounted) return;
      setState(() {
        _plan = results[0] as Map<String, dynamic>?;
        _payments = results[1] as List<Map<String, dynamic>>;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Plan yüklənmədi. Yenidən cəhd et.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    final extras = AppScope.of(context).extrasRepository;
    if (extras == null || _canceling) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Abunəliyi ləğv et'),
        content: const Text(
          'Abunəlik cari dövrün sonunadək aktiv qalacaq. Davam edilsin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Xeyr'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ləğv et'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _canceling = true);
    try {
      final result = await extras.cancelSubscription();
      if (!mounted) return;
      if (result?['requiresStoreAction'] == true) {
        await showSubscriptionNotice(
          context,
          'Mağaza abunəliyi avtomatik ləğv edilmir. Onu mağazanın abunəliklər bölməsindən ləğv et.',
          result?['manageUrl']?.toString(),
        );
      } else if (result?['canceled'] == true) {
        showIziNotice(context, 'Abunəlik ləğv edildi.');
      } else {
        showIziNotice(context, 'Abunəlik statusu yeniləndi.');
      }
      await _load();
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Abunəliyi ləğv etmək alınmadı.');
    } finally {
      if (mounted) setState(() => _canceling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tier = _plan?['tier']?.toString() ?? 'FREE';
    final status = _plan?['status']?.toString();
    final accessUntil = _plan?['accessUntil']?.toString();
    final manageUrl = _plan?['manageUrl']?.toString();
    final canCancel = tier != 'FREE' &&
        status != 'CANCELED' &&
        status != 'CANCELLED' &&
        status != 'EXPIRED';

    return SettingsPage(title: 'Hazırkı planım', children: [
      if (_loading)
        const IziFaqSkeleton()
      else if (_error != null) ...[
        Text(_error!, style: text.bodyMedium),
        const SizedBox(height: 12),
        TactileButton(
          label: 'Yenidən cəhd et',
          height: 48,
          onPressed: _load,
        ),
      ] else ...[
        const SettingsHeading('ABUNƏLİK', first: true),
        Text(
          'Plan: ${tier == "FREE" ? "Pulsuz" : tier}',
          style: text.titleMedium,
        ),
        if (status != null && status.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Status: $status', style: text.bodyMedium),
        ],
        if (accessUntil != null && accessUntil.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Etibarlıdır: $accessUntil', style: text.bodySmall),
        ],
        if (manageUrl != null && manageUrl.isNotEmpty) ...[
          const SizedBox(height: 12),
          TactileButton(
            label: 'Mağazada idarə et',
            variant: TactileButtonVariant.neutral,
            height: 46,
            onPressed: () => showSubscriptionNotice(
              context,
              'Abunəliyini mağazanın abunəliklər bölməsindən idarə edə bilərsən.',
              manageUrl,
            ),
          ),
        ],
        if (canCancel) ...[
          const SizedBox(height: 10),
          TactileButton(
            label: 'Abunəliyi ləğv et',
            variant: TactileButtonVariant.neutral,
            height: 46,
            onPressed: _canceling ? null : _cancel,
          ),
        ],
        if (_payments.isNotEmpty) ...[
          const SettingsHeading('ÖDƏNİŞ TARİXÇƏSİ'),
          for (final payment in _payments)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(payment['productCode']?.toString() ?? 'Ödəniş'),
              subtitle: Text(
                '${payment['status'] ?? ''} · ${payment['purchasedAt'] ?? ''}',
              ),
              trailing: Text(
                '${payment['amount'] ?? ''} ${payment['currency'] ?? ''}'.trim(),
              ),
            ),
        ],
      ],
    ]);
  }
}

class _FeedbackScreen extends StatefulWidget {
  const _FeedbackScreen();
  @override
  State<_FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<_FeedbackScreen> {
  final _message = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _sendToSupport() async {
    final extras = AppScope.of(context).extrasRepository;
    final body = _message.text.trim();
    if (extras == null || body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await extras.sendSupportMessage(subject: 'Tətbiq rəyi', message: body);
      _message.clear();
      if (mounted) {
        showIziNotice(context, 'Rəyin dəstək komandasına göndərildi.');
      }
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Rəy göndərilmədi.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _share() async {
    await showIziShare(context,
        heading: 'Rəy paylaş',
        title: 'HazırOl haqqında rəy',
        detail: _message.text.trim(),
        subject: 'HazırOl haqqında rəy',
        message: _message.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final hasExtras = AppScope.of(context).extrasRepository != null;
    return SettingsPage(title: 'Rəy paylaş', children: [
      const SizedBox(height: 24),
      Text('HazırOl-da nəyi yaxşılaşdıra bilərik?',
          style: settingsLabel(context)),
      const SizedBox(height: 12),
      TextField(
          controller: _message,
          minLines: 5,
          maxLines: 10,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
              hintText: 'Rəyini yaz',
              filled: true,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14)))),
      const SizedBox(height: 16),
      ValueListenableBuilder(
          valueListenable: _message,
          builder: (_, value, __) {
            final empty = value.text.trim().isEmpty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasExtras) ...[
                  TactileButton(
                      label: 'Dəstəyə göndər',
                      onPressed: (empty || _sending) ? null : _sendToSupport),
                  const SizedBox(height: 10),
                ],
                TactileButton(
                    label: 'Paylaş',
                    variant: hasExtras
                        ? TactileButtonVariant.neutral
                        : TactileButtonVariant.primary,
                    onPressed: empty ? null : _share),
              ],
            );
          }),
    ]);
  }
}
