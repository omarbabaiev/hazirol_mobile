import 'package:flutter/material.dart';
import 'package:hazirol_mobile/core/design_system/app_palette.dart';
import 'package:hazirol_mobile/core/design_system/app_theme.dart';

TextStyle profileHeading(BuildContext context) => TextStyle(
    color: context.palette.muted,
    fontSize: AppFontSize.sm,
    fontWeight: FontWeight.w700,
    letterSpacing: .65,
    height: 1.25);
