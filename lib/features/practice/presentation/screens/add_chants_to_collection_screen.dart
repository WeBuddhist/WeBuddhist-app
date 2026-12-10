import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/widgets/error_state_widget.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/practice_recitations_paginated_provider.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_load_notice.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/practice_chant_list_tile.dart';
import 'package:flutter_pecha/features/recitation/data/models/recitation_model.dart';
import 'package:flutter_pecha/features/recitation/presentation/widgets/recitation_list_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Multi-select chants screen. Returns the full selected list on confirm.
///
/// With [alreadyAdded] (text ids) it only adds: those chants show dimmed
/// and ticked and cannot be picked, the button counts the new picks
/// ("Add 3 chants"), and only the new picks are returned.
Future<List<RecitationModel>?> openAddChantsToCollectionScreen(
  BuildContext context, {
  List<RecitationModel> initiallySelected = const [],
  Set<String>? alreadyAdded,
}) {
  return Navigator.of(context).push<List<RecitationModel>>(
    MaterialPageRoute(
      settings: const RouteSettings(name: 'add-chants-to-collection'),
      builder:
          (_) => AddChantsToCollectionScreen(
            initiallySelected: initiallySelected,
            alreadyAdded: alreadyAdded,
          ),
    ),
  );
}

class AddChantsToCollectionScreen extends ConsumerStatefulWidget {
  const AddChantsToCollectionScreen({
    super.key,
    this.initiallySelected = const [],
    this.alreadyAdded,
  });

  final List<RecitationModel> initiallySelected;

  /// Chants already in the book, when the screen only adds.
  final Set<String>? alreadyAdded;

  @override
  ConsumerState<AddChantsToCollectionScreen> createState() =>
      _AddChantsToCollectionScreenState();
}

