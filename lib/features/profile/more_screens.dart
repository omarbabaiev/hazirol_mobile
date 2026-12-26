import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:hazirol_mobile/core/design_system/widgets/izi_exit_dialog.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/mock/local_progress_repository.dart';
import 'package:hazirol_mobile/features/auth/widgets/legal_document_sheet.dart';
import 'package:hazirol_mobile/features/shop/shop_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'settings/settings_widgets.dart';
import 'settings/learning_settings.dart';
import 'settings/profile_settings.dart';
import 'settings/notification_settings.dart';
import 'settings/course_settings.dart';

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
                    final box = ctx.findRenderObject() as RenderBox;
                    try {
                      await Share.share(
                          'İzi · Nəticə ilə bağlı kömək lazımdır. Son saxlanmış nəticə · ${last ?? "tapılmadı"}.',
                          sharePositionOrigin:
                              box.localToGlobal(Offset.zero) & box.size);
                    } catch (_) {
                      if (ctx.mounted) showIziNotice(ctx, 'Paylaşım açılmadı.');
                    }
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
    return ListenableBuilder(
        listenable: auth.changes,
        builder: (ctx, _) {
          final user = auth.currentUser;
          if (user == null) return const SizedBox.shrink();
          return SettingsPage(title: 'Ayarlar', close: true, children: [
            const SettingsHeading('HESAB', first: true),
            SettingsRow('Parametrlər',
                onTap: () => openSettings(context, const LearningSettings())),
            SettingsRow('Profil',
                onTap: () =>
                    openSettings(context, ProfileSettings(user: user))),
            SettingsRow('Bildirişlər',
                onTap: () =>
                    openSettings(context, const NotificationSettings())),
            SettingsRow('Kurslar',
                onTap: () => openSettings(context, const CourseSettings())),
            SettingsRow('Gündəlik hədəf',
                onTap: () => openSettings(context, const GoalSettings())),
            SettingsRow('Məxfilik',
                onTap: () => _legal('PRIVACY', 'Məxfilik siyasəti')),
            const SettingsHeading('ABUNƏLİK'),
            SettingsRow('İzi Plus',
                onTap: () => openSettings(context, const ShopScreen())),
            TactileButton(
                label: 'Üstünlüklərə bax',
                variant: TactileButtonVariant.neutral,
                foregroundColor: actionInk,
                height: 44,
                onPressed: () => showPlusDetails(context)),
            const SettingsHeading('DƏSTƏK'),
            SettingsRow('Yardım və nəticələr', onTap: _help),
            if (deps.extrasRepository != null)
              SettingsRow('Dəstək və suallar (FAQ)',
                  onTap: () => openSettings(context, const _SupportScreen())),
            SettingsRow('Rəy paylaş',
                onTap: () => openSettings(context, const _FeedbackScreen())),
            const SizedBox(height: 16),
            TactileButton(
                label: 'Hesabdan çıx',
                variant: TactileButtonVariant.neutral,
                height: 44,
                foregroundColor: actionInk,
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
            if (kDebugMode && deps.rewardDemoBuilder != null)
              TactileButton(
                  label: 'Mükafat demosu',
                  variant: TactileButtonVariant.neutral,
                  onPressed: () => Navigator.of(context, rootNavigator: true)
                      .push(MaterialPageRoute<void>(
                          builder: deps.rewardDemoBuilder!))),
          ]);
        });
  }

  void _legal(String type, String title) {
    if (type == 'LICENSE') {
      showLicensePage(context: context, applicationName: 'İzi');
    } else {
      showLegalDocumentSheet(context, type: type, title: title);
    }
  }
}

class _SupportScreen extends StatefulWidget {
  const _SupportScreen();

  @override
  State<_SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<_SupportScreen> {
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
        const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        )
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

class _FeedbackScreen extends StatefulWidget {
  const _FeedbackScreen();
  @override
  State<_FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<_FeedbackScreen> {
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    final box = context.findRenderObject() as RenderBox;
    FocusScope.of(context).unfocus();
    try {
      await Share.share(_message.text.trim(),
          subject: 'İzi haqqında rəy',
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Paylaşım açılmadı.');
    }
  }

  @override
  Widget build(BuildContext context) =>
      SettingsPage(title: 'Rəy paylaş', children: [
        const SizedBox(height: 24),
        Text('İzi-də nəyi yaxşılaşdıra bilərik?',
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
            builder: (_, value, __) => TactileButton(
                label: 'Paylaş',
                onPressed: value.text.trim().isEmpty ? null : _share)),
      ]);
}
