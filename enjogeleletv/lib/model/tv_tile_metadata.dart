import 'poster_presentation.dart';
import 'content_title_identity.dart';
import 'phone_poster_decoration.dart';
import 'package:enjogerere/utils/constant.dart';

/// Optional, display-only metadata. Never used for access or playback decisions.
class TvTileMetadata {
  final String? titleLogo,titleLogoFallback,posterArtwork,quality,year,contentKind,ageRating;
  final double? rating;
  final PhonePosterTag? editorial;
  final String? vjName, part;
  final String? languageName;
  final int? matchPercent;
  final bool newMovie, fullEpisodes;
  // Authoritative server result only. Unknown remains grandfathered until
  // server-side eligibility gate is deployed, avoiding a blank legacy app.
  final bool? artworkReady;
  bool get displayEligible => artworkReady != false;
  static bool hiddenByArtworkGate(Map<String,dynamic> content) =>
      content['artwork_ready'] == false ||
      (content['tv_ui'] is Map && content['tv_ui']['artwork_ready'] == false);

  const TvTileMetadata({this.editorial,this.titleLogo,this.titleLogoFallback,this.posterArtwork,this.quality,this.year,this.rating,this.ageRating,this.contentKind, this.vjName, this.part, this.languageName, this.matchPercent, this.newMovie=false, this.fullEpisodes=false, this.artworkReady});

  /// Preserve designed logos and original posters. Missing logo art stays blank.
  factory TvTileMetadata.fromContentJson(Map<String,dynamic> content) {
    final metadata=content['tv_ui'] is Map?Map<String,dynamic>.from(content['tv_ui']):<String,dynamic>{};
    if(content['artwork_ready'] is bool)metadata['artwork_ready']=content['artwork_ready'];
    metadata['poster_badges'] = PosterPresentation.rulesFor(content) ?? metadata['poster_badges'];
    final identity=ContentTitleIdentity.parse('${content['name'] ?? ''}',explicitPart:content['part_number'] ?? content['vj_part_number'] ?? metadata['part']);
    metadata['part']=identity.part;
    if((metadata['vj_name']?.toString().trim().isEmpty ?? true))metadata['vj_name']=content['vj_tag'] ?? identity.vj;
    for(final key in ['title_logo_url','title_logo_fallback_url','poster_url']) {
      if((metadata[key]?.toString().trim().isEmpty ?? true)&&content[key] is String)metadata[key]=content[key];
    }
    // Only TMDB-sourced scores qualify. Do not substitute local user ratings.
    // Prefer confirmed WebP renditions from the catalogue; do not guess a
    // .webp sibling or transcode on constrained Android TV hardware.
    bool validWebp(dynamic value){
      if(value is! String)return false;
      final u=Uri.tryParse(value.trim());
      return u!=null&&u.scheme=='https'&&u.host.isNotEmpty&&u.userInfo.isEmpty&&
        u.path.toLowerCase().endsWith('.webp');
    }
    final webpLogo=content['title_logo_webp_url'] ?? metadata['title_logo_webp_url'];
    // Landscape rails must never prefer portrait posters merely because WebP exists.
    final webpLandscape=content['landscape_webp'] ?? metadata['landscape_webp'];
    if(validWebp(webpLogo))metadata['title_logo_url']=webpLogo;
    if(validWebp(webpLandscape))metadata['poster_url']=webpLandscape;
    final tmdb=double.tryParse('${content['tmdb_rating'] ?? content['tmdb_vote_average'] ?? metadata['tmdb_rating'] ?? ''}');
    metadata['tmdb_rating']=tmdb!=null&&tmdb.isFinite&&tmdb>0&&tmdb<=10?tmdb:null;
    metadata.remove('rating');
    metadata['age_rating']=content['age_rating'] ?? content['content_rating'] ?? content['certification'] ?? metadata['age_rating'];
    metadata.putIfAbsent('year',()=>RegExp(r'^\d{4}').stringMatch('${content['release_date'] ?? ''}'));
    final parsed=TvTileMetadata.fromJson(metadata);
    final id=int.tryParse('${content['id']}'),type=int.tryParse('${content['video_type']}');
    final subType=int.tryParse('${content['sub_video_type']}');
    final effectiveType=(type!=1&&type!=2&&(subType==1||subType==2))?subType:type;
    final kind=effectiveType==2?'series':effectiveType==3?'category':effectiveType==4?'language':effectiveType==102?'channel':const [1,5,6,7,8].contains(effectiveType)?'movie':null;
    if(id!=null&&id>0&&kind!=null) {
      final revision=content['updated_at']?.toString().trim();
      final version=revision?.isNotEmpty==true?'?v=${Uri.encodeQueryComponent(revision!)}&art=designed2':'?art=designed2';
      final canonical='${Constant.baseurl}designed-title/$kind/$id.png$version';
      if(parsed.titleLogo==null)metadata['title_logo_url']=canonical;
      else if(parsed.titleLogo!=canonical && parsed.titleLogoFallback==null)metadata['title_logo_fallback_url']=canonical;

    }
    return TvTileMetadata.fromJson(metadata);
  }

