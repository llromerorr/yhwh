import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:yhwh/classes/BibleSearchEngine.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/data/Define.dart';

/// Categoría canónica de un libro bíblico con su color calibrado para tema claro y oscuro.
class BibleBookCategoryInfo {
  final String id;
  final String label;
  final int startBook;
  final int endBook;
  final Color lightColor;
  final Color darkColor;

  const BibleBookCategoryInfo({
    required this.id,
    required this.label,
    required this.startBook,
    required this.endBook,
    required this.lightColor,
    required this.darkColor,
  });

  Color colorFor(bool isDark) => isDark ? darkColor : lightColor;
}

abstract class BibleBookCategories {
  static const List<BibleBookCategoryInfo> all = [
    // Antiguo Testamento
    BibleBookCategoryInfo(
      id: 'pentateuco',
      label: 'Pentateuco',
      startBook: 1,
      endBook: 5,
      lightColor: Color(0xFFD64550),
      darkColor: Color(0xFFF07B7B),
    ),
    BibleBookCategoryInfo(
      id: 'historicos_at',
      label: 'Históricos',
      startBook: 6,
      endBook: 17,
      lightColor: Color(0xFF3E8E4C),
      darkColor: Color(0xFF7AC985),
    ),
    BibleBookCategoryInfo(
      id: 'poeticos',
      label: 'Poéticos',
      startBook: 18,
      endBook: 22,
      lightColor: Color(0xFFD16D3A),
      darkColor: Color(0xFFF2A679),
    ),
    BibleBookCategoryInfo(
      id: 'profetas_mayores',
      label: 'Profetas May.',
      startBook: 23,
      endBook: 27,
      lightColor: Color(0xFF2B74C4),
      darkColor: Color(0xFF6EB5F7),
    ),
    BibleBookCategoryInfo(
      id: 'profetas_menores',
      label: 'Profetas Men.',
      startBook: 28,
      endBook: 39,
      lightColor: Color(0xFFB8840E),
      darkColor: Color(0xFFF2C94C),
    ),
    // Nuevo Testamento
    BibleBookCategoryInfo(
      id: 'evangelios',
      label: 'Evangelios',
      startBook: 40,
      endBook: 43,
      lightColor: Color(0xFFD64550),
      darkColor: Color(0xFFF07B7B),
    ),
    BibleBookCategoryInfo(
      id: 'historicos_nt',
      label: 'Históricos',
      startBook: 44,
      endBook: 44,
      lightColor: Color(0xFF3E8E4C),
      darkColor: Color(0xFF7AC985),
    ),
    BibleBookCategoryInfo(
      id: 'paulinas',
      label: 'Paulinas',
      startBook: 45,
      endBook: 57,
      lightColor: Color(0xFFD16D3A),
      darkColor: Color(0xFFF2A679),
    ),
    BibleBookCategoryInfo(
      id: 'generales',
      label: 'Generales',
      startBook: 58,
      endBook: 65,
      lightColor: Color(0xFF2B74C4),
      darkColor: Color(0xFF6EB5F7),
    ),
    BibleBookCategoryInfo(
      id: 'profeticos_nt',
      label: 'Profético',
      startBook: 66,
      endBook: 66,
      lightColor: Color(0xFFB8840E),
      darkColor: Color(0xFFF2C94C),
    ),
  ];

  static BibleBookCategoryInfo forBook(int bookNumber) {
    for (final cat in all) {
      if (bookNumber >= cat.startBook && bookNumber <= cat.endBook) {
        return cat;
      }
    }
    return all.first;
  }
}

class ReferencesPageController extends GetxController {
  PageController? pageController;
  ScrollController? bookScrollController;
  ScrollController? chapterScrollController;
  ScrollController? verseScrollController;
  double buttonHeight = 56.0;
  int scrollItemDistance = 6;

  // Search view & Smart Engine
  final GetStorage getStorage = GetStorage();
  List<List<int>> searchList = [];
  List<BibleSearchResult> searchResults = [];
  List<String> recentSearches = [];
  SearchScopeFilter scopeFilter = SearchScopeFilter.all;
  bool isIndexReady = false;
  bool isSearchOpen = false;

  TextEditingController? textEditingController;
  FocusNode? searchFocusNode;
  ScrollController? searchListScrollController;
  PageController? categoryPageController;
  String activeBookCategoryId = BibleBookCategories.all.first.id;

  String get currentQuery => textEditingController?.text.trim() ?? '';
  bool get isSearching => currentQuery.isNotEmpty;

