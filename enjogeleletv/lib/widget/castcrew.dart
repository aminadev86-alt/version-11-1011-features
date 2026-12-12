import 'package:enjogerere/model/contentdetailmodel.dart';
import 'package:enjogerere/pages/tvvideosbyid.dart';
import 'package:enjogerere/widget/focusbase.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:flutter/material.dart';
import 'package:sidebarx/sidebarx.dart';

class CastCrew extends StatefulWidget {
  final int videoId;
  final int subVideoType;
  final int videoType;
  final int typeId;
  final int id;
  final SidebarXController controller;
  final List<Cast>? castList;
  const CastCrew(
      {required this.castList,
      required this.videoId,
      required this.subVideoType,
      required this.videoType,
      required this.typeId,
      required this.id,
      required this.controller,
      super.key});

  @override
  State<CastCrew> createState() => _CastCrewState();
}

class _CastCrewState extends State<CastCrew> {
  late ScrollController _scrollController;
  int _focusedIndex = -1;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _focusedIndex = -1;
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToFocusedItem(int index) {
    if (!_scrollController.hasClients) return;

    const double itemWidth = 144.0;
    const double spacing = 28.0;
    const double totalItemWidth = itemWidth + spacing;

    final double screenWidth = MediaQuery.of(context).size.width;
    final double targetCenter = (index * totalItemWidth) + (itemWidth / 2);

    final double targetOffset = targetCenter - (screenWidth / 2);

    final double maxOffset = _scrollController.position.maxScrollExtent;

    final double clampedOffset = targetOffset.clamp(0.0, maxOffset);

    final double currentOffset = _scrollController.offset;

    /// ✅ Do nothing if already close to center (prevents micro-jumps)
    if ((currentOffset - clampedOffset).abs() < 30) return;

    _scrollController.animateTo(
      clampedOffset,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic, // 🎯 smoother than easeOut
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        _buildCAndCLayout(),
      ],
    );
  }

  Widget _buildCAndCLayout() {
    final castList = widget.castList;

    if (castList == null || castList.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 264,
      child: ListView.separated(
        controller: _scrollController,
        cacheExtent: 100,
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: false,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        itemCount: castList.length,
        separatorBuilder: (_, __) => const SizedBox(width: 28),
        itemBuilder: (context, index) {
          final cast = castList[index];
          final isFocused = _focusedIndex == index;

          return FocusBase(
            focusColor: Colors.transparent,
            onFocus: (focused) {
              if (focused) {
                setState(() {
                  _focusedIndex = index;
                });

                Future.delayed(const Duration(milliseconds: 60), () {
                  if (mounted) {
                    _scrollToFocusedItem(index);
                  }
                });
              } else {
                setState(() {
                  _focusedIndex = -1;
                });
              }
            },
            onPressed: () {
              debugPrint("Cast clicked => ${cast.name}");
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) {
                    return TVVideosByID(
                      cast.id ?? 0,
                      widget.typeId,
                      cast.name ?? "",
                      cast.id ?? 0,
                      "ByCast",
                      controller: widget.controller,
                    );
                  },
                ),
              );
            },
            child: AnimatedScale(
              scale: isFocused ? 1.05 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  /// 🔵 Circular Image
                  Container(
                    width: 144,
                    height: 192,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isFocused
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.3),
                        width: isFocused ? 3 : 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: MyNetworkImage(
                        imageUrl: cast.image ?? "",
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  /// 👤 Name (Focused Highlight)
                  SizedBox(
                    width: 144,
                    child: Text(
                      cast.name ?? "",
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isFocused ? Colors.white : Colors.white70,
                        fontSize: 14,
                        fontWeight:
                            isFocused ? FontWeight.w700 : FontWeight.w500,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
