/// TV selection memory uses content IDs so pagination/reordering cannot silently
/// move the viewer to a different title. Missing IDs fall back to a safe index.
class TvBrowseMemory {
  final Map<String, ({Object? id, int index})> _positions = {};

  void remember(String shelf, List<Object?> ids, int index) {
    if (index < 0 || index >= ids.length) return;
    _positions[shelf] = (id: ids[index], index: index);
  }

  int restore(String shelf, List<Object?> ids) {
    if (ids.isEmpty) return -1;
    final saved = _positions[shelf];
    if (saved == null) return 0;
    final byId = saved.id == null ? -1 : ids.indexOf(saved.id);
    return byId >= 0 ? byId : saved.index.clamp(0, ids.length - 1);
  }

  void clear() => _positions.clear();
}

/// Content cards in mixed movie/show rows route by their own type; collection
/// rows retain their category/language/channel navigation.
int tvBrowseVideoType(int? shelfType, int? cardType) =>
    const {1, 2, 101, 103}.contains(shelfType)
        ? cardType ?? (shelfType == 103 ? 1 : shelfType ?? 0)
        : shelfType ?? cardType ?? 0;
