import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_close_button.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_feedback.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'package:hazirol_mobile/core/network/api_exception.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/profile/avatar/member_avatar.dart';
import 'package:hazirol_mobile/features/profile/public_profile_screen.dart';

const _quickCheers = <String>[
  'Əla nəticə! 🔥',
  'Davam et! 💪',
  'Təbriklər! 🎉',
  'Afərin! 👏',
  'Möhtəşəm! 💯',
];

final _urlRegex = RegExp(r'(https?://|www\.)', caseSensitive: false);

Future<int?> showPostCommentsSheet(
  BuildContext context, {
  required ApiSocialRepository social,
  required String postId,
  required int initialCount,
}) {
  return showModalBottomSheet<int>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CommentsSheet(
      social: social,
      postId: postId,
      initialCount: initialCount,
    ),
  );
}

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({
    required this.social,
    required this.postId,
    required this.initialCount,
  });

  final ApiSocialRepository social;
  final String postId;
  final int initialCount;

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  static const _pageSize = 20;
  static const _maxLength = 140;
  static const _counterThreshold = 100;

  final _input = TextEditingController();
  final _comments = <SocialComment>[];
  late int _count = widget.initialCount;
  int _page = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  bool _sending = false;
  String? _error;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _input.addListener(_onInputChanged);
    _load();
  }

  @override
  void dispose() {
    _input
      ..removeListener(_onInputChanged)
      ..dispose();
    super.dispose();
  }

  void _onInputChanged() {
    if (!mounted) return;
    final hasValidation = _validationError != null;
    if (hasValidation || _input.text.length >= _counterThreshold - 1) {
      setState(() {
        if (hasValidation) _validationError = null;
      });
    }
  }

  Future<void> _load({bool append = false}) async {
    if (append && (_loadingMore || !_hasMore)) return;
    setState(() {
      if (append) {
        _loadingMore = true;
      } else {
        _loading = _comments.isEmpty;
        _error = null;
      }
    });
    final page = append ? _page : 0;
    try {
      final fetched = await widget.social.getComments(
        widget.postId,
        page: page,
        size: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        if (!append) _comments.clear();
        final existing = {for (final c in _comments) c.id};
        for (final c in fetched) {
          if (existing.add(c.id)) _comments.add(c);
        }
        _page = page + 1;
        _hasMore = fetched.length >= _pageSize;
        if (_comments.length > _count) _count = _comments.length;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Şərhlər yüklənmədi.');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  String? _validate(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 'Şərh boş ola bilməz.';
    if (text.length > _maxLength) {
      return 'Şərh maksimum $_maxLength simvol ola bilər.';
    }
    if (_urlRegex.hasMatch(text)) {
      return 'Şərhdə link (URL) paylaşmaq olmaz.';
    }
    return null;
  }

  Future<void> _send([String? overrideText]) async {
    if (_sending) return;
    final raw = overrideText ?? _input.text;
    final issue = _validate(raw);
    if (issue != null) {
      setState(() => _validationError = issue);
      return;
    }
    final text = raw.trim();
    setState(() {
      _sending = true;
      _validationError = null;
    });
    try {
      final created = await widget.social.addComment(widget.postId, text);
      if (!mounted) return;
      if (overrideText == null) _input.clear();
      setState(() {
        _comments.add(created);
        _count++;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final isMutualOnly = e.status == 403 &&
          (e.code == 'MUTUAL_FRIENDS_ONLY' ||
              e.message.toUpperCase().contains('MUTUAL_FRIENDS_ONLY'));
      final msg = isMutualOnly
          ? 'Şərh yazmaq üçün qarşılıqlı izləşməlisiniz.'
          : e.message;
      showIziNotice(context, msg);
      if (isMutualOnly) {
        setState(() => _validationError = msg);
      }
    } catch (_) {
      if (mounted) showIziNotice(context, 'Şərh göndərilmədi.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(SocialComment comment) async {
    try {
      await widget.social.deleteComment(widget.postId, comment.id);
      if (!mounted) return;
      setState(() {
        _comments.removeWhere((c) => c.id == comment.id);
        _count = (_count - 1).clamp(0, 1 << 30);
      });
    } on ApiException catch (e) {
      if (mounted) showIziNotice(context, e.message);
    } catch (_) {
      if (mounted) showIziNotice(context, 'Şərh silinmədi.');
    }
  }

  void _openProfile(SocialPerson person) {
    if (person.userId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(
          social: widget.social,
          initial: person,
        ),
      ),
    );
  }

  String _timeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'İndi';
    if (diff.inMinutes < 60) return '${diff.inMinutes} dəq';
    if (diff.inHours < 24) return '${diff.inHours} saat';
    return '${diff.inDays} gün';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final length = _input.text.length;
    final showCounter = length >= _counterThreshold;
    final remaining = _maxLength - length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_count);
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          decoration: BoxDecoration(
            color: p.canvas,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: p.border, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
                child: Row(
                  children: [
                    IziCloseButton(
                      tooltip: 'Bağla',
                      onPressed: () => Navigator.of(context).pop(_count),
                    ),
                    Expanded(
                      child: Text(
                        'Şərhlər ($_count)',
                        textAlign: TextAlign.center,
                        style: theme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Divider(height: 1.5, thickness: 1.5, color: p.border),
              Flexible(
                child: _loading
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: IziListSkeleton(rows: 3),
                      )
                    : _error != null && _comments.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!, textAlign: TextAlign.center),
                                TextButton(
                                  onPressed: _load,
                                  child: const Text('Yenidən cəhd et'),
                                ),
                              ],
                            ),
                          )
                        : _comments.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(28),
                                child: Text(
                                  'Hələ şərh yoxdur. İlk təbriki sən yaz!',
                                  textAlign: TextAlign.center,
                                  style: theme.bodyMedium
                                      ?.copyWith(color: p.muted),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                itemCount: _comments.length + (_hasMore ? 1 : 0),
                                itemBuilder: (context, i) {
                                  if (i >= _comments.length) {
                                    return TextButton(
                                      onPressed: _loadingMore
                                          ? null
                                          : () => _load(append: true),
                                      child: Text(_loadingMore
                                          ? 'Yüklənir...'
                                          : 'Daha çox şərh'),
                                    );
                                  }
                                  final c = _comments[i];
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        InkWell(
                                          customBorder: const CircleBorder(),
                                          onTap: c.author.userId.isEmpty
                                              ? null
                                              : () => _openProfile(c.author),
                                          child: MemberAvatar(
                                            userId: c.author.userId,
                                            initials: c.author.initials,
                                            fallbackColor: p.surfaceElevated,
                                            fallbackTextColor: p.ink,
                                            avatar: c.author.avatar,
                                            photoFileId: c.author.photoFileId,
                                            size: 36,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: p.surface,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: p.border,
                                                width: 1.2,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: InkWell(
                                                        onTap: c.author.userId
                                                                .isEmpty
                                                            ? null
                                                            : () =>
                                                                _openProfile(
                                                                    c.author),
                                                        child: Text(
                                                          c.author.displayName,
                                                          style: theme
                                                              .labelLarge
                                                              ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      _timeAgo(c.createdAt),
                                                      style: theme.bodySmall
                                                          ?.copyWith(
                                                        color: p.muted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  c.text,
                                                  style: theme.bodyMedium,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (c.canDelete)
                                          IconButton(
                                            tooltip: 'Şərhi sil',
                                            iconSize: 18,
                                            icon: Icon(
                                              Icons.delete_outline_rounded,
                                              color: p.muted,
                                            ),
                                            onPressed: () => _delete(c),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
              ),
              Divider(height: 1.5, thickness: 1.5, color: p.border),
              SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
                      child: Row(
                        children: [
                          for (final chip in _quickCheers) ...[
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Material(
                                color: p.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(color: p.border, width: 1.5),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: _sending ? null : () => _send(chip),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      chip,
                                      style: theme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _input,
                                  maxLength: _maxLength,
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => _send(),
                                  decoration: InputDecoration(
                                    hintText: 'Təbrik və ya şərh yaz...',
                                    counterText: '',
                                    isDense: true,
                                    filled: true,
                                    fillColor: p.surface,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      borderSide: BorderSide(
                                        color: p.border,
                                        width: 1.5,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      borderSide: BorderSide(
                                        color: _validationError != null
                                            ? AppColors.error
                                            : p.border,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                tooltip: 'Göndər',
                                onPressed: _sending ? null : () => _send(),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.info,
                                  foregroundColor: Colors.white,
                                ),
                                icon: _sending
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.send_rounded, size: 20),
                              ),
                            ],
                          ),
                          if (_validationError != null || showCounter)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                              child: Row(
                                children: [
                                  if (_validationError != null)
                                    Expanded(
                                      child: Text(
                                        _validationError!,
                                        style: theme.bodySmall?.copyWith(
                                          color: AppColors.error,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    )
                                  else
                                    const Spacer(),
                                  if (showCounter)
                                    Text(
                                      '$remaining simvol qalıb',
                                      style: theme.bodySmall?.copyWith(
                                        color: remaining <= 10
                                            ? AppColors.error
                                            : p.muted,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
