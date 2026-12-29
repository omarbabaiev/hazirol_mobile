import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class IziTabTitle extends StatelessWidget {
  const IziTabTitle(this.title, {super.key, this.scaleDown = false});

  final String title;
  final bool scaleDown;

  @override
  Widget build(BuildContext context) {
    final label =
        Text(title, style: Theme.of(context).textTheme.headlineMedium);
    return Semantics(
      header: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            MediaQuery.sizeOf(context).height < 530 ? 4 : AppSpacing.lg,
            AppSpacing.xl,
            4),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: scaleDown
              ? FittedBox(fit: BoxFit.scaleDown, child: label)
              : label,
        ),
      ),
    );
  }
}
