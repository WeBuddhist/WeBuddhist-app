import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/widgets/error_state_widget.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/verse_sheet_widgets.dart';

typedef LikerRow = ({String name, String? avatarUrl});

/// Paged list of people who liked something, shared by the verse of the day
/// and Connect posts.
class LikersSheetView extends StatefulWidget {
  const LikersSheetView({
    super.key,
    required this.title,
    required this.likers,
    required this.isLoading,
    required this.error,
    required this.onLoadMore,
  });

  final String title;
  final List<LikerRow> likers;
  final bool isLoading;
  final String? error;

  /// Also retries after an error. Called whenever the end of the list is near,
  /// so it must do nothing once every page is loaded.
  final VoidCallback onLoadMore;

  static const double _initialSize = 0.6;
  static const double _minSize = 0.4;
  static const double _maxSize = 0.96;

  static Future<void> show(
    BuildContext context, {
    required WidgetBuilder builder,
    bool useRootNavigator = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: useRootNavigator,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: builder,
    );
  }

  @override
  State<LikersSheetView> createState() => _LikersSheetViewState();
}

class _LikersSheetViewState extends State<LikersSheetView> {
  ScrollController? _scrollController;

  @override
  void didUpdateWidget(LikersSheetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A page that does not fill the sheet leaves nothing to scroll.
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadIfNearEnd());
  }

  @override
  void dispose() {
    _scrollController?.removeListener(_loadIfNearEnd);
    super.dispose();
  }

  void _attachScrollController(ScrollController controller) {
    if (identical(_scrollController, controller)) return;
    _scrollController?.removeListener(_loadIfNearEnd);
    _scrollController = controller..addListener(_loadIfNearEnd);
  }

  void _loadIfNearEnd() {
    // After an error only "Try again" loads, not every scroll.
    if (!mounted || widget.isLoading || widget.error != null) return;
    final controller = _scrollController;
    if (controller == null || !controller.hasClients) return;
    if (controller.position.pixels >=
        controller.position.maxScrollExtent - 200) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return VerseSheetTapToDismiss(
      child: DraggableScrollableSheet(
        initialChildSize: LikersSheetView._initialSize,
        minChildSize: LikersSheetView._minSize,
        maxChildSize: LikersSheetView._maxSize,
        snap: true,
        snapSizes: const [
          LikersSheetView._minSize,
          LikersSheetView._initialSize,
          LikersSheetView._maxSize,
        ],
        snapAnimationDuration: const Duration(milliseconds: 180),
        builder: (context, scrollController) {
          _attachScrollController(scrollController);

          return VerseSheetTapShield(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: Material(
                color: Theme.of(context).scaffoldBackgroundColor,
                elevation: 12,
                shadowColor: Colors.black.withValues(alpha: 0.18),
                child: Column(
                  children: [
                    VerseSheetHeader(title: widget.title),
                    Expanded(child: _buildBody(context, scrollController)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, ScrollController scrollController) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (widget.error != null && widget.likers.isEmpty) {
      return ErrorStateWidget(error: widget.error!, onRetry: widget.onLoadMore);
    }

    // Dragging the sheet taller can also leave nothing to scroll.
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        _loadIfNearEnd();
        return false;
      },
      child: _buildList(context, scrollController, isDark),
    );
  }

  Widget _buildList(
    BuildContext context,
    ScrollController scrollController,
    bool isDark,
  ) {
    return ListView(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        16 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      children: [
        for (final liker in widget.likers)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                VerseUserAvatar(
                  name: liker.name,
                  avatarUrl: liker.avatarUrl,
                  isDark: isDark,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    liker.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color:
                          isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (widget.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (widget.error != null)
          Center(
            child: TextButton(
              onPressed: widget.onLoadMore,
              child: Text(context.l10n.tryAgain),
            ),
          )
        else if (widget.likers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              context.l10n.likes_empty,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color:
                    isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