  @override
  void onInit() {
    pageController = PageController();
    searchListScrollController = ScrollController();
    final bibleCtrl = Get.isRegistered<BiblePageController>()
        ? Get.find<BiblePageController>()
        : null;
    final int initialBook = bibleCtrl?.bookNumber ?? 1;
    final initialCat = BibleBookCategories.forBook(initialBook);
    activeBookCategoryId = initialCat.id;
    final int initialCatIndex = BibleBookCategories.all.indexOf(initialCat);
    categoryPageController = PageController(
      initialPage: initialCatIndex < 0 ? 0 : initialCatIndex,
      viewportFraction: 0.56,
    );
    bookScrollController = ScrollController();
    chapterScrollController = ScrollController();
    verseScrollController = ScrollController();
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
    bookScrollController?.dispose();
    chapterScrollController?.dispose();
    verseScrollController?.dispose();
    categoryPageController?.dispose();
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
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      controller.jumpTo(targetOffset);
    }
  }

  @override
  void onReady() {
    final BiblePageController biblePageController = Get.find();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centerFixedExtentItem(
        bookScrollController,
        biblePageController.bookNumber - 1,
        animate: false,
      );
      _centerFixedExtentItem(
        chapterScrollController,
        biblePageController.chapterNumber.clamp(0, 150),
        animate: false,
      );
      if (biblePageController.chapterNumber > 0) {
        _centerFixedExtentItem(
          verseScrollController,
          (biblePageController.verseNumber - 1).clamp(0, 200),
          animate: false,
        );
      }
    });
    textEditingController!.text = '';
    updateSearchListFromText('');
    super.onReady();
  }

  void bookListOnSelect(int index) {
    HapticFeedback.selectionClick();
    _centerFixedExtentItem(bookScrollController, index);
  }

  void chapterListOnSelect(int index) {
    HapticFeedback.selectionClick();
    _centerFixedExtentItem(chapterScrollController, index);
  }

  void verseListOnSelect(int index) {
    HapticFeedback.lightImpact();
    _centerFixedExtentItem(verseScrollController, index);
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

  void openSearch() {
    isSearchOpen = true;
    update();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      searchFocusNode?.requestFocus();
    });
  }

  void closeSearch() {
    textEditingController!.text = '';
    searchList = [];
    searchResults = [];
    isSearchOpen = false;
    searchFocusNode?.unfocus();
    getStorage.write('referencesPageSearchViewTextFieldControllerText', '');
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
    if (recentSearches.length > 15) {
      recentSearches = recentSearches.sublist(0, 15);
    }
    getStorage.write('recentBibleSearches', recentSearches);
  }

  /// Guarda en el historial unificado una navegación realizada desde las columnas Libro/Capítulo/Verso.
  void saveNavigationHistory({
    required int book,
    required int chapter,
    int? verse,
  }) {
    final String bookName = intToBook[book] ?? '';
    if (bookName.isEmpty) return;
    final String label =
        chapter == 0 ? '$bookName Intro' : '$bookName $chapter:${verse ?? 1}';
    _saveRecentSearch(label);
    update();
  }

  /// Abre un elemento del historial unificado: si es cita exacta o Intro navega directo; si es palabra clave, abre resultados.
  Future<void> openRecentItem(String label) async {
    HapticFeedback.selectionClick();
    final String clean = label.trim();
    if (clean.isEmpty) return;

    if (clean.endsWith(' Intro')) {
      final String bookTitle = clean.substring(0, clean.length - 6).trim();
      final int? bookNum = intToBook.entries
          .where((e) => e.value.toLowerCase() == bookTitle.toLowerCase())
          .map((e) => e.key)
          .firstOrNull;
      if (bookNum != null) {
        _saveRecentSearch(clean);
        final BiblePageController biblePageController = Get.find();
        Get.back();
        biblePageController.openBookIntroduction(bookNum);
        return;
      }
    }

    final RegExp refRegex = RegExp(r'^(.+?)\s+(\d+):(\d+)$');
    final match = refRegex.firstMatch(clean);
    if (match != null) {
      final String bookTitle = match.group(1)!.trim();
      final int? chapter = int.tryParse(match.group(2)!);
      final int? verse = int.tryParse(match.group(3)!);
      final int? bookNum = intToBook.entries
          .where((e) => e.value.toLowerCase() == bookTitle.toLowerCase())
          .map((e) => e.key)
          .firstOrNull;
      if (bookNum != null && chapter != null && verse != null) {
        _saveRecentSearch(clean);
        final BiblePageController biblePageController = Get.find();
        Get.back();
        await biblePageController.setReferenceSafeScroll(
          bookNum,
          chapter,
          verse,
        );
        return;
      }
    }

    applySuggestedOrRecentQuery(clean);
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