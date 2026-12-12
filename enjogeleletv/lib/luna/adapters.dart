import 'package:enjogerere/model/sectionlistmodel.dart';
import 'package:enjogerere/utils/constant.dart';

SectionListModel lunaLayout(Map<String, dynamic> body) {
  if (body['schema_version'] != 1 || body['shelves'] is! List ||
      (body['shelves'] as List).length > 100) throw const FormatException('Invalid Luna layout');
  return SectionListModel.fromJson({
    'status': 200, 'current_page': body['current_page'], 'more_page': body['more_page'],
    'result': [for (final s in body['shelves'] as List)
      if (s is Map && s['id'] is int && s['items'] is List)
        {'id': s['id'], 'title': s['name'], 'screen_layout': s['screen_layout'],
          // Mixed movie/show shelves route by the card's own video_type.
          'video_type': Constant.continueWatchType, 'type_id': 0,
          'no_of_content': 0, 'data': [for (final item in s['items'] as List)
            if (item is Map) <String, dynamic>{...Map<String, dynamic>.from(item),
              'sub_video_type': item['sub_video_type'] ?? item['video_type']}]}],
  });
}
