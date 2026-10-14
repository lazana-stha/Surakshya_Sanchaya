import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/locale_controller.dart';

/// A small globe menu that lets the user switch between Nepali and English.
class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return PopupMenuButton<String>(
      tooltip: s.languageTooltip,
      icon: const Icon(Icons.language),
      onSelected: LocaleController.instance.setLanguage,
      itemBuilder: (context) => [
        CheckedPopupMenuItem<String>(
          value: 'ne',
          checked: LocaleController.instance.languageCode == 'ne',
          child: Text(s.languageNepali),
        ),
        CheckedPopupMenuItem<String>(
          value: 'en',
          checked: LocaleController.instance.languageCode == 'en',
          child: Text(s.languageEnglish),
        ),
      ],
    );
  }
}
