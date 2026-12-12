import 'package:flutter/material.dart';
import 'package:flutter_locales/flutter_locales.dart';

import '../utils/color.dart';

/// Presentation data from the current catalogue card. Playback, prices and
/// permissions must always come from the detail request after navigation.
class CatalogueDetailPreview extends StatelessWidget {
  const CatalogueDetailPreview({
    super.key,
    required this.title,
    this.description = '',
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BackButton(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    description,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

/// The existing plan message, displayed as a compact note beneath Watch.
class CataloguePremiumNote extends StatelessWidget {
  const CataloguePremiumNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorPrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Wrap(
            spacing: 8,
            runSpacing: 3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                Locales.string(context, 'primetag'),
                style: const TextStyle(
                  color: colorPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                Locales.string(context, 'primetagdesc'),
                style: const TextStyle(color: descTextColor, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
