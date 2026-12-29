part of 'diamond_sheet.dart';

const _promoErrors = {
  'ALREADY_USED': 'Bu promo kodu artıq istifadə etmisən.',
  'NOT_FOUND': 'Belə promo kod tapılmadı. Yazılışını yoxla.',
  'INACTIVE': 'Bu promo kod aktiv deyil.',
  'NOT_STARTED': 'Bu promo kodun istifadə müddəti hələ başlamayıb.',
  'EXPIRED': 'Bu promo kodun vaxtı bitib.',
  'LIMIT_REACHED': 'Bu promo kodun istifadə limiti dolub.',
  'NEW_USERS_ONLY': 'Bu kod yalnız yeni istifadəçilər üçündür.',
  'FIRST_PURCHASE_ONLY': 'Bu kod yalnız ilk alış üçün keçərlidir.',
  'OWN_CODE': 'Öz dəvət kodunu istifadə edə bilməzsən.',
  'ALREADY_REFERRED': 'Artıq başqa dəvət kodundan istifadə etmisən.',
  'NOT_APPLICABLE': 'Bu kod seçilmiş məhsula uyğun deyil.',
  'WALLET_LIMIT':
      'Almaz balansının limiti dolub. Bir neçə almaz xərclədikdən sonra yenidən yoxla.',
};

String _promoError(Object error) {
  if (error is ApiException) {
    if (error.isConnectionError) {
      return 'İnternet bağlantını yoxla və yenidən cəhd et.';
    }
    if (error.isRateLimited) return 'Bir az gözlə və yenidən cəhd et.';
    if (error.isUnauthorized) return 'Hesabına yenidən daxil ol.';
  }
  final reason = (error is ApiException
          ? '${error.code} ${error.message}'
          : error.toString())
      .toUpperCase();
  for (final entry in _promoErrors.entries) {
    if (reason.contains(entry.key)) return entry.value;
  }
  return 'Sorğunu tamamlamaq olmadı. Bir az sonra yenidən cəhd et.';
}

int _promoAmount(Object? value) => int.tryParse('$value') ?? 0;

String? _benefit(Map<String, dynamic> data) {
  final diamonds = _promoAmount(data['rewardDiamonds']);
  final days = _promoAmount(data['trialDays']);
  final discount = _promoAmount(data['discountPct']);
  if (diamonds > 0) return '+$diamonds almaz';
  if (days > 0) return '$days gün pulsuz Tam Plan';
  if (discount > 0) return 'Uyğun alışa $discount% endirim';
  return null;
}

class _PromoSheet extends StatefulWidget {
  const _PromoSheet({required this.deps, required this.account});
  final AppDependencies deps;
  final String? account;
  @override
  State<_PromoSheet> createState() => _PromoSheetState();
}

