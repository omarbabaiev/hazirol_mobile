import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'package:hazirol_mobile/data/mock/mock_auth_repository.dart';
import 'package:hazirol_mobile/data/models/user_session.dart';
import 'package:hazirol_mobile/features/auth/forgot_password_screen.dart';
import 'package:share_plus/share_plus.dart';
import '../avatar/avatar_editor.dart';
import '../avatar/avatar_style.dart';
import '../avatar/member_avatar.dart';
import '../profile_invite.dart';
import 'settings_widgets.dart';
import 'password_settings.dart';
import 'phone_settings.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class ProfileSettings extends StatefulWidget {
  const ProfileSettings({super.key, required this.user});
  final UserProfile user;
  @override
  State<ProfileSettings> createState() => _ProfileSettingsState();
}

class _ProfileSettingsState extends State<ProfileSettings> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _surname = TextEditingController(text: widget.user.surname);
  late final _username = TextEditingController(
      text: publicHandle(widget.user).replaceFirst('@', ''));
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _surname.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _save(UserProfile user) async {
    if (_busy || !_form.currentState!.validate()) return;
    final auth = AppScope.of(context).authRepository;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await auth.updateProfile(
          name: _name.text.trim(),
          surname: _surname.text.trim(),
          username: _username.text.trim().isEmpty
              ? user.username
              : _username.text.trim());
      if (mounted && auth.currentUser?.id == user.id) {
        showIziNotice(context, 'Profil yadda saxlanıldı.');
      }
    } on ApiException catch (e) {
      if (mounted) {
        showIziNotice(context,
            e.status == 409 ? 'Bu istifadəçi adı artıq seçilib.' : e.message);
      }
    } catch (_) {
      if (mounted) {
        showIziNotice(context, 'Profil yadda saxlanmadı. Yenidən cəhd et.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export(UserProfile user) async {
    final deps = AppScope.of(context);
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              scrollable: true,
              title: const Text('Profil xülasəsini paylaşmaq istəyirsən?'),
              content: const Text(
                  'JSON faylına adın, e-poçtun, profil məlumatların, cihazdakı test xülasələrin və almaz balansın daxildir. Yalnız etibar etdiyin şəxslərlə paylaş.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Ləğv et')),
                TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Davam et')),
              ],
            ));
    if (confirmed != true ||
        !mounted ||
        deps.authRepository.currentUser?.id != user.id) {
      return;
    }
    final box = context.findRenderObject() as RenderBox;
    final data = {
      'profile': user.toJson(),
      'quizzes': [
        for (final quiz in deps.progressRepository.allQuizProgress)
          quiz.toJson()
      ],
      'diamonds': deps.rewards.state.balance,
    };
    try {
      final bytes =
          utf8.encode(const JsonEncoder.withIndent('  ').convert(data));
      await Share.shareXFiles(
          [XFile.fromData(bytes, mimeType: 'application/json')],
          fileNameOverrides: const ['hazirol-profile.json'],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size);
    } catch (_) {
      if (mounted) {
        showIziNotice(context, 'Profil xülasəsini ixrac etmək alınmadı.');
      }
    }
  }

  Future<void> _deleteApi(ApiAuthRepository auth, UserProfile user) async {
    if (_busy) return;
    final confirmed = await confirmRemoval(context,
        title: 'Hesabını silmək istəyirsən?',
        message:
            'Hesabın, bütün proqresin, balansın, izləmələrin və profil şəklin daimi silinəcək. Bu əməliyyatı geri qaytarmaq olmur. Aktiv abunəliyin varsa, o davam edəcək. Abunəliyi aldığın mağazada ayrıca ləğv et.',
        action: 'Hesabı sil');
    if (confirmed != true || !mounted || auth.currentUser?.id != user.id) {
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await auth.deleteAccount();
      if (!mounted || result.deleted) return;
      showIziNotice(context,
          'Server hesabın silinməsini təsdiqləmədi. Hesabın vəziyyətini yoxla.');
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Hesabın silinməsi tamamlanmadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(MockAuthRepository auth, UserProfile user) async {
    if (_busy) return;
    final confirmed = await confirmRemoval(context,
        title: 'Yerli hesabı silmək istəyirsən?',
        message:
            'Bu cihazdakı hesabın, dərs nəticələrin və mükafatların silinəcək. Bu əməliyyatı geri qaytarmaq olmur.',
        action: 'Hesabı sil');
    if (confirmed != true || !mounted || auth.currentUser?.id != user.id) {
      return;
    }
    setState(() => _busy = true);
    try {
      await auth.deleteLocalAccount(user.accountKey);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Hesabın silinməsi tamamlanmadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, TextEditingController controller,
      {bool optional = false, bool handle = false}) {
    final p = context.palette;
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: p.borderStrong, width: 2));
    return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(label, style: settingsLabel(context)),
          const SizedBox(height: 5),
          Semantics(
              label: label,
              child: TextFormField(
                controller: controller,
                enabled: !_busy,
                autocorrect: false,
                textCapitalization:
                    handle ? TextCapitalization.none : TextCapitalization.words,
                textInputAction:
                    handle ? TextInputAction.done : TextInputAction.next,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(fontSize: AppFontSize.lg),
                decoration: InputDecoration(
                    filled: true,
                    fillColor: p.surface,
                    enabledBorder: border,
                    border: border,
                    focusedBorder: border.copyWith(
                        borderSide: BorderSide(
                            color: settingsControl(context), width: 2)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    errorMaxLines: 3,
                    hintText: handle ? 'İstifadəçi adı seç' : null,
                    hintStyle: TextStyle(color: p.muted)),
                validator: (raw) {
                  final value = raw!.trim();
                  if (optional && value.isEmpty) return null;
                  if (handle && RegExp(r'[^a-zA-Z0-9._]').hasMatch(value)) {
                    return 'Yalnız latın hərfləri, rəqəm, nöqtə və alt xətt işlət.';
                  }
                  final min = handle ? 3 : 1;
                  final max = handle ? 30 : 60;
                  if (value.length < min || value.length > max) {
                    return '$min–$max simvol yaz.';
                  }
                  return null;
                },
              )),
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final auth = deps.authRepository;
    final p = context.palette;
    final actionInk = settingsActionInk(context);
    return ListenableBuilder(
        listenable: auth.changes,
        builder: (_, __) {
          final user = auth.currentUser;
          if (user == null || user.id != widget.user.id) {
            return const SizedBox.shrink();
          }
          final handle = publicHandle(user).replaceFirst('@', '');
          final avatar = deps.avatars.read(user.id);
          void editAvatar() {
            Navigator.push<bool>(
                context,
                MaterialPageRoute(
                    fullscreenDialog: true,
                    builder: (_) => AvatarEditor(
                        initial: avatar,
                        xp: user.xpPoints,
                        save: (style) => deps.avatars.save(user.id, style))));
          }

          final fields = Listenable.merge([_name, _surname, _username]);
          bool changed() =>
              _name.text.trim() != user.name ||
              _surname.text.trim() != user.surname ||
              _username.text.trim() != handle;

          return SettingsPage(
              title: 'Profil',
              action: ListenableBuilder(
                  listenable: fields,
                  builder: (_, __) => changed()
                      ? IconButton(
                          tooltip: 'Yadda saxla',
                          icon: Icon(Icons.check_rounded, color: actionInk),
                          onPressed: _busy ? null : () => _save(user))
                      : const SizedBox.shrink()),
              children: [
                const SizedBox(height: 22),
                Center(
                    child: InkWell(
                        onTap: _busy ? null : editAvatar,
                        customBorder: const CircleBorder(),
                        child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: settingsControl(context), width: 2)),
                            child: MemberAvatar(
                                userId: user.id,
                                initials: user.fullName.characters.first,
                                fallbackColor: avatar.color(Feature.backdrop),
                                size: 84,
                                photoFileId: user.profilePhotoFileId,
                                isCurrentUser: true)))),
                TextButton(
                    onPressed: _busy ? null : editAvatar,
                    child: Text('AVATARI DƏYİŞ',
                        style: TextStyle(
                            color: actionInk,
                            fontWeight: FontWeight.w500,
                            letterSpacing: .7))),
                const SizedBox(height: 12),
                Form(
                    key: _form,
                    child: Column(children: [
                      _field('Ad', _name),
                      _field('Soyad', _surname, optional: true),
                      _field('İstifadəçi adı', _username,
                          handle: true, optional: handle.isEmpty),
                    ])),
                if (user.email.isNotEmpty) ...[
                  Text('E-poçt', style: settingsLabel(context)),
                  const SizedBox(height: 5),
                  Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                      decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: p.borderStrong, width: 2)),
                      child: Row(children: [
                        Expanded(
                            child: SelectableText(user.email,
                                style: Theme.of(context).textTheme.bodyLarge)),
                        Icon(Icons.lock_outline_rounded,
                            size: 18, color: p.muted)
                      ])),
                ],
                if (auth is ApiAuthRepository &&
                    user.provider != AuthProviderType.guest) ...[
                  SettingsRow(
                      auth.hasLocalPassword
                          ? 'Şifrəni dəyiş'
                          : 'Şifrə təyin et',
                      onTap: () => openSettings(context,
                          PasswordSettings(auth: auth, userId: user.id))),
                  if (user.email.isNotEmpty)
                    SettingsRow('Şifrəni bərpa et',
                        onTap: () => openSettings(
                            context, const ForgotPasswordScreen())),
                ],
                if (AppScope.of(context).socialRepository case final social?)
                  SettingsRow('Telefon nömrəsi',
                      onTap: () =>
                          openSettings(context, PhoneSettings(social: social))),
                const SizedBox(height: 14),
                if (auth is ApiAuthRepository && !auth.syncPostLoginWithServer)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text('Profil dəyişiklikləri bu cihazda saxlanır.',
                          style: TextStyle(color: p.muted))),
                ListenableBuilder(
                    listenable: fields,
                    builder: (_, __) {
                      if (!changed()) return const SizedBox.shrink();
                      return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TactileButton(
                              label: 'Yadda saxla',
                              onPressed: _busy ? null : () => _save(user)));
                    }),
                TactileButton(
                    label: 'Profil xülasəsini ixrac et',
                    variant: TactileButtonVariant.neutral,
                    foregroundColor: actionInk,
                    height: 44,
                    onPressed: _busy ? null : () => _export(user)),
                if (auth is ApiAuthRepository &&
                    auth.syncPostLoginWithServer) ...[
                  const SizedBox(height: 10),
                  TactileButton(
                      label: 'Hesabı sil',
                      variant: TactileButtonVariant.neutral,
                      foregroundColor: p.brightness == Brightness.dark
                          ? const Color(0xFFFF6969)
                          : const Color(0xFFC62828),
                      height: 44,
                      onPressed: _busy ? null : () => _deleteApi(auth, user)),
                ],
                if (auth is MockAuthRepository) ...[
                  const SizedBox(height: 10),
                  TactileButton(
                      label: 'Yerli hesabı sil',
                      variant: TactileButtonVariant.neutral,
                      foregroundColor: p.brightness == Brightness.dark
                          ? const Color(0xFFFF6969)
                          : const Color(0xFFC62828),
                      height: 44,
                      onPressed: _busy ? null : () => _delete(auth, user)),
                ]
              ]);
        });
  }
}