class _AddChantsToCollectionScreenState
    extends ConsumerState<AddChantsToCollectionScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  late final Map<String, RecitationModel> _selectedById;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _selectedById = {
      for (final item in widget.initiallySelected) item.textId: item,
    };
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isSearching) return;
    final languageCode = ref.read(practiceRecitationsLanguageProvider);
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref
          .read(practiceRecitationsPaginatedProvider(languageCode).notifier)
          .loadMore();
    }
  }

  bool _isAlreadyAdded(RecitationModel recitation) =>
      widget.alreadyAdded?.contains(recitation.textId) ?? false;

  void _toggle(RecitationModel recitation) {
    if (_isAlreadyAdded(recitation)) return;
    setState(() {
      if (_selectedById.containsKey(recitation.textId)) {
        _selectedById.remove(recitation.textId);
      } else {
        _selectedById[recitation.textId] = recitation;
      }
    });
  }

  void _openSearch() {
    setState(() => _isSearching = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  void _closeSearch() {
    final languageCode = ref.read(practiceRecitationsLanguageProvider);
    _searchController.clear();
    ref.read(practiceRecitationSearchProvider(languageCode).notifier).clear();
    setState(() => _isSearching = false);
  }

  void _onSearchChanged(String query) {
    final languageCode = ref.read(practiceRecitationsLanguageProvider);
    ref.read(practiceRecitationSearchProvider(languageCode).notifier).search(
      query,
    );
  }

  void _confirm() {
    final picked = _selectedById.values.toList();
    if (widget.alreadyAdded != null && picked.isEmpty) return;
    Navigator.of(context).pop(picked);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final languageCode = ref.watch(practiceRecitationsLanguageProvider);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final addsOnly = widget.alreadyAdded != null;
    final canConfirm = !addsOnly || _selectedById.isNotEmpty;
    // The button floats over the list, so it stays solid with nothing
    // picked: greyed out, never see-through.
    final Color buttonBg;
    final Color buttonFg;
    if (canConfirm) {
      buttonBg = isDark ? AppColors.surfaceWhite : AppColors.textPrimary;
      buttonFg = isDark ? AppColors.textPrimary : AppColors.onPrimary;
    } else {
      buttonBg = isDark ? AppColors.grey800 : AppColors.grey300;
      buttonFg = isDark ? AppColors.grey300 : AppColors.textSecondary;
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppAssets.arrowLeft),
          onPressed:
              _isSearching
                  ? _closeSearch
                  : () => Navigator.of(context).pop(),
        ),
        title:
            _isSearching
                ? TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: _onSearchChanged,
                  autofocus: true,
                  style: TextStyle(
                    fontSize: 16,
                    color:
                        isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        context.l10n.my_recitation_collection_search_chants,
                    border: InputBorder.none,
                    isDense: true,
                  ),
                )
                : Text(
                  context.l10n.my_recitation_collection_add_chants,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
        centerTitle: !_isSearching,
        scrolledUnderElevation: 0,
        actions: [
          if (!_isSearching)
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: _openSearch,
            ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child:
                _isSearching
                    ? _buildSearchBody(languageCode)
                    : _buildListBody(languageCode),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 16 + bottomInset,
            child: Material(
              color: buttonBg,
              elevation: canConfirm ? 2 : 0,
              shadowColor: Colors.black.withValues(alpha: 0.25),
              shape: const StadiumBorder(),
              child: InkWell(
                onTap: canConfirm ? _confirm : null,
                customBorder: const StadiumBorder(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    addsOnly
                        ? context.l10n.chant_book_add_chants_count(
                          _selectedById.length,
                        )
                        : context.l10n.chant_book_add_to,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: buttonFg,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListBody(String languageCode) {
    final state = ref.watch(practiceRecitationsPaginatedProvider(languageCode));

    if (state.isLoading && state.recitations.isEmpty) {
      return const RecitationListSkeleton(
        variant: RecitationListSkeletonVariant.chantTile,
      );
    }

    if (state.error != null && state.recitations.isEmpty) {
      final (title, message) = chantLoadErrorText(
        context.l10n,
        state.errorKind,
      );
      return ErrorStateWidget(
        error: state.error!,
        customTitle: title,
        customMessage: message,
        onRetry:
            () =>
                ref
                    .read(
                      practiceRecitationsPaginatedProvider(
                        languageCode,
                      ).notifier,
                    )
                    .retry(),
      );
    }

    if (state.recitations.isEmpty) {
      return Center(child: Text(context.l10n.recitations_no_content));
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(top: 8, bottom: 100),
      itemCount: state.recitations.length + (state.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.recitations.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child:
                  state.isLoadingMore
                      ? const CircularProgressIndicator()
                      : const SizedBox.shrink(),
            ),
          );
        }

        final recitation = state.recitations[index];
        return _selectableTile(recitation);
      },
    );
  }

  Widget _buildSearchBody(String languageCode) {
    final searchState = ref.watch(
      practiceRecitationSearchProvider(languageCode),
    );
    final query = _searchController.text.trim();

    if (query.isEmpty) {
      return const SizedBox.shrink();
    }

    if (searchState.isLoading && searchState.results.isEmpty) {
      return const RecitationListSkeleton(
        variant: RecitationListSkeletonVariant.chantTile,
      );
    }

    if (searchState.error != null && searchState.results.isEmpty) {
      return ErrorStateWidget(
        error: searchState.error!,
        onRetry: () => _onSearchChanged(query),
      );
    }

    if (searchState.results.isEmpty) {
      return Center(child: Text(context.l10n.recitations_no_content));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 100),
      itemCount: searchState.results.length,
      itemBuilder: (context, index) {
        return _selectableTile(searchState.results[index]);
      },
    );
  }

  Widget _selectableTile(RecitationModel recitation) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alreadyAdded = _isAlreadyAdded(recitation);
    final isSelected =
        alreadyAdded || _selectedById.containsKey(recitation.textId);
    final iconColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;

    final tile = PracticeChantListTile(
      recitation: recitation,
      onTap: alreadyAdded ? null : () => _toggle(recitation),
      trailing: Center(
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: iconColor.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: Icon(
            isSelected ? AppAssets.check : AppAssets.plus,
            size: 18,
            color: iconColor,
          ),
        ),
      ),
    );
    // Already in the book: shown, but not picked again.
    return alreadyAdded ? Opacity(opacity: 0.45, child: tile) : tile;
  }
}
