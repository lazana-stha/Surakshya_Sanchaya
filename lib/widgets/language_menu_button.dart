import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/locale_controller.dart';

/// A small globe menu that lets the user switch between Nepali and English.
class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final current = LocaleController.instance.languageCode;

    return PopupMenuButton<String>(
      tooltip: s.languageTooltip,
      icon: const Icon(Icons.language_rounded),
      onSelected: LocaleController.instance.setLanguage,
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'ne',
          child: Row(
            children: [
              Icon(
                current == 'ne' ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 18,
                color: current == 'ne' ? Theme.of(context).colorScheme.primary : null,
              ),
              const SizedBox(width: 10),
              Text(s.languageNepali),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'en',
          child: Row(
            children: [
              Icon(
                current == 'en' ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 18,
                color: current == 'en' ? Theme.of(context).colorScheme.primary : null,
              ),
              const SizedBox(width: 10),
              Text(s.languageEnglish),
            ],
          ),
        ),
      ],
    );
  }
}
