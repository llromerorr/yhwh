import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:yhwh/classes/BibleSearchEngine.dart';
import 'package:yhwh/controllers/BiblePageController.dart';

class ReferencesPageController extends GetxController {
  PageController? pageController;
  AutoScrollController? bookAutoScrollController;
  AutoScrollController? chapterAutoScrollController;
  AutoScrollController? verseAutoScrollController;
  double buttonHeight = 60.0;
  int scrollItemDistance = 6;

  // Search view & Smart Engine
  final GetStorage getStorage = GetStorage();
  List<List<int>> searchList = [];
  List<BibleSearchResult> searchResults = [];
  List<String> recentSearches = [];
  SearchScopeFilter scopeFilter = SearchScopeFilter.all;
  bool isIndexReady = false;

  TextEditingController? textEditingController;
  FocusNode? searchFocusNode;
  ScrollController? searchListScrollController;

  String get currentQuery => textEditingController?.text.trim() ?? '';
  bool get isSearching => currentQuery.isNotEmpty;

  @override
  void onInit() {
    pageController = PageController();
    searchListScrollController = ScrollController();
    bookAutoScrollController =
        AutoScrollController(suggestedRowHeight: buttonHeight);
    chapterAutoScrollController =
        AutoScrollController(suggestedRowHeight: buttonHeight);
    verseAutoScrollController =
        AutoScrollController(suggestedRowHeight: buttonHeight);
    textEditingController = TextEditingController();
    searchFocusNode = FocusNode();

    final storedRecents = getStorage.read<List>('recentBibleSearches');
    if (storedRecents != null) {
      recentSearches = storedRecents.map((e) => e.toString()).toList();
    }

    isIndexReady = BibleSearchEngine.instance.isReady;
    BibleSearchEngine.instance.ensureInitialized().then((_) {
      isIndexReady = true;
      if (isSearching) {
        updateSearchListFromText(textEditingController!.text);
      }
      update();
    });

    super.onInit();
  }

  @override
  void onClose() {
    searchFocusNode?.dispose();
    super.onClose();
  }

  void _centerFixedExtentItem(
    ScrollController? controller,
    int index, {
    bool animate = true,
  }) {
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    final double itemCenter =
        8.0 + (index * buttonHeight) + (buttonHeight / 2.0);
    final double targetOffset =
        (itemCenter - (position.viewportDimension / 2.0))
            .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (animate) {
      controller.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      controller.jumpTo(targetOffset);
    }
  }

  @override
  void onReady() {
    BiblePageController biblePageController = Get.find();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centerFixedExtentItem(
        bookAutoScrollController,
        biblePageController.bookNumber - 1,
        animate: false,
      );
      _centerFixedExtentItem(
        chapterAutoScrollController,
        biblePageController.chapterNumber.clamp(0, 150),
        animate: false,
      );
      if (biblePageController.chapterNumber > 0) {
        _centerFixedExtentItem(
          verseAutoScrollController,
          (biblePageController.verseNumber - 1).clamp(0, 200),
          animate: false,
        );
      }
    });

    // Limpiamos el campo al abrir para mostrar directamente las 3 columnas + recientes,
    // listos para escribir o seleccionar con un toque.
    textEditingController!.text = '';
    updateSearchListFromText('');

    super.onReady();
  }

  void bookListOnSelect(int index) {
    HapticFeedback.selectionClick();
    _centerFixedExtentItem(bookAutoScrollController, index);
  }

  void chapterListOnSelect(int index) {
    HapticFeedback.selectionClick();
    _centerFixedExtentItem(chapterAutoScrollController, index);
  }

  void verseListOnSelect(int index) {
    HapticFeedback.lightImpact();
    _centerFixedExtentItem(verseAutoScrollController, index);
  }

  void setScopeFilter(SearchScopeFilter filter) {
    if (scopeFilter == filter) return;
    HapticFeedback.selectionClick();
    scopeFilter = filter;
    updateSearchListFromText(textEditingController?.text ?? '');
    update();
  }

  void updateSearchListFromText(String text) {
    searchList = [];
    searchResults = [];

    final String cleanQuery = text.trim();
    if (cleanQuery.isEmpty) {
      return;
    }

    if (!BibleSearchEngine.instance.isReady) {
      isIndexReady = false;
      BibleSearchEngine.instance.ensureInitialized().then((_) {
        isIndexReady = true;
        updateSearchListFromText(textEditingController?.text ?? '');
        update();
      });
    } else {
      isIndexReady = true;
    }

    final int? currentBook = Get.isRegistered<BiblePageController>()
        ? Get.find<BiblePageController>().bookNumber
        : null;

    searchResults = BibleSearchEngine.instance.search(
      cleanQuery,
      scope: scopeFilter,
      currentBook: currentBook,
      limit: 50,
    );

    for (final res in searchResults) {
      searchList.add([res.book, res.chapter, res.verse]);
    }
  }

  void searchTextFieldOnChange(String text) {
    getStorage.write(
      'referencesPageSearchViewTextFieldControllerText',
      text.trim(),
    );
    if (searchListScrollController != null &&
        searchListScrollController!.hasClients &&
        searchListScrollController!.offset > 0) {
      searchListScrollController!.jumpTo(0.0);
    }
    updateSearchListFromText(text);
    update();
  }

  void clearSearchTextField() {
    textEditingController!.text = '';
    searchList = [];
    searchResults = [];
    update();

    getStorage.write('referencesPageSearchViewTextFieldControllerText', '');
  }

  void applySuggestedOrRecentQuery(String query) {
    HapticFeedback.selectionClick();
    textEditingController!.text = query;
    textEditingController!.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    searchTextFieldOnChange(query);
  }

  void _saveRecentSearch(String label) {
    final clean = label.trim();
    if (clean.isEmpty) return;
    recentSearches.removeWhere(
      (item) => item.toLowerCase() == clean.toLowerCase(),
    );
    recentSearches.insert(0, clean);
    if (recentSearches.length > 8) {
      recentSearches = recentSearches.sublist(0, 8);
    }
    getStorage.write('recentBibleSearches', recentSearches);
  }

  void removeRecentSearch(String label) {
    recentSearches.remove(label);
    getStorage.write('recentBibleSearches', recentSearches);
    update();
  }

  void clearRecentSearches() {
    recentSearches.clear();
    getStorage.write('recentBibleSearches', recentSearches);
    update();
  }

  void searchResultOnTap(BibleSearchResult result) async {
    HapticFeedback.lightImpact();
    _saveRecentSearch(
      result.type == SearchResultType.reference
          ? result.referenceLabel
          : (currentQuery.isNotEmpty ? currentQuery : result.referenceLabel),
    );
    BiblePageController biblePageController = Get.find();
    Get.back();
    await biblePageController.setReferenceSafeScroll(
      result.book,
      result.chapter,
      result.verse,
    );
  }

  void searchListItemOnTap(int index) async {
    if (index < 0 || index >= searchResults.length) return;
    searchResultOnTap(searchResults[index]);
  }

  void searchTextFieldOnSubmitted(String text) async {
    if (searchResults.isNotEmpty) {
      searchResultOnTap(searchResults.first);
    }
  }
}