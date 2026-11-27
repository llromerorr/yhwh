import 'package:diacritic/diacritic.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:yhwh/classes/BibleSearchEngine.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/controllers/MainPageController.dart';
import 'package:yhwh/pages/StudyDetailPage.dart';

class StudyCategoryDefinition {
  final String id;
  final String label;
  final IconData icon;
  final List<String> topicKeys;

  const StudyCategoryDefinition({
    required this.id,
    required this.label,
    required this.icon,
    required this.topicKeys,
  });
}

class StudiesController extends GetxController {
  final GetStorage getStorage = GetStorage();

  late final TextEditingController searchTextController;
  late final FocusNode searchFocusNode;
  late final ScrollController catalogScrollController;

  bool isIndexReady = false;
  String selectedCategoryId = 'all';
  String selectedAzLetter = 'A';
  List<String> recentStudyTopics = [];
  List<BibleStudyGuide> searchResults = [];
  List<BibleStudyGuide> _azAllGuides = [];

  static const List<StudyCategoryDefinition> categories = [
    StudyCategoryDefinition(
      id: 'vida',
      label: 'Emociones y Vida',
      icon: Icons.favorite_outline_rounded,
      topicKeys: [
        'ansiedad',
        'paz',
        'depresion',
        'temor',
        'ira',
        'consuelo',
        'soledad',
        'esperanza',
        'gozo',
        'paciencia',
        'sufrimiento',
        'descanso',
      ],
    ),
    StudyCategoryDefinition(
      id: 'fe',
      label: 'Vida Cristiana y Fe',
      icon: Icons.auto_awesome_outlined,
      topicKeys: [
        'fe',
        'oracion',
        'perdon',
        'salvacion',
        'gracia',
        'arrepentimiento',
        'obediencia',
        'santidad',
        'adoracion',
        'ayuno',
        'sabiduria',
        'humildad',
      ],
    ),
    StudyCategoryDefinition(
      id: 'doctrina',
      label: 'Doctrina Bíblica',
      icon: Icons.menu_book_rounded,
      topicKeys: [
        'dios',
        'jesucristo',
        'espiritu santo',
        'trinidad',
        'bautismo',
        'pacto',
        'iglesia',
        'resurreccion',
        'cielo',
        'infierno',
        'juicio',
        'profecia',
      ],
    ),
    StudyCategoryDefinition(
      id: 'familia',
      label: 'Familia y Práctica',
      icon: Icons.people_outline_rounded,
      topicKeys: [
        'matrimonio',
        'familia',
        'hijos',
        'amor',
        'divorcio',
        'tentacion',
        'dinero',
        'diezmo',
        'trabajo',
        'integridad',
        'orgullo',
        'amistad',
      ],
    ),
    StudyCategoryDefinition(
      id: 'personajes',
      label: 'Personajes',
      icon: Icons.person_outline_rounded,
      topicKeys: [
        'abraham',
        'moises',
        'david',
        'pablo',
        'pedro',
        'jose',
        'daniel',
        'elias',
        'salomon',
        'jacob',
        'isaac',
        'maria',
      ],
    ),
  ];

