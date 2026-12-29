import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/tactile_button.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';
import 'settings_widgets.dart';

class PasswordSettings extends StatefulWidget {
  const PasswordSettings({super.key, required this.auth, required this.userId});
  final ApiAuthRepository auth;
  final String userId;

  @override
  State<PasswordSettings> createState() => _PasswordSettingsState();
}

class _PasswordSettingsState extends State<PasswordSettings> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  late bool _change = widget.auth.hasLocalPassword;
  bool _busy = false;
  bool _visible = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy ||
        !_form.currentState!.validate() ||
        widget.auth.currentUser?.id != widget.userId) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await widget.auth.savePassword(
          currentPassword: _change ? _current.text : null,
          newPassword: _next.text,
          confirmPassword: _repeat.text);
      if (!mounted || widget.auth.currentUser?.id != widget.userId) return;
      showIziNotice(
          context, _change ? 'Şifrə dəyişdirildi.' : 'Şifrə təyin edildi.');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Şifrəni saxlamaq alınmadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, TextEditingController controller) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: TextFormField(
          controller: controller,
          enabled: !_busy,
          obscureText: !_visible,
          enableSuggestions: false,
          autocorrect: false,
          textInputAction: controller == _repeat
              ? TextInputAction.done
              : TextInputAction.next,
          decoration: InputDecoration(
              labelText: label,
              errorMaxLines: 3,
              border: const OutlineInputBorder()),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Şifrəni yaz.';
            if (controller == _next && value.trim().length < 8) {
              return 'Ən azı 8 simvol yaz.';
            }
            if (controller == _repeat && value != _next.text) {
              return 'Şifrələr uyğun gəlmir.';
            }
            return null;
          }));

  @override
  Widget build(BuildContext context) => SettingsPage(
          title: _change ? 'Şifrəni dəyiş' : 'Şifrə təyin et',
          children: [
            if (!widget.auth.hasLocalPassword)
              SwitchListTile(
                title: const Text('Artıq şifrəm var'),
                value: _change,
                onChanged:
                    _busy ? null : (value) => setState(() => _change = value),
              ),
            Form(
                key: _form,
                child: Column(children: [
                  if (_change) _field('Cari şifrə', _current),
                  _field('Yeni şifrə', _next),
                  _field('Yeni şifrəni təkrarla', _repeat),
                  CheckboxListTile(
                      value: _visible,
                      title: const Text('Şifrələri göstər'),
                      onChanged: (value) =>
                          setState(() => _visible = value == true)),
                  TactileButton(
                      label: 'Yadda saxla', onPressed: _busy ? null : _save),
                ])),
          ]);
}