class _PromoSheetState extends State<_PromoSheet> {
  final focus = FocusNode();
  final input = TextEditingController();
  Timer? timer;
  String code = '';
  int revision = 0;
  bool checking = false, redeeming = false;
  String? error, preview, success;
  bool balancePending = false;
  bool get sameAccount =>
      mounted &&
      widget.deps.authRepository.currentUser?.accountKey == widget.account;
  @override
  void dispose() {
    timer?.cancel();
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  void _edit(String value) {
    timer?.cancel();
    revision++;
    setState(() {
      code = value.trim();
      checking = false;
      error = preview = null;
    });
    if (code.isNotEmpty) {
      timer = Timer(const Duration(milliseconds: 550), _check);
    }
  }

  Future<void> _check() async {
    timer?.cancel();
    if (!sameAccount ||
        code.isEmpty ||
        checking ||
        redeeming ||
        preview != null) {
      return;
    }
    final current = revision;
    setState(() {
      checking = true;
      error = null;
    });
    try {
      // Quotes are product-specific. A subscription code may not apply to diamonds.
      final api = widget.deps.extrasRepository!;
      Map<String, dynamic>? quote;
      for (final product in [
        'DIAMONDS_50',
        'FULL_YEARLY',
        'FULL_MONTHLY',
        'GENERAL_MOCK_PACK_3'
      ]) {
        quote = await api.quotePromoCode(code, product);
        if (!sameAccount || current != revision) return;
        if (quote?['valid'] == true ||
            quote?['rejection'] != 'NOT_APPLICABLE') {
          break;
        }
      }
      if (quote?['valid'] != true) {
        error = _promoError(quote?['rejection'] ?? 'invalid');
      } else {
        preview = _benefit(quote!) ?? 'Hədiyyəni açmaq üçün kodu təsdiqlə.';
        focus.unfocus();
      }
    } catch (e) {
      if (current == revision) error = _promoError(e);
    } finally {
      if (mounted && current == revision) setState(() => checking = false);
    }
  }

  Future<void> _redeem() async {
    if (!sameAccount || redeeming || preview == null || success != null) return;
    final wallet = widget.deps.rewards;
    final before = wallet.state.balance;
    setState(() => redeeming = true);
    try {
      final result = await widget.deps.extrasRepository!.redeemPromoCode(code);
      if (!mounted || !sameAccount) return;
      if (result == null ||
          (result['status'] == null &&
              result['type'] == null &&
              _benefit(result) == null) ||
          result['success'] == false ||
          result['rejection'] != null ||
          result['valid'] == false ||
          _promoErrors.containsKey(result['status'])) {
        throw ApiException(
            message:
                '${result?['rejection']} ${result?['status']} ${result?['message']} ${result?['code']}');
      }
      // A failed balance refresh must never trigger a second redemption.
      try {
        await wallet.refreshDiamonds();
      } catch (_) {}
      if (!mounted || !sameAccount) return;
      if (result['type'] == 'FREE_TRIAL' ||
          _promoAmount(result['trialDays']) > 0) {
        final energy = widget.deps.energy;
        if (energy is ApiEnergyController) {
          try {
            await energy.refreshRemote(force: true);
          } catch (_) {}
        }
      }
      if (!mounted || !sameAccount) return;
      final delta = wallet.state.balance - before;
      final reward = _promoAmount(result['rewardDiamonds']);
      if (delta > 0 &&
          (reward == delta ||
              (reward == 0 && result['type'] == 'COIN_BONUS'))) {
        Navigator.pop(context, delta);
        return;
      }
      if (reward > 0 || result['type'] == 'COIN_BONUS') {
        balancePending = true;
        success =
            'Almazlar hələ balansda görünmür. Bir az sonra balansını yoxla.';
        return;
      }
      success = _benefit(result) ?? 'Kod aktivləşdi!';
      AppHaptics.reward();
      Sfx.xpGain.play();
    } catch (e) {
      error = _promoError(e);
      preview = null;
    } finally {
      if (mounted) setState(() => redeeming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return PopScope(
      canPop: !redeeming,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: LayoutBuilder(builder: (context, space) {
              final compact = space.maxHeight < 360 ||
                  (keyboard > 0 &&
                      MediaQuery.textScalerOf(context).scale(17) > 22);
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    0, compact ? 0 : 4, 0, compact ? 10 : 20),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ShopHeader('Promo kod', enabled: !redeeming),
                      Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(height: compact ? 6 : 14),
                                if (success != null)
                                  _result(context)
                                else ...[
                                  if (!compact) ...[
                                    ShopBanner(
                                      title: preview == null
                                          ? 'Hədiyyəni görmək üçün promo kodunu yaz.'
                                          : 'Kod tapıldı!',
                                      celebrating: preview != null,
                                      prize: preview == null
                                          ? const AppSvgIcon(
                                              AppIconAssets.iziGoalChest,
                                              size: 64)
                                          : null,
                                      detail: preview == null
                                          ? null
                                          : Semantics(
                                              liveRegion: true,
                                              child: Text(preview!,
                                                  style: text.listTitle
                                                      .copyWith(
                                                          color: _white))),
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                  _field(context),
                                  if (error != null ||
                                      (compact && preview != null)) ...[
                                    const SizedBox(height: 10),
                                    Semantics(
                                        liveRegion: true,
                                        child: Text(error ?? preview!,
                                            style: text.bodyMedium?.copyWith(
                                                color: error != null
                                                    ? const Color(0xffff8181)
                                                    : p.success))),
                                  ],
                                  SizedBox(height: compact ? 12 : 18),
                                  if (redeeming)
                                    const _PendingAction()
                                  else if (preview != null)
                                    _Action(
                                        label: 'Təsdiqlə',
                                        gold: true,
                                        onTap: _redeem)
                                  else
                                    TactileButton(
                                      label: checking
                                          ? 'Kod yoxlanılır…'
                                          : error == null
                                              ? 'Yoxla'
                                              : 'Yenidən yoxla',
                                      icon: checking
                                          ? null
                                          : PhosphorIconsBold.magnifyingGlass,
                                      onPressed: checking || code.isEmpty
                                          ? null
                                          : _check,
                                    ),
                                ],
                              ])),
                    ]),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _field(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final accent = error != null
        ? p.error
        : preview != null
            ? p.success
            : _accent(p);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: accent, width: 2),
    );
    return TextField(
      key: const ValueKey('promoCode'),
      controller: input,
      autofocus: true,
      focusNode: focus,
      enabled: !redeeming,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.search,
      cursorColor: accent,
      style: text.listTitle.copyWith(letterSpacing: 1.2),
      onChanged: _edit,
      onSubmitted: (_) => _check(),
      decoration: InputDecoration(
        hintText: 'Kodu daxil et',
        hintStyle: text.titleMedium?.copyWith(color: p.muted),
        filled: true,
        fillColor: p.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        prefixIcon: Icon(
            preview != null
                ? PhosphorIconsFill.checkCircle
                : PhosphorIconsBold.ticket,
            color: accent),
        suffixIcon: input.text.isEmpty || redeeming
            ? null
            : IconButton(
                tooltip: 'Kodu sil',
                icon: Icon(PhosphorIconsFill.xCircle, color: p.muted),
                onPressed: () {
                  input.clear();
                  _edit('');
                  focus.requestFocus();
                },
              ),
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: border,
      ),
    );
  }

  Widget _result(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(children: [
      RewardEntrance(
        child: ShopBanner(
          celebrating: !balancePending,
          title:
              balancePending ? 'Kod qəbul olundu' : 'Promo kod tətbiq olundu!',
          prize: balancePending
              ? const Icon(PhosphorIconsFill.clock, size: 48, color: _white)
              : null,
        ),
      ),
      const SizedBox(height: 18),
      Semantics(
        liveRegion: true,
        child: Text(success!,
            textAlign: TextAlign.center,
            style: balancePending
                ? text.bodyLarge
                : text.headlineSmall?.copyWith(
                    color: context.palette.success,
                    fontWeight: FontWeight.w600)),
      ),
      const SizedBox(height: 22),
      _Action(
          label: 'Davam et', gold: true, onTap: () => Navigator.pop(context)),
    ]);
  }
}
