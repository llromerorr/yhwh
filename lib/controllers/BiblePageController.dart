import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hive/hive.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:uuid/uuid.dart';
import 'package:yhwh/bibles/RVR60/rvr60_commentaries.dart';
import 'package:yhwh/bibles/RVR60/rvr60_titles.dart';
import 'package:yhwh/classes/BibleManager.dart';
import 'package:yhwh/classes/BibleSearchEngine.dart';
import 'package:yhwh/classes/StudyAssetsRepository.dart';
import 'package:yhwh/classes/VerseRaw.dart';
import 'package:yhwh/classes/hiveManagers/HighlighterManager.dart';
import 'package:yhwh/controllers/HighlighterPageController.dart';
import 'package:yhwh/controllers/MainPageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/data/valuesOfBooks.dart';
import 'package:yhwh/models/highlighterItem.dart';
import 'package:yhwh/pages/ReferencesPage.dart';
import 'package:yhwh/widgets/CommentaryBottomSheet.dart';
import 'package:yhwh/widgets/Verse.dart';
import 'package:yhwh/widgets/ReferenceBottomSheet.dart';


class BiblePageController extends GetxController {
  AutoScrollController? autoScrollController;
  GetStorage getStorage = GetStorage();
  LazyBox? highlighterBox;
  LazyBox? highlighterOrderBox;
  bool isScreenReady = false;

  int bookNumber = 1;
  int chapterNumber = 1;
  int verseNumber = 1;
  bool selectionMode = false;
  double scrollOffset = 0;
  double statusBarHeight = 0.0;
  double activeCacheExtent = 800.0;

  int _loadedBook = 0;
  int _loadedChapter = 0;
  int _navigationToken = 0;
  int? searchedVerseNumber;
  int searchHighlightToken = 0;

  String bibleVersion = "RVR60";
  List<VerseRaw> versesRawList = [];
  List<int> versesSelected = [];
  List<BookIntroSource> bookIntros = [];
  int selectedBookIntroSourceIndex = 0;
  int introSlideDirection = 1;
  int chapterTransitionDirection = 1;
  final Map<String, double> _introScrollOffsets = {};
  static const String _preferredIntroSourceStorageKey = 'preferredCommentarySourceId';
  BookCommentaryBundle? _currentBookCommentaries;

  bool get isBookIntro => chapterNumber == 0;

