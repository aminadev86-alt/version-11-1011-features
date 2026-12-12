/// Presentation only. Never use this value as a playback or catalogue key.
class ContentTitleIdentity {
  final String title;
  final String? part, vj;
  const ContentTitleIdentity(this.title, this.part, this.vj);
  factory ContentTitleIdentity.parse(String raw, {Object? explicitPart}) {
    var title=raw.trim();
    final vjMatch=RegExp(r'\s*(?:[–—-]\s*|\(\s*|\s+)VJ\s+([^()]+?)\s*\)?$',caseSensitive:false).firstMatch(title);
    final vj=vjMatch?.group(1)?.trim();
    if(vjMatch!=null)title=title.substring(0,vjMatch.start).trim();
    String? part;
    final supplied=explicitPart?.toString().trim().toUpperCase();
    if(supplied!=null&&RegExp(r'^(?:[1-9][0-9]?|[AB])$').hasMatch(supplied))part=supplied;
    final marked=RegExp(r'\s+(?:[-–—]\s*)?(?:part|pt\.?)[\s.]+([1-9][0-9]?|[AB])$',caseSensitive:false).firstMatch(title);
    // Bare numbers are ambiguous (Rocky 2, Alpha 1). Only the owner-confirmed
    // split family or explicit part metadata may authorize stripping them.
    final bare=RegExp(r'\s+([1-9][0-9]?|[AB])$',caseSensitive:false).firstMatch(title);
    if(marked!=null){part??=marked.group(1)!.toUpperCase();title=title.substring(0,marked.start).trim();}
    else if(bare!=null && (part==bare.group(1)!.toUpperCase() || RegExp(r'^Guest from the Future$',caseSensitive:false).hasMatch(title.substring(0,bare.start).trim()))){
      part??=bare.group(1)!.toUpperCase();title=title.substring(0,bare.start).trim();
    }
    return ContentTitleIdentity(title.isEmpty?raw.trim():title,part,vj);
  }
}
