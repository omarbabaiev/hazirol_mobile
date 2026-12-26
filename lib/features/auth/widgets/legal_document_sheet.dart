import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/app/app_scope.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/network/api_constants.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/core/network/json_read.dart';
import 'package:hazirol_mobile/data/api/api_auth_repository.dart';

/// Shows Hazır Ol's Terms of Use (`TERMS`) or Privacy Policy (`PRIVACY`) in a
/// modal bottom sheet, loading published content from the API when connected.
Future<void> showLegalDocumentSheet(
  BuildContext context, {
  required String type,
  required String title,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _LegalDocumentSheet(type: type, title: title),
  );
}

class _LegalDocumentSheet extends StatefulWidget {
  const _LegalDocumentSheet({
    required this.type,
    required this.title,
  });

  final String type;
  final String title;

  @override
  State<_LegalDocumentSheet> createState() => _LegalDocumentSheetState();
}

class _LegalDocumentSheetState extends State<_LegalDocumentSheet> {
  bool _loading = true;
  String? _error;
  String? _resolvedTitle;
  String? _content;
  bool _loadedOnce = false;
  bool _summary = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedOnce) return;
    _loadedOnce = true;
    _load();
  }

  Future<void> _load() async {
    _summary = false;
    final auth = AppScope.of(context).authRepository;
    if (auth is! ApiAuthRepository) {
      setState(() {
        _loading = false;
        _resolvedTitle = widget.title;
        _summary = true;
        _content = _fallbackSummary(widget.type);
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final json = await auth.client.get(ApiConstants.legal(widget.type));
      if (!mounted) return;
      final fetchedTitle = jStr(json?['title'])?.trim();
      final fetchedContent = jStr(json?['content'])?.trim();
      setState(() {
        _loading = false;
        _resolvedTitle = (fetchedTitle == null || fetchedTitle.isEmpty)
            ? widget.title
            : fetchedTitle;
        _summary = fetchedContent == null || fetchedContent.isEmpty;
        _content = (fetchedContent == null || fetchedContent.isEmpty)
            ? _fallbackSummary(widget.type)
            : _stripMarkup(fetchedContent);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 404) {
        setState(() {
          _loading = false;
          _resolvedTitle = widget.title;
          _summary = true;
          _content = _fallbackSummary(widget.type);
        });
      } else {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Sənəd yüklənmədi. İnternet bağlantısını yoxla.';
      });
    }
  }

  static String _fallbackSummary(String type) {
    return switch (type) {
      'PRIVACY' =>
        'Hesaba daxil olmaq üçün qeydiyyat məlumatların emal edilir. Məşq nəticələrin bu cihazda saxlanır.',
      _ =>
        'Hazır Ol platformasından istifadə edərkən imtahan hazırlığı materiallarından şəxsi tədris məqsədləri üçün istifadə etməyə və hesab təhlükəsizliyini qorumağa razılıq verirsən.',
    };
  }

  static String _stripMarkup(String raw) {
    return raw
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(
          RegExp(r'</(p|div|h[1-6]|li)>', caseSensitive: false),
          '\n\n',
        )
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.62,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: palette.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  const IziCloseButton(),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      _resolvedTitle ?? widget.title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: _loading
                    ? const IziTextBlockSkeleton()
                    : _error != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: palette.muted),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                TextButton(
                                  onPressed: _load,
                                  child: const Text('Yenidən cəhd et'),
                                ),
                              ],
                            ),
                          )
                        : SingleChildScrollView(
                            controller: scrollController,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_summary) ...[
                                    const Text(
                                        'Qısa xülasə · Tam sənəd yüklənmədi'),
                                    TextButton(
                                        onPressed: _load,
                                        child: const Text(
                                            'Tam sənədi yenidən yüklə'))
                                  ],
                                  SelectableText(
                                    _content ?? '',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(height: 1.55),
                                  )
                                ]),
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}
