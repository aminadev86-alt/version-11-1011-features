/// One badge per focused card. Specific scopes replace broader rules entirely.
class TvTagRule {
  final bool enabled;
  final String source,label,anchor;
  final double insetX,insetY,fontSize;
  const TvTagRule({this.enabled=false,this.source='rating',this.label='',this.anchor='topRight',this.insetX=10,this.insetY=10,this.fontSize=11});
  static void validateAll(dynamic rules){
    if(rules==null)return;
    if(rules is! Map||rules.length>400)throw const FormatException('Invalid tag rules');
    for(final e in rules.entries){
      if(e.key is! String||!RegExp(r'^(default|screen\.[a-z_]+|section\.[0-9]+|content\.(movie|series|episode)\.[0-9]+)$').hasMatch(e.key)||e.value is! Map)throw const FormatException('Invalid tag scope');
      final r=e.value as Map;
      if(r.keys.any((k)=>!{'enabled','source','label','anchor','inset_x','inset_y','font_size'}.contains(k)))throw const FormatException('Invalid tag field');
      if(r['enabled']!=null&&r['enabled'] is! bool)throw const FormatException('Invalid tag visibility');
      if(r['source']!=null&&!{'none','custom','rating','quality','language'}.contains(r['source']))throw const FormatException('Invalid tag source');
      if(r['label']!=null&&(r['label'] is! String||(r['label'] as String).length>40))throw const FormatException('Invalid tag label');
      if(r['anchor']!=null&&!{'topLeft','topRight','bottomLeft','bottomRight'}.contains(r['anchor']))throw const FormatException('Invalid tag anchor');
      for(final k in ['inset_x','inset_y','font_size']){final n=r[k];if(n!=null&&(n is! num||!n.isFinite||n<(k=='font_size'?9:6)||n>(k=='font_size'?18:48)))throw const FormatException('Invalid tag spacing');}
    }
  }
  static TvTagRule resolve(dynamic rules,{required String screen,String? section,String? content}){
    Map r=const {};
    if(rules is Map){for(final key in ['default','screen.$screen',if(section!=null)'section.$section',if(content!=null)'content.$content']){if(rules[key] is Map)r=rules[key] as Map;}}
    return TvTagRule(enabled:r['enabled'] as bool? ?? false,source:r['source'] as String? ?? 'rating',label:r['label'] as String? ?? '',anchor:r['anchor'] as String? ?? 'topRight',insetX:(r['inset_x'] as num?)?.toDouble() ?? 10,insetY:(r['inset_y'] as num?)?.toDouble() ?? 10,fontSize:(r['font_size'] as num?)?.toDouble() ?? 11);
  }
}
