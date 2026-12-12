import 'package:flutter/material.dart';
import '../model/sectionlistmodel.dart' as list;
import 'content_section_widget.dart';

/// Uses real server recommendations and the shared poster/cache path.
class AISectionWidget extends StatelessWidget {
  final list.Result section;
  final Function(list.Datum datum, int index)? onItemTap;
  final VoidCallback? onViewAllTap;
  const AISectionWidget({super.key, required this.section,
    this.onItemTap, this.onViewAllTap});

  @override
  Widget build(BuildContext context) {
    final items = section.data ?? <list.Datum>[];
    if (items.isEmpty) return const SizedBox.shrink();
    final title = section.title?.trim() ?? '';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 4, 12, 12),
        child: Row(children: [
          Expanded(child: HomeShelfTitle(title.isEmpty ? 'Recommended' : title)),
          if (section.viewAll == 1 && onViewAllTap != null)
            TextButton(onPressed: onViewAllTap, child: const Text('See all')),
        ])),
      ContentSectionWidget(items: items, layout: ContentCardLayout.portrait,
        posterFirst: true, showVjBadge: false, sectionTitle: title,
        onItemTap: (item, index) => onItemTap?.call(item, index)),
    ]);
  }
}
