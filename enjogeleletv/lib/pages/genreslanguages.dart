import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/pages/tvvideosbyid.dart';
import 'package:enjogerere/provider/genreslanguagesprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/shimmer/shimmerutils.dart';
import 'package:enjogerere/utils/color.dart';

import 'package:enjogerere/utils/dimens.dart';

import 'package:enjogerere/widget/mynetworkimg.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:sidebarx/sidebarx.dart';

class GenresLanguages extends StatefulWidget {
  final SidebarXController controller;
  const GenresLanguages({super.key, required this.controller});

  @override
  State<GenresLanguages> createState() => _GenresLanguagesState();
}

class _GenresLanguagesState extends State<GenresLanguages> {
  final FocusNode _tabFocusNode = FocusNode();
  final FocusNode _gridFocusNode = FocusNode();

  final ScrollController _scrollController = ScrollController();

  //static const double itemWidth = 220;
  static const double itemHeight = 130;
  static const double spacing = 12;

  @override
  void initState() {
    super.initState();
    final p = context.read<GenresLanguagesProvider>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.wait([
        p.getChannellist(),
        p.getLanguagelist(),
        p.getGenreslist(),
      ]);
    });
  }

  @override
  void dispose() {
    _gridFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToIndex(int index, int perRow) {
    if (!mounted) return;
    if (!_scrollController.hasClients) return;
    if (index < 0) return;

    final row = index ~/ perRow;
    final offset = row * (itemHeight + spacing);

    final maxOffset = _scrollController.position.maxScrollExtent;

    _scrollController.animateTo(
      offset.clamp(0.0, maxOffset),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBgColor,
      body: SafeArea(
        child: Consumer<GenresLanguagesProvider>(
          builder: (context, p, _) {
            const int tabChannel = -1; // LEFT
            // const int TAB_LANGUAGE = -2; // MIDDLE
            const int tabGenre = -3; // RIGHT

            final homeProvider =
                Provider.of<HomeProvider>(context, listen: false);

            if (homeProvider.isSidebarExpanded == 1 &&
                ModalRoute.of(context)?.isCurrent != false) {
              _tabFocusNode.requestFocus();
            } else {
              _tabFocusNode.unfocus();
            }
            return Focus(
              focusNode: _tabFocusNode,
              autofocus: true,
              onFocusChange: (f) {
                p.setPageFocus(f);
              },
              onKeyEvent: (node, event) {
                if (ModalRoute.of(context)?.isCurrent == false)
                  return KeyEventResult.ignored;
                if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey))
                  return KeyEventResult.handled;

                if (!tvRemotePress(event)) return KeyEventResult.ignored;

                const perRow = 6;
                final total = p.totalItems;

                int next = p.focusedIndex;

                // ⬅ LEFT
                if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                  if (next >= 0) {
                    // GRID → TAB (first column)
                    if (next % perRow == 0) {
                      // next = -p.selectedTab;
                      homeProvider.setSidebarExpanded(0);
                      _tabFocusNode.unfocus();
                    } else {
                      next--;
                    }
                  } else {
                    // TAB LEFT (Genres → Languages → Channels)
                    if (next < tabChannel) {
                      next++; // -3 → -2 → -1
                    } else {
                      homeProvider.setSidebarExpanded(0);
                      _tabFocusNode.unfocus();
                    }
                  }
                }

// ➡ RIGHT
                else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                  if (next < 0) {
                    // TAB RIGHT (Channels → Languages → Genres)
                    if (next > tabGenre) {
                      next--; // -1 → -2 → -3
                    }
                  } else {
                    // GRID RIGHT
                    if (next + 1 < total && (next + 1) % perRow != 0) {
                      next++;
                    }
                  }
                }

                // 🔼 UP
                else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                  if (next >= 0) {
                    // first row → tab
                    if (next < perRow) {
                      p.setFocusedIndex(-p.selectedTab);
                      return KeyEventResult.handled;
                    }
                    next -= perRow;
                  }
                }

                // 🔽 DOWN  ⭐ TAB → GRID ONLY
                else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                  if (next < 0) {
                    // TAB → GRID
                    p.moveFocusToGrid();

                    final gridIndex = p.focusedIndex;

                    if (gridIndex >= 0 && !p.loading) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        _scrollToIndex(gridIndex, perRow);
                      });
                    }

                    return KeyEventResult.handled;
                  }
                  // GRID DOWN
                  else if (next + perRow < total) {
                    next += perRow;
                  }
                }

                // ▶ SELECT
                else if (event.logicalKey == LogicalKeyboardKey.enter ||
                    event.logicalKey == LogicalKeyboardKey.select) {
                  if (next < 0) {
                    p.moveToTab(-next);
                  } else {
                    _openDetail(p, next);
                  }
                  return KeyEventResult.handled;
                }

                // APPLY FOCUS CHANGE
                if (next != p.focusedIndex &&
                    (next < 0 || (next >= 0 && next < total))) {
                  p.setFocusedIndex(next);

                  if (next >= 0) {
                    p.rememberGridIndex(next);

                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _scrollToIndex(next, perRow);
                    });
                  }
                }

                return KeyEventResult.handled;
              },
              child: _buildUI(p),
            );
          },
        ),
      ),
    );
  }

  Widget _buildUI(GenresLanguagesProvider p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),

        /// 🔥 TABS
        Row(
          children: [
            const SizedBox(width: 20),
            _tabItem("Channels", 1, p),
            const SizedBox(width: 20),
            _tabItem("Languages", 2, p),
            const SizedBox(width: 20),
            _tabItem("Genres", 3, p),
          ],
        ),

        const SizedBox(height: 12),

        /// 🔢 COUNT
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            _countText(p),
            style: TextStyle(
              color: white.withValues(alpha: 0.8),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        const SizedBox(height: 12),

        /// 🔲 GRID
        Expanded(
          child: p.loading
              ? ShimmerUtils.responsiveGrid(
                  context,
                  Dimens.heightSquare,
                  Dimens.widthSquare,
                  2,
                  20,
                )
              : _buildGrid(p),
        ),
      ],
    );
  }

  String _countText(GenresLanguagesProvider p) {
    if (p.selectedTab == 1) {
      return "Top Channels (${p.channelModel.result?.length ?? 0})";
    } else if (p.selectedTab == 2) {
      return "Top Languages (${p.langaugeModel.result?.length ?? 0})";
    } else {
      return "Top Genres (${p.genresModel.result?.length ?? 0})";
    }
  }

  Widget _tabItem(String title, int tabIndex, GenresLanguagesProvider p) {
    final bool focused = p.focusedIndex == -tabIndex;
    final bool selected = p.selectedTab == tabIndex;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
      decoration: BoxDecoration(
        color: focused
            ? white
            : selected
                ? const Color.fromARGB(115, 107, 107, 107)
                : black,
        borderRadius: BorderRadius.zero,
      ),
      child: Text(
        title,
        style: TextStyle(
          color: focused ? black : white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ---------------- TABS ----------------

  Widget _buildGrid(GenresLanguagesProvider p) {
    const perRow = 6;

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      controller: _scrollController,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: perRow,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: p.selectedTab == 1
            ? (Dimens.heightPort) / (Dimens.widthPort - 30)
            : Dimens.widthSquare / Dimens.heightSquare,
      ),
      itemCount: p.totalItems,
      itemBuilder: (_, index) {
        final focused = p.focusedIndex == index;

        return AnimatedScale(
          scale: focused ? 1.08 : 1,
          duration: const Duration(milliseconds: 120),
          child: p.selectedTab == 1
              ? Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.zero,
                    border: focused ? Border.all(color: white, width: 2) : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.zero,
                    child: MyNetworkImage(
                      imageUrl: p.getImage(index),
                      fit: BoxFit.fill,
                      imgWidth: Dimens.widthPort,
                      imgHeight: Dimens.heightPort,
                      shape: BoxShape.rectangle,
                    ),
                  ),
                )
              : Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: focused ? Border.all(color: white, width: 2) : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.zero,
                    child: MyNetworkImage(
                      imageUrl: p.getImage(index),
                      fit: BoxFit.fill,
                      shape: BoxShape.circle,
                      imgWidth: Dimens.widthLangGen,
                      imgHeight: Dimens.heightLangGen,
                    ),
                  ),
                ),
        );
      },
    );
  }

  // ---------------- OPEN DETAIL ----------------

  void _openDetail(GenresLanguagesProvider p, int index) {
    final homeProvider = Provider.of<HomeProvider>(context, listen: false);
    _gridFocusNode.unfocus();
    _tabFocusNode.unfocus();
    homeProvider.setSidebarExpanded(4);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TVVideosByID(
          p.getId(index),
          0,
          p.getName(index),
          p.getId(index),
          p.selectedTab == 1
              ? "ByChannel"
              : p.selectedTab == 2
                  ? "ByLanguage"
                  : "ByCategory",
          controller: widget.controller,
        ),
      ),
    );
  }
}