  factory TvTileMetadata.fromJson(dynamic value) {
    if (value is! Map) return const TvTileMetadata();
    String? label(dynamic raw) {
      if (raw is! String || raw.trim().isEmpty) return null;
      return raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    }

    final rawLogo = value['title_logo_url'];
    final logo = rawLogo is String ? Uri.tryParse(rawLogo.trim()) : null;
    final safeLogo = logo != null && logo.scheme == 'https' && logo.host.isNotEmpty && logo.userInfo.isEmpty && !logo.path.contains('/title-artwork/')
      ? logo.toString() : null;
    final alternate=Uri.tryParse('${value['title_logo_fallback_url'] ?? ''}');
    final safeAlternate=alternate?.scheme=='https'&&alternate!.host.isNotEmpty&&alternate.userInfo.isEmpty&&!alternate.path.contains('/title-artwork/')?alternate.toString():null;
    final rawPoster = value['poster_url'];
    final poster = rawPoster is String ? Uri.tryParse(rawPoster.trim()) : null;
    final safePoster = poster != null && poster.scheme == 'https' && poster.host.isNotEmpty && poster.userInfo.isEmpty && !poster.path.contains('/tv-poster/') ? poster.toString() : null;
    final score = value['match_percent'];
    final ratingValue=value['tmdb_rating'];
    final parsedRating=ratingValue is num?ratingValue.toDouble():double.tryParse('${ratingValue ?? ''}');
    final rawAge=label(value['age_rating'] ?? value['content_rating'] ?? value['certification']);
    final agePattern=RegExp(r'^(?:G|PG|PG-13|R|NC-17|U|UA|U/A|A|12A|18A|MA15\+|TV-Y|TV-Y7|TV-Y7-FV|TV-G|TV-PG|TV-14|TV-MA|[0-9]{1,2}\+?|U/A[0-9]{1,2}\+?)$',caseSensitive:false);
    final age=rawAge!=null&&agePattern.hasMatch(rawAge)?rawAge.toUpperCase():null;
    return TvTileMetadata(
      editorial: PhonePosterTag.fromRules(value['poster_badges']),
      titleLogo: safeLogo,
      titleLogoFallback:safeAlternate,
      posterArtwork: safePoster,
      quality: label(value['quality']),year:label(value['year']),contentKind:label(value['content_kind']),
      rating:parsedRating!=null&&parsedRating.isFinite&&parsedRating>0&&parsedRating<=10?parsedRating:null,
      ageRating:age,
      newMovie: value['new_movie'] == true && value['new_movie_verified'] == true,
      fullEpisodes: value['full_episodes'] == true && value['full_episodes_verified'] == true,
      artworkReady:value['artwork_ready'] is bool?value['artwork_ready']:null,
      vjName: label(value['vj_name']),
      part: ContentTitleIdentity.parse('',explicitPart:value['part']).part,
      languageName: label(value['language_name']),
      matchPercent:
          value['match_verified'] == true &&
              score is num &&
              score.isFinite &&
              score >= 0 &&
              score <= 100
          ? score.round()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    if (editorial != null) 'poster_badges': editorial!.toRules(),
    if(titleLogo != null) 'title_logo_url': titleLogo,
    if(titleLogoFallback!=null)'title_logo_fallback_url':titleLogoFallback,
    if(posterArtwork!=null)'poster_url':posterArtwork,
    if(contentKind!=null)'content_kind':contentKind,if(quality!=null)'quality':quality,if(year!=null)'year':year,if(rating!=null)'tmdb_rating':rating,if(ageRating!=null)'age_rating':ageRating,
    if(newMovie) ...{'new_movie':true,'new_movie_verified':true},
    if(fullEpisodes) ...{'full_episodes':true,'full_episodes_verified':true},
    if(artworkReady!=null)'artwork_ready':artworkReady,
    if (vjName != null) 'vj_name': vjName,
    if(part!=null) 'part':part,
    if (languageName != null) 'language_name': languageName,
    if (matchPercent != null) ...{
      'match_percent': matchPercent,
      'match_verified': true,
    },
  };
}
