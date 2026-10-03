import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/theme/app_colors.dart';
import 'package:hazirol_mobile/core/theme/app_icons.dart';
import 'package:hazirol_mobile/core/theme/app_spacing.dart';

/// Login / register chrome: mark, title, open fields, footer pinned low.
class AuthScreen extends StatelessWidget {
  const AuthScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer = const SizedBox.shrink(),
    this.leading,
    this.showLogo = false,
    this.subtitleWidget,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget footer;
  final Widget? leading;
  final bool showLogo;
  final Widget? subtitleWidget;

  static Color fieldFillOf(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkSurface : AppColors.lightSurface;
  }

  static TextStyle fieldStyle(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      color: isDark ? AppColors.darkText : AppColors.lightText,
      fontWeight: FontWeight.w500,
      fontSize: 15,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final hint =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Theme(
      data: _fieldTheme(context, hint),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isDark
              ? AppColors.homeBackgroundGradientDark
              : AppColors.homeBackgroundGradient,
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 28,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (leading != null) leading!,
                          if (showLogo) ...[
                            const _AuthMark(),
                            const SizedBox(height: 56),
                          ] else
                            const SizedBox(height: 12),
                          Text(
                            title,
                            style: textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 32,
                              height: 1.15,
                              letterSpacing: -0.6,
                              color: isDark
                                  ? AppColors.darkText
                                  : AppColors.lightText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          subtitleWidget ??
                              Text(
                                subtitle,
                                style: textTheme.bodyLarge?.copyWith(
                                  color: AppColors.textSecondary(isDark),
                                  height: 1.35,
                                ),
                              ),
                          const SizedBox(height: 28),
                          child,
                          const Spacer(),
                          const SizedBox(height: AppSpacing.lg),
                          footer,
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  ThemeData _fieldTheme(BuildContext context, Color hint) {
    const radius = BorderRadius.all(Radius.circular(16));
    const border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide.none,
    );

    return Theme.of(context).copyWith(
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldFillOf(context),
        hintStyle: TextStyle(
          color: hint,
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
        prefixIconColor: hint,
        suffixIconColor: hint,
        border: border,
        enabledBorder: border,
        focusedBorder: border,
        disabledBorder: border,
        errorBorder: border,
        focusedErrorBorder: border,
        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 18),
      ),
    );
  }
}

class _AuthMark extends StatelessWidget {
  const _AuthMark();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 2.5),
      ),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        ),
        child: const Icon(
          AppIcons.school,
          color: AppColors.primary,
          size: 26,
        ),
      ),
    );
  }
}

class AuthEmailLine extends StatelessWidget {
  const AuthEmailLine({
    super.key,
    required this.email,
    required this.rest,
  });

  final String email;
  final String rest;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Text.rich(
      TextSpan(
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary(isDark),
              height: 1.35,
            ),
        children: [
          TextSpan(
            text: email,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: ' $rest'),
        ],
      ),
    );
  }
}

class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  final String prompt;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Text.rich(
        TextSpan(
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary(isDark),
              ),
          children: [
            TextSpan(text: prompt),
            const TextSpan(text: ' '),
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: GestureDetector(
                onTap: onTap,
                child: Text(
                  action,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
