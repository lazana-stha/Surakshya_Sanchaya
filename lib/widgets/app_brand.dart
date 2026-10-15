import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/app_strings.dart';

/// The app header brand: the existing SVG logo followed by the app name.
///
/// The logo sits on a light chip so its dark artwork stays clear against the
/// green app bar. The original SVG artwork is used unchanged.
class AppBrand extends StatelessWidget {
  const AppBrand({super.key});

  static const String logoAsset = 'assets/logo/surakshya_logo.svg';

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: SvgPicture.asset(
            logoAsset,
            width: 36,
            height: 24,
            placeholderBuilder: (_) => const SizedBox(width: 36, height: 24),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            s.appTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