  void selectBookIntroSource(int index) {
    if (index < 0 || index >= bookIntros.length) return;
    if (selectedBookIntroSourceIndex == index) return;

    if (isBookIntro &&
        selectedBookIntroSourceIndex >= 0 &&
        selectedBookIntroSourceIndex < bookIntros.length &&
        autoScrollController != null &&
        autoScrollController!.hasClients) {
      final String prevKey =
          '${bookNumber}_${bookIntros[selectedBookIntroSourceIndex].id}';
      _introScrollOffsets[prevKey] = autoScrollController!.offset;
    }

    introSlideDirection = index > selectedBookIntroSourceIndex ? 1 : -1;
    selectedBookIntroSourceIndex = index;
    getStorage.write(_preferredIntroSourceStorageKey, bookIntros[index].id);
    update();

    final String nextKey = '${bookNumber}_${bookIntros[index].id}';
    final double targetOffset = _introScrollOffsets[nextKey] ?? 0.0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (autoScrollController == null || !autoScrollController!.hasClients) {
        return;
      }
      final double maxExtent = autoScrollController!.position.maxScrollExtent;
      final double clamped =
          targetOffset.clamp(0.0, maxExtent > 0 ? maxExtent : 0.0);
      autoScrollController!.jumpTo(clamped);
      scrollOffset = clamped;
      getStorage.write('scrollOffset', clamped);
    });
  }

  bool hasVerseCommentary(int verse) {
    if (chapterNumber <= 0) return false;
    final bundle = _currentBookCommentaries;
    if (bundle == null || bundle.book != bookNumber) return false;
    return bundle.hasVerseCommentary(chapterNumber, verse);
  }

  double fontSize = 20.0;
  double fontHeight = 1.55;
  double fontLetterSeparation = 0.0;
  String fontFamily = "Crimson Text";
  bool isJustified = false;
  bool isBottomSheetOpen = false;

  void setBottomSheetState(bool isOpen) {
    if (isBottomSheetOpen != isOpen) {
      isBottomSheetOpen = isOpen;
      update(['floatingActionButton']);
    }
  }

  @override
  void onInit() {
    super.onInit();
    bookNumber = getStorage.read("bookNumber") ?? 1;
    chapterNumber = getStorage.read("chapterNumber") ?? 1;
    verseNumber = getStorage.read("verseNumber") ?? 1;
    
    fontSize = getStorage.read("fontSize") ?? 20.0;
    fontHeight = getStorage.read("fontHeight") ?? 1.55;
    fontLetterSeparation = getStorage.read("fontLetterSeparation") ?? 0;
    fontFamily = getStorage.read("fontFamily") ?? "Crimson Text";
    isJustified = getStorage.read("isJustified") ?? false;

    final savedOffset = getStorage.read('scrollOffset');
    scrollOffset = (savedOffset is num) ? savedOffset.toDouble() : 0.0;
    autoScrollController = AutoScrollController(
      initialScrollOffset: scrollOffset,
      suggestedRowHeight: 70.0,
      viewportBoundaryGetter: () {
        final top = statusBarHeight > 0
            ? statusBarHeight + 12.0
            : (Get.context != null ? MediaQuery.of(Get.context!).padding.top + 12.0 : 44.0);
        return Rect.fromLTRB(0, top, 0, 0);
      },
    );

    // Carga asíncrona oficial desde el inicio
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    isScreenReady = false;
    await updateVerseList();
    isScreenReady = true;
    update();
    update(['floatingActionButton']);

    if (scrollOffset > 0) {
      Future.delayed(const Duration(milliseconds: 60), () {
        if (autoScrollController != null && autoScrollController!.hasClients) {
          autoScrollController!.jumpTo(scrollOffset);
        }
      });
    }

    // Pre-indexación cooperativa en segundo plano del motor de búsqueda inteligente
    Future.delayed(const Duration(milliseconds: 300), () {
      BibleSearchEngine.instance.ensureInitialized();
    });
  }

  @override
  void onReady() {
    super.onReady();
  }

  bool scrollNotification(ScrollNotification notification) {
    // Exactamente como querías: cuando se detiene el scroll, se guarda
    if (notification is ScrollEndNotification) {
      if (autoScrollController != null && autoScrollController!.hasClients) {
        scrollOffset = autoScrollController!.offset;
        getStorage.write('scrollOffset', scrollOffset);
      }
    }

    return false;
  }

  void onVerseTap(int index){
    if(selectionMode){
      // Agregar o eliminar indices
      if(versesSelected.contains(index)){
        versesSelected.remove(index);
      } else {
        versesSelected.add(index);
      }

      // Activar o desactivar modo seleccion
      if(versesSelected.length != 0){
        selectionMode = true;
      } else {
        selectionMode = false;
      }
      
      versesSelected.sort();
      update();
    }

    else{
      // showVerseExplorer(book: bookNumber, chapter: chapterNumber, verse: index);
    }
  }

  void onVerseLongPress(int index){
    HapticFeedback.vibrate();
    
    if(!selectionMode){
      selectionMode = true;
      onVerseTap(index);
    } else {
      onVerseTap(index);
    }
  }

  void cancelSelectionModeOnTap(){
    versesSelected = [];
    selectionMode = false;
    update();
  }

  Future<void> updateVerseList() async {
    final int targetBook = bookNumber;
    final int targetChapter = chapterNumber;

    if (targetBook != _loadedBook) {
      _introScrollOffsets.clear();
      introSlideDirection = 1;
    }

    if (targetChapter == 0) {
      bookIntros = await StudyAssetsRepository.instance.loadBookIntros(targetBook);
      final String prefId =
          getStorage.read<String>(_preferredIntroSourceStorageKey) ?? 'ma';
      final int idx = bookIntros.indexWhere((s) => s.id == prefId);
      selectedBookIntroSourceIndex = idx >= 0 ? idx : 0;
      versesRawList = [];
      _loadedBook = targetBook;
      _loadedChapter = 0;
      return;
    }

    // Precargar caché de comentarios para iluminar el librito en los versículos
    final cachedComm = StudyAssetsRepository.instance.getCachedBookCommentaries(targetBook);
    if (cachedComm != null) {
      _currentBookCommentaries = cachedComm;
    } else {
      StudyAssetsRepository.instance.loadBookCommentaries(targetBook).then((bundle) {
        if (bookNumber == targetBook && chapterNumber > 0) {
          _currentBookCommentaries = bundle;
          update();
        }
      });
    }

    List<String> verses = await BibleManager().getChapter(book: targetBook, chapter: targetChapter);
    Map<int, HighlighterItem> highlightVerses = await HighlighterManager.getHighlightVersesInChapterWithData(targetBook, targetChapter);
    versesRawList = [];

    // Crear versiculos
    for (int index = 0; index < valuesOfBooks[targetBook - 1][targetChapter - 1]; index++) {
      versesRawList.add(
        VerseRaw(
          verseNumber: index + 1,
          selected: false,
          colorNumber: Colors.transparent,
          colorText: Colors.transparent,
          fontFamily: "",
          text: verses[index],
          // se debe cambiar la forma en la que se obotiene el titulo para solo usar un mapa con el formato '[book]:[chapter]:[verse]' como un id de tipo string
          title: rvr60_titles.containsKey('$targetBook:$targetChapter:${index + 1}') == true ? rvr60_titles['$targetBook:$targetChapter:${index + 1}'] : "",
          fontSize: fontSize,
          fontHeight: fontHeight,
          fontLetterSeparation: fontLetterSeparation,
          highlight: highlightVerses.containsKey(index + 1) ? true : false,
          colorHighlight: highlightVerses.containsKey(index + 1) ? Color(highlightVerses[index + 1]!.color) : Colors.transparent,
          isJustified: isJustified,
        )
      );
    }

    _loadedBook = targetBook;
    _loadedChapter = targetChapter;
    return;
  }


  void clearSearchHighlight(int token) {
    if (searchHighlightToken == token && searchedVerseNumber != null) {
      searchedVerseNumber = null;
      update();
    }
  }

  void _resetScrollToTop() {
    scrollOffset = 0.0;
    getStorage.write('scrollOffset', 0.0);
    if (autoScrollController != null && autoScrollController!.hasClients) {
      autoScrollController!.jumpTo(0.0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (autoScrollController != null && autoScrollController!.hasClients) {
        autoScrollController!.jumpTo(0.0);
      }
    });
  }

  void nextChapter() async {
    ++_navigationToken;
    chapterTransitionDirection = 1;
    searchedVerseNumber = null;
    activeCacheExtent = 800.0;
    _resetScrollToTop();

    if (Get.isRegistered<MainPageController>()) {
      Get.find<MainPageController>().setBottomNavVisibility(true);
    }

    if (chapterNumber == 0) {
      chapterNumber = 1;
      verseNumber = 1;
      getStorage.write("chapterNumber", chapterNumber);
      getStorage.write("verseNumber", verseNumber);
    } else if (chapterNumber < namesAndChapters[bookNumber - 1][1]) {
      chapterNumber++;
      verseNumber = 1;
      getStorage.write("chapterNumber", chapterNumber);
      getStorage.write("verseNumber", verseNumber);
    }

    else if (chapterNumber == namesAndChapters[bookNumber - 1][1]) {
      if (bookNumber < 66) {
        bookNumber += 1;
        chapterNumber = 0;
        verseNumber = 1;
        getStorage.write("bookNumber", bookNumber);
        getStorage.write("chapterNumber", chapterNumber);
        getStorage.write("verseNumber", verseNumber);
      }
    }

    if (chapterNumber != 0) {
      _introScrollOffsets.clear();
    }
    versesSelected = [];
    selectionMode = false;
    await updateVerseList();
    _resetScrollToTop();
    update();
    update(['floatingActionButton']);
  }

  void previusChapter() async {
    ++_navigationToken;
    chapterTransitionDirection = -1;
    searchedVerseNumber = null;
    activeCacheExtent = 800.0;
    _resetScrollToTop();

    if (Get.isRegistered<MainPageController>()) {
      Get.find<MainPageController>().setBottomNavVisibility(true);
    }
    
    if (chapterNumber > 1) {
      chapterNumber--;
      verseNumber = 1;
      getStorage.write("chapterNumber", chapterNumber);
      getStorage.write("verseNumber", verseNumber);
    } else if (chapterNumber == 1) {
      chapterNumber = 0;
      verseNumber = 1;
      getStorage.write("chapterNumber", chapterNumber);
      getStorage.write("verseNumber", verseNumber);
    } else if (chapterNumber == 0) {
      if (bookNumber > 1) {
        bookNumber -= 1;
        chapterNumber = namesAndChapters[bookNumber - 1][1];
        verseNumber = 1;
        getStorage.write("bookNumber", bookNumber);
        getStorage.write("chapterNumber", chapterNumber);
        getStorage.write("verseNumber", verseNumber);
      }
    }

    if (chapterNumber != 0) {
      _introScrollOffsets.clear();
    }
    versesSelected = [];
    selectionMode = false;
    await updateVerseList();
    _resetScrollToTop();
    update();
    update(['floatingActionButton']);
  }

  void referenceButtonOnTap(){
    cancelSelectionModeOnTap();
    Get.to(() => const ReferencesPage());
  }

  Future<void> openBookIntroduction(int targetBook) async {
    await setReferenceSafeScroll(targetBook, 0, 1, highlightTarget: false);
  }

  Future<void> onCommentaryTap({
    required int verse,
    required BuildContext context,
  }) async {
    if (chapterNumber <= 0) return;
    HapticFeedback.selectionClick();
    final bundle = await StudyAssetsRepository.instance.loadBookCommentaries(bookNumber);
    _currentBookCommentaries = bundle;
    final entries = bundle.getVerseCommentaries(chapterNumber, verse);
    if (entries.isEmpty || !context.mounted) return;

    final readPrefs = Get.find<ReadPreferencesController>();
    final sourceBookTitle = readPrefs.isVisualImpaired
        ? (intToAbreviatura[bookNumber] ?? intToBook[bookNumber] ?? '')
        : (intToBook[bookNumber] ?? '');
    final title = '$sourceBookTitle $chapterNumber:$verse';

    setBottomSheetState(true);
    CommentaryBottomSheet.show(
      context: context,
      verseReferenceTitle: title,
      commentaries: entries,
      onNavigate: (b, c, v) => setReferenceSafeScroll(b, c, v),
      onDismissed: () => setBottomSheetState(false),
    );
  }

  double? _computeExactVerseOffset(int targetIndex) {
    if (autoScrollController == null || !autoScrollController!.hasClients) return null;
    final ctx = autoScrollController!.tagMap[targetIndex]?.context;
    if (ctx == null) return null;

    final renderObject = ctx.findRenderObject();
    if (renderObject == null || !renderObject.attached) return null;

    final viewport = RenderAbstractViewport.maybeOf(renderObject);
    if (viewport == null) return null;

    final double revealedOffset = viewport.getOffsetToReveal(renderObject, 0.0).offset;
    final double effectiveStatusBar = statusBarHeight > 0
        ? statusBarHeight
        : (Get.context != null ? MediaQuery.of(Get.context!).padding.top : 24.0);
    // RichText ya incluye ~9 dp de interlineado superior propio (height: fontHeight)
    // y ~11 dp de margen inferior en el verso previo. Alinear el borde superior del
    // widget exactamente con effectiveStatusBar oculta 100% el verso anterior detrás
    // de la barra de estado y deja el texto buscado con un margen limpio arriba.
    final double topPadding = effectiveStatusBar;

    // Si el versículo (distinto del primero) incluye un encabezado de sección,
    // Verse.dart añade (fontHeight + 30) de margen superior para separarlo del verso previo.
    final bool hasSectionTitle = targetIndex > 0 &&
        targetIndex < versesRawList.length &&
        (versesRawList[targetIndex].title?.isNotEmpty ?? false);
    final double titleTopMarginCompensation = hasSectionTitle ? (fontHeight + 30.0) : 0.0;

    final position = autoScrollController!.position;
    final double rawTarget = revealedOffset - topPadding + titleTopMarginCompensation;
    return rawTarget.clamp(position.minScrollExtent, position.maxScrollExtent);
  }

  void setReference(int bookNumber, int chapterNumber, int verseNumber) async {
    await setReferenceSafeScroll(bookNumber, chapterNumber, verseNumber, highlightTarget: false);
  }

  Future<void> setReferenceSafeScroll(
    int bookNumber,
    int chapterNumber,
    int verseNumber, {
    bool highlightTarget = true,
  }) async {
    final int token = ++_navigationToken;
    final bool needsChapterLoad = (_loadedBook != bookNumber ||
        _loadedChapter != chapterNumber ||
        this.bookNumber != bookNumber ||
        this.chapterNumber != chapterNumber ||
        versesRawList.isEmpty);

    this.bookNumber = bookNumber;
    this.chapterNumber = chapterNumber;
    this.verseNumber = verseNumber;
    getStorage.write("bookNumber", bookNumber);
    getStorage.write("chapterNumber", chapterNumber);
    getStorage.write("verseNumber", verseNumber);

    if (highlightTarget) {
      searchedVerseNumber = verseNumber;
      searchHighlightToken++;
    } else {
      searchedVerseNumber = null;
    }

    if (Get.isRegistered<MainPageController>()) {
      Get.find<MainPageController>().setBottomNavVisibility(true);
    }

    versesSelected = [];
    selectionMode = false;

    final int targetIndex = (verseNumber - 1).clamp(0, 999);
    if (verseNumber <= 1) {
      activeCacheExtent = 800.0;
    } else {
      activeCacheExtent = (verseNumber + 10) * (fontSize * 24.0) + 1500.0;
    }

    if (needsChapterLoad) {
      await updateVerseList();
      if (token != _navigationToken) return;
    }

    // Posicionamos en 0.0 antes del layout para que RenderSliverList mida de forma
    // continua y exacta desde el versículo 1 hasta targetIndex + 10 en un solo pase.
    scrollOffset = 0.0;
    getStorage.write('scrollOffset', 0.0);
    if (autoScrollController != null && autoScrollController!.hasClients) {
      autoScrollController!.jumpTo(0.0);
    }

    update();
    update(['floatingActionButton']);

    if (verseNumber <= 1) {
      return;
    }

    await WidgetsBinding.instance.endOfFrame;
    if (token != _navigationToken) return;

    // Si por algún motivo extremo (p. ej. Salmos 119 con letra de 36pt) aún no se montó
    // targetIndex en el primer pase, ampliamos el alcance y saltamos sin animación intermedia.
    for (int attempt = 0; attempt < 4; attempt++) {
      if (token != _navigationToken) return;
      if (autoScrollController != null &&
          autoScrollController!.hasClients &&
          autoScrollController!.tagMap[targetIndex]?.context != null) {
        break;
      }
      if (autoScrollController != null &&
          autoScrollController!.hasClients &&
          autoScrollController!.tagMap.isNotEmpty) {
        final keys = autoScrollController!.tagMap.keys.toList()..sort();
        final int lastMounted = keys.last;
        if (lastMounted < targetIndex) {
          final double? lastOff = _computeExactVerseOffset(lastMounted);
          if (lastOff != null) {
            activeCacheExtent += (targetIndex - lastMounted + 10) * (fontSize * 24.0);
            autoScrollController!.jumpTo(lastOff);
            update();
          }
        }
      }
      await WidgetsBinding.instance.endOfFrame;
    }

    if (token != _navigationToken) return;
    final double? exactOffset = _computeExactVerseOffset(targetIndex);
    if (exactOffset != null && autoScrollController != null && autoScrollController!.hasClients) {
      autoScrollController!.jumpTo(exactOffset);
    }

    // Verificación en el siguiente frame por si maxScrollExtent se ajustó al montar el final del capítulo
    await WidgetsBinding.instance.endOfFrame;
    if (token != _navigationToken) return;
    final double? verifiedOffset = _computeExactVerseOffset(targetIndex);
    if (verifiedOffset != null &&
        autoScrollController != null &&
        autoScrollController!.hasClients &&
        (verifiedOffset - autoScrollController!.offset).abs() > 0.5) {
      autoScrollController!.jumpTo(verifiedOffset);
    }

    if (autoScrollController != null && autoScrollController!.hasClients) {
      scrollOffset = autoScrollController!.offset;
      getStorage.write('scrollOffset', scrollOffset);
    }
  }

  void addToHighlighter(int colorIndex) async {
    final List<int> selectedVerses = List<int>.from(versesSelected)..sort();
    if (selectedVerses.isEmpty) return;

    var newHighlighterItem = HighlighterItem(
      book: bookNumber,
      chapter: chapterNumber,
      id: Uuid().v1(),
      color: colorIndex,
      verses: selectedVerses,
      dateTime: DateTime.now()
    );

    // update RawVerses immediately
    for(int verse in selectedVerses){
      versesRawList[verse - 1].highlight = true;
      // Guardamos directamente el índice. El widget Verse se encargará de decodificarlo.
      versesRawList[verse - 1].colorHighlight = Color(colorIndex);
    }

    update();
    cancelSelectionModeOnTap();

    // add to database and refresh HighlighterPage
    await HighlighterManager.add(newHighlighterItem);
    if (Get.isRegistered<HighlighterPageController>()) {
      await Get.find<HighlighterPageController>().refreshData();
    }
  }

  void removeFromHighlighter() async {
    final List<int> selectedVerses = List<int>.from(versesSelected);
    if (selectedVerses.isEmpty) return;

    // update RawVerses immediately
    for(int verse in selectedVerses){
      versesRawList[verse - 1].highlight = false;
      versesRawList[verse - 1].colorHighlight = Colors.transparent;
    }

    update();
    cancelSelectionModeOnTap();

    await HighlighterManager.removeVersesInChapter(bookNumber, chapterNumber, selectedVerses);
    if (Get.isRegistered<HighlighterPageController>()) {
      await Get.find<HighlighterPageController>().refreshData();
    }
  }

  void copyVersesToClipboard() {
    if (versesSelected.isEmpty) return;

    // 1. Ordenamos los versículos de menor a mayor por si el usuario los seleccionó en desorden
    versesSelected.sort();
    String copiedText = "";

    // 2. Extraemos el texto de cada versículo y lo limpiamos
    for (int verseIndex in versesSelected) {
      String rawText = versesRawList[verseIndex - 1].text ?? "";
      
      // Utilizamos una Expresión Regular (RegExp) para eliminar cualquier etiqueta HTML 
      // como <red>, <f>, <i>, etc. y dejar solo el texto puro.
      // 1. Elimina las etiquetas <f> completas junto con su contenido interno (ej: <f>[5†]</f> desaparece)
      // 2. Elimina cualquier otra etiqueta HTML restante (ej: <red> o </red>) dejando el texto intacto
      String cleanText = rawText
          .replaceAll(RegExp(r'<f>.*?</f>'), '') 
          .replaceAll(RegExp(r'<[^>]*>'), '');
          
      // (Opcional) Limpia posibles dobles espacios que queden al borrar la nota
      cleanText = cleanText.replaceAll('  ', ' ').trim();
      
      copiedText += "$verseIndex $cleanText\n";
    }

    // 3. Armamos la referencia final (Ej: "Juan 3:16" o "Juan 3:16-18")
    String bookName = intToBook[bookNumber] ?? "";
    String reference = "$bookName $chapterNumber:${versesSelected.first}";
    if (versesSelected.length > 1) {
      reference += "-${versesSelected.last}"; 
    }

    copiedText += "\n$reference";

    // 4. Guardamos en el portapapeles
    Clipboard.setData(ClipboardData(text: copiedText));
    
    // 5. Salimos del modo selección
    cancelSelectionModeOnTap();
    
    // 6. (Opcional) Mostramos un pequeño aviso de éxito
    // Get.snackbar(
    //   '¡Copiado!',
    //   'Versículos copiados al portapapeles.',
    //   snackPosition: SnackPosition.BOTTOM,
    //   backgroundColor: Get.theme.indicatorColor.withValues(alpha: 0.9),
    //   colorText: Get.theme.canvasColor,
    //   margin: const EdgeInsets.all(16),
    //   borderRadius: 12,
    //   duration: const Duration(seconds: 2),
    // );
  }

  void onReferenceTap({int? book, int? chapter, int? verse_from, int? verse_to, required BuildContext context}) {
    if (book == null || chapter == null || verse_from == null) return;

    final int maxVerse = (book >= 1 &&
            book <= valuesOfBooks.length &&
            chapter >= 1 &&
            chapter <= (valuesOfBooks[book - 1] as List).length)
        ? (valuesOfBooks[book - 1][chapter - 1] as int)
        : verse_from;
    final int safeFrom = verse_from.clamp(1, maxVerse);
    final int safeTo = (verse_to == null || verse_to < safeFrom)
        ? safeFrom
        : (verse_to >= maxVerse || verse_to == 176 ? maxVerse : verse_to.clamp(safeFrom, maxVerse));

    final readPrefs = Get.find<ReadPreferencesController>();
    final isVisualImpaired = readPrefs.isVisualImpaired;
    final bookName = isVisualImpaired
        ? (intToAbreviatura[book] ?? '')
        : (intToBook[book] ?? '');
    final bool isWholeChapter = safeFrom == 1 && safeTo == maxVerse;
    final title = isWholeChapter
        ? '$bookName $chapter'
        : '$bookName $chapter:$safeFrom${safeTo > safeFrom ? '-$safeTo' : ''}';

    final reference = ReferenceItem(
      book: book,
      chapter: chapter,
      verseFrom: safeFrom,
      verseTo: safeTo,
      label: title,
    );

    setBottomSheetState(true);
    ReferenceBottomSheet.show(
      context: context,
      title: title,
      references: [reference],
      loadVerses: (b, c, vf, vt) => _loadVersesForReference(b, c, vf, vt, context),
      onNavigate: (b, c, v) => setReferenceSafeScroll(b, c, v),
      onDismissed: () => setBottomSheetState(false),
    );
  }

  Future<List<Widget>> _loadVersesForReference(
      int book, int chapter, int verseFrom, int? verseTo, BuildContext context) async {
    List<String> chapterVerses = await BibleManager().getChapter(book: book, chapter: chapter);
    List<Widget> tempVerses = [];
    final int maxV = chapterVerses.length;
    final int startVerse = verseFrom.clamp(1, maxV > 0 ? maxV : 1);
    int endVerse = (verseTo != null && verseTo > 0 && verseTo >= startVerse)
        ? (verseTo >= maxV || verseTo == 176 ? maxV : verseTo.clamp(startVerse, maxV))
        : startVerse;

    for (int i = startVerse; i <= endVerse; i++) {
      if (i > 0 && i <= chapterVerses.length) {
        tempVerses.add(
          Verse(
            verseNumber: i,
            text: chapterVerses[i - 1],
            title: rvr60_titles['$book:$chapter:$i']?.toString() ?? "",
            highlight: false,
            selected: false,
            colorHighlight: Colors.transparent,
            colorNumber: Theme.of(context).indicatorColor.withAlpha(145),
            colorText: Theme.of(context).indicatorColor,
            fontSize: fontSize,
            fontHeight: fontHeight,
            fontLetterSeparation: fontLetterSeparation,
            fontFamily: fontFamily,
            isFirstVerseShowed: true,
            isJustified: isJustified,
            onFootnoteTap: (String footnote) {},
            onReferenceTap: (int b, int c, int vf, int vt) {},
          ),
        );
      }
    }
    return tempVerses;
  }

  void onFootnoteTap({int? book, int? chapter, int? verse, String? footnote, required BuildContext context}) {
    String textoNotaParaMostrar = rvr60_commentaries['$book:$chapter:$verse:$footnote']?.toString() ?? '';

    final readPrefs = Get.find<ReadPreferencesController>();
    final isVisualImpaired = readPrefs.isVisualImpaired;
    final sourceBookTitle = (book != null)
        ? (isVisualImpaired ? intToAbreviatura[book] ?? '' : intToBook[book] ?? '')
        : '';
    final title = '$sourceBookTitle $chapter:$verse';

    // 1. Parseamos todas las citas bíblicas de la nota
    List<_ParsedReference> parsedList = _parseFootnoteLinks(textoNotaParaMostrar);
    List<ReferenceItem> referenceItems = parsedList.map((p) => ReferenceItem(
      book: p.book,
      chapter: p.chapter,
      verseFrom: p.verseFrom,
      verseTo: p.verseTo,
      label: p.label,
    )).toList();

    setBottomSheetState(true);
    ReferenceBottomSheet.show(
      context: context,
      title: title,
      footnoteBadge: footnote,
      references: referenceItems,
      rawHtmlContent: referenceItems.isEmpty ? textoNotaParaMostrar : null,
      loadVerses: (b, c, vf, vt) => _loadVersesForReference(b, c, vf, vt, context),
      onNavigate: (b, c, v) => setReferenceSafeScroll(b, c, v),
      onDismissed: () => setBottomSheetState(false),
    );
  }

  void onReferenceButtonLongPress(){
    // Get.to(() => FloatingBible());
  }

  void TESTER(){
    // nothing
  }

}