  static const List<String> azLetters = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J',
    'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'Y', 'Z',
  ];

  String get currentQuery => searchTextController.text.trim();
  bool get isSearching => currentQuery.isNotEmpty;
  int get totalGuidesCount => BibleSearchEngine.instance.getAllStudyGuides().length;

  @override
  void onInit() {
    searchTextController = TextEditingController();
    searchFocusNode = FocusNode();
    catalogScrollController = ScrollController();

    final storedRecents = getStorage.read<List>('recentStudyTopics');
    if (storedRecents != null) {
      recentStudyTopics = storedRecents.map((e) => e.toString()).toList();
    }

    _syncIndex();
    super.onInit();
  }

  @override
  void onClose() {
    searchTextController.dispose();
    searchFocusNode.dispose();
    catalogScrollController.dispose();
    super.onClose();
  }

  void _syncIndex() {
    if (BibleSearchEngine.instance.isReady) {
      isIndexReady = true;
      _buildAzList();
      if (isSearching) {
        _runSearch(currentQuery);
      }
      return;
    }

    isIndexReady = false;
    BibleSearchEngine.instance.ensureInitialized().then((_) {
      isIndexReady = true;
      _buildAzList();
      if (isSearching) {
        _runSearch(currentQuery);
      }
      update();
    });
  }

  void _buildAzList() {
    final all = BibleSearchEngine.instance.getAllStudyGuides();
    final List<BibleStudyGuide> sorted = List<BibleStudyGuide>.from(all)
      ..sort((a, b) => a.normTitle.compareTo(b.normTitle));
    _azAllGuides = sorted;
  }

  List<BibleStudyGuide> resolveCategoryGuides(StudyCategoryDefinition category) {
    if (!BibleSearchEngine.instance.isReady) return const [];
    final List<BibleStudyGuide> list = [];
    final Set<String> seenIds = {};
    for (final key in category.topicKeys) {
      final guide = BibleSearchEngine.instance.getStudyGuideByTitleOrKey(key);
      if (guide != null && seenIds.add(guide.id)) {
        list.add(guide);
      }
    }
    return list;
  }

  List<BibleStudyGuide> getGuidesForAzLetter(String letter) {
    if (_azAllGuides.isEmpty) _buildAzList();
    final String lower = removeDiacritics(letter.toLowerCase());
    return _azAllGuides
        .where((g) => g.normTitle.startsWith(lower))
        .toList();
  }

  void selectCategory(String categoryId) {
    if (selectedCategoryId == categoryId) return;
    HapticFeedback.selectionClick();
    selectedCategoryId = categoryId;
    if (catalogScrollController.hasClients) {
      catalogScrollController.jumpTo(0.0);
    }
    update();
  }

  void selectAzLetter(String letter) {
    if (selectedAzLetter == letter) return;
    HapticFeedback.selectionClick();
    selectedAzLetter = letter;
    update();
  }

  void onSearchChanged(String text) {
    _runSearch(text);
    update();
  }

  void _runSearch(String text) {
    final String q = text.trim();
    if (q.isEmpty) {
      searchResults = [];
      return;
    }
    if (!BibleSearchEngine.instance.isReady) {
      _syncIndex();
      return;
    }
    searchResults = BibleSearchEngine.instance.searchStudyGuides(q, limit: 30);
  }

  void clearSearch() {
    HapticFeedback.selectionClick();
    searchTextController.clear();
    searchResults = [];
    update();
  }

  void saveRecentTopic(String title) {
    final clean = title.trim();
    if (clean.isEmpty) return;
    recentStudyTopics.removeWhere(
      (item) => item.toLowerCase() == clean.toLowerCase(),
    );
    recentStudyTopics.insert(0, clean);
    if (recentStudyTopics.length > 8) {
      recentStudyTopics = recentStudyTopics.sublist(0, 8);
    }
    getStorage.write('recentStudyTopics', recentStudyTopics);
    update();
  }

  void removeRecentTopic(String title) {
    recentStudyTopics.remove(title);
    getStorage.write('recentStudyTopics', recentStudyTopics);
    update();
  }

  void openStudyGuide(BibleStudyGuide guide) {
    HapticFeedback.lightImpact();
    saveRecentTopic(guide.title);
    Get.to(
      () => StudyDetailPage(guide: guide),
      preventDuplicates: false,
    );
  }

  void openTopicByTitle(String topicTitle) {
    void handleMissing() {
      Get.until((route) => route.isFirst);
      if (Get.isRegistered<MainPageController>()) {
        Get.find<MainPageController>().bottomNavigationBarOnTap(1);
      }
      searchTextController.text = topicTitle;
      _runSearch(topicTitle);
      update();
    }

    if (!BibleSearchEngine.instance.isReady) {
      BibleSearchEngine.instance.ensureInitialized().then((_) {
        isIndexReady = true;
        _buildAzList();
        final guide = BibleSearchEngine.instance.getStudyGuideByTitleOrKey(topicTitle);
        if (guide != null) {
          openStudyGuide(guide);
        } else {
          handleMissing();
        }
      });
      return;
    }

    final guide = BibleSearchEngine.instance.getStudyGuideByTitleOrKey(topicTitle);
    if (guide != null) {
      openStudyGuide(guide);
    } else {
      handleMissing();
    }
  }

  Future<void> navigateToBibleVerse(
    int book,
    int chapter,
    int verse, {
    String? studyTitle,
  }) async {
    HapticFeedback.lightImpact();
    if (studyTitle != null && studyTitle.isNotEmpty) {
      saveRecentTopic(studyTitle);
    }

    // Volver a la raíz principal antes de cambiar a la pestaña de lectura
    Get.until((route) => route.isFirst);

    if (Get.isRegistered<MainPageController>()) {
      Get.find<MainPageController>().bottomNavigationBarOnTap(0);
    }
    if (Get.isRegistered<BiblePageController>()) {
      await Get.find<BiblePageController>().setReferenceSafeScroll(
        book,
        chapter,
        verse,
      );
    }
  }
}
