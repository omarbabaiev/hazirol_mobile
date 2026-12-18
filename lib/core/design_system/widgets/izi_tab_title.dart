import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

class IziTabTitle extends StatelessWidget {
  const IziTabTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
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
          child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
        ),
      ),
    );
  }
}