/// Estructura de Referencia parseada para el Carrusel
class _ParsedReference {
  final int book;
  final int chapter;
  final int verseFrom;
  final int? verseTo;
  final String label;
  final String linkStr;

  _ParsedReference({
    required this.book,
    required this.chapter,
    required this.verseFrom,
    this.verseTo,
    required this.label,
    required this.linkStr,
  });
}

/// Helper para parsear todas las citas bíblicas de una nota
List<_ParsedReference> _parseFootnoteLinks(String text) {
  List<_ParsedReference> list = [];
  RegExp linkExp = RegExp(r"<a\s+href=['\x22](.*?)['\x22]>(.*?)<\/a>");
  for (var m in linkExp.allMatches(text)) {
    String linkStr = m.group(1)!;
    String label = m.group(2)!.replaceAll(RegExp(r'<[^>]*>'), '').trim();

    int? refBook;
    int? refChapter;
    int? refVerseFrom;
    int? refVerseTo;

    if (linkStr.startsWith('B:')) {
      String cleanLink = linkStr.substring(2);
      List<String> parts = cleanLink.split(' ');
      if (parts.isNotEmpty) {
        int? internalId = int.tryParse(parts[0]);
        if (internalId != null && linkIdToBook.containsKey(internalId)) {
          refBook = linkIdToBook[internalId];
        }
      }
      if (parts.length > 1) {
        List<String> cv = parts[1].split(':');
        if (cv.isNotEmpty) refChapter = int.tryParse(cv[0]);
        if (cv.length > 1) {
          List<String> verses = cv[1].split('-');
          refVerseFrom = int.tryParse(verses[0]);
          refVerseTo = verses.length > 1 ? int.tryParse(verses[1]) : refVerseFrom;
        }
      }
    } else {
      List<String> split = linkStr.split(':');
      if (split.isNotEmpty) refBook = int.tryParse(split[0]);
      if (split.length >= 2) refChapter = int.tryParse(split[1]);
      if (split.length >= 3) {
        List<String> verses = split[2].split('-');
        refVerseFrom = int.tryParse(verses[0]);
        refVerseTo = verses.length > 1 ? int.tryParse(verses[1]) : refVerseFrom;
      }
    }

    if (refBook != null && refChapter != null && refVerseFrom != null) {
      list.add(_ParsedReference(
        book: refBook,
        chapter: refChapter,
        verseFrom: refVerseFrom,
        verseTo: refVerseTo,
        label: label,
        linkStr: linkStr,
      ));
    }
  }
  return list;
}
