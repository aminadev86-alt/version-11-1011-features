/// Optional catalogue facts, preserved through Home's disk cache. Unknown
/// values stay absent; display metadata never grants access to content.
class BannerMetadata {
  final double? rating;
  final String? age, year, quality;
  const BannerMetadata({this.rating, this.age, this.year, this.quality});

  factory BannerMetadata.fromJson(Map<String, dynamic> json) {
    final nested = json['tv_ui'] is Map ? json['tv_ui'] as Map : const {};
    final rating = double.tryParse(
      '${json['tmdb_rating'] ?? json['tmdb_vote_average'] ?? nested['tmdb_rating'] ?? json['avg_rating'] ?? ''}',
    );
    final age =
        '${json['age_rating'] ?? json['content_rating'] ?? json['certification'] ?? nested['age_rating'] ?? ''}'
            .trim()
            .toUpperCase();
    final validAge = RegExp(
      r'^(?:G|PG|PG-13|R|NC-17|U|UA|U/A|A|12A|18A|MA15\+|TV-Y|TV-Y7|TV-Y7-FV|TV-G|TV-PG|TV-14|TV-MA|[0-9]{1,2}\+?|U/A[0-9]{1,2}\+?)$',
    );
    final year = RegExp(r'^(?:19|20)\d{2}').stringMatch(
      '${json['release_date'] ?? json['year'] ?? nested['year'] ?? ''}',
    );
    final quality = '${json['quality'] ?? nested['quality'] ?? ''}'
        .trim()
        .toUpperCase();
    return BannerMetadata(
      rating: rating != null && rating.isFinite && rating > 0 && rating <= 10
          ? rating
          : null,
      age: validAge.hasMatch(age) ? age : null,
      year: year,
      quality:
          const {
            'SD',
            'HD',
            'FHD',
            'UHD',
            '4K',
            '720P',
            '1080P',
            '2160P',
          }.contains(quality)
          ? quality
          : null,
    );
  }
  Map<String, dynamic> toJson() => {
    if (rating != null) 'tmdb_rating': rating,
    if (age != null) 'age_rating': age,
    if (year != null) 'year': year,
    if (quality != null) 'quality': quality,
  };
  List<String> get labels => [
    if (rating != null) '★ ${rating!.toStringAsFixed(1)}',
    if (age != null) age!,
    if (year != null) year!,
    if (quality != null) quality!,
  ];
}
