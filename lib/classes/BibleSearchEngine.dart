import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'package:diacritic/diacritic.dart';
import 'package:yhwh/bibles/RVR60/rvr60_study_guides.dart';
import 'package:yhwh/bibles/RVR60/rvr60_titles.dart';
import 'package:yhwh/bibles/RVR60/rvr60_trained_brain.dart';
import 'package:yhwh/bibles/RVR60/rvr60_verses.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/data/valuesOfBooks.dart';

enum SearchResultType {
  reference,
  passageTitle,
  verseText,
}

enum SearchScopeFilter {
  all,
  oldTestament,
  newTestament,
  currentBook,
}

class BibleStudyItem {
  final String aspect;
  final List<int> packedRefs;

  const BibleStudyItem({
    required this.aspect,
    required this.packedRefs,
  });

  List<List<int>> get verses => packedRefs
      .map((p) => [
            BibleSearchEngine.unpackBook(p),
            BibleSearchEngine.unpackChapter(p),
            BibleSearchEngine.unpackVerse(p),
            BibleSearchEngine.unpackEndVerse(p),
          ])
      .toList();
}

class BibleStudySection {
  final String heading;
  final List<BibleStudyItem> items;

  const BibleStudySection({
    required this.heading,
    required this.items,
  });
}

class BibleStudyGuide {
  final String id;
  final String title;
  final String normTitle;
  final List<String> aliases;
  final String definition;
  final List<BibleStudySection> sections;
  final List<String> relatedTopics;
  final int totalVersesCount;

  const BibleStudyGuide({
    required this.id,
    required this.title,
    required this.normTitle,
    required this.aliases,
    required this.definition,
    required this.sections,
    required this.relatedTopics,
    required this.totalVersesCount,
  });
}

class BibleSearchResult {
  final int book;
  final int chapter;
  final int verse;
  final String verseText;
  final String? sectionTitle;
  final String? studyBadge;
  final String? verseStudyNote;
  final SearchResultType type;
  final double score;
  final List<String> matchedTerms;

  const BibleSearchResult({
    required this.book,
    required this.chapter,
    required this.verse,
    required this.verseText,
    this.sectionTitle,
    this.studyBadge,
    this.verseStudyNote,
    required this.type,
    required this.score,
    this.matchedTerms = const [],
  });

  String get referenceLabel => '${intToBook[book]} $chapter:$verse';
  bool get isNewTestament => book >= 40;
}

class BibleSearchEngine {
  static final BibleSearchEngine instance = BibleSearchEngine._internal();
  BibleSearchEngine._internal();

  bool _isInitialized = false;
  bool _isInitializing = false;
  Completer<void>? _initCompleter;

  // Empaquetado de (book, chapter, verse) en 24 bits y rango final opcional en bits 24..31
  static int packRef(int book, int chapter, int verse) =>
      (book << 16) | (chapter << 8) | verse;
  static int packStudyRef(int book, int chapter, int verseFrom, [int verseTo = 0]) =>
      (((verseTo > verseFrom && verseTo <= 255) ? verseTo : 0) << 24) |
      (book << 16) |
      (chapter << 8) |
      verseFrom;
  static int unpackBook(int packed) => (packed >> 16) & 0xFF;
  static int unpackChapter(int packed) => (packed >> 8) & 0xFF;
  static int unpackVerse(int packed) => packed & 0xFF;
  static int unpackEndVerse(int packed) {
    final int end = (packed >> 24) & 0xFF;
    final int start = packed & 0xFF;
    return end > start ? end : start;
  }

  // Textos limpios por referencia empaquetada
  Map<int, String> _cleanVerses = {};
  Map<int, String> _normalizedVerses = {};
  Map<int, String> _cleanTitles = {};
  Map<int, String> _normalizedTitles = {};
  Map<int, String> _extraCleanTitles = {};
  Map<int, String> _extraNormalizedTitles = {};

  // Índices invertidos para búsqueda en tiempo real (< 5 ms)
  Map<String, List<int>> _exactTokenIndex = {};
  Map<String, List<int>> _stemTokenIndex = {};
  Map<String, List<int>> _phoneticTokenIndex = {};
  Map<String, List<int>> _titleTokenIndex = {};

  // Índices del Cerebro Semántico Entrenado (MacArthur, Diario Vivir, Plenitud, Ryrie, Wiersbe, LBLA, CFME, Vila-Escuain, NTV, NVI)
  Map<String, List<int>> _conceptTokenIndex = {};
  Map<String, List<int>> _conceptStemIndex = {};
  Map<String, List<int>> _conceptPhoneticIndex = {};
  Map<int, int> _versePageRank = {};
  List<_TrainedTopicChain> _trainedTopics = [];
  Map<String, List<int>> _topicTokenToChainIdx = {};

  // Enciclopedia de Estudios Bíblicos Ordenados (3,066 guías estructuradas)
  List<BibleStudyGuide> _studyGuides = [];
  Map<String, int> _studyGuideByKey = {};
  Map<String, List<int>> _studyTokenToGuideIdx = {};

  // Vocabulario único para corrección difusa (Levenshtein) cuando hay errores de tipeo
  List<String> _vocabulary = [];

  // Palabras vacías (stopwords) en español que no deben dominar el ranking
  static const Set<String> _stopWords = {
    'a', 'al', 'algo', 'algun', 'alguna', 'algunas', 'alguno', 'algunos',
    'ante', 'asi', 'aun', 'bajo', 'cabe', 'cada', 'como', 'con', 'contra',
    'cual', 'cuales', 'cuando', 'de', 'del', 'desde', 'donde', 'dos', 'el',
    'ella', 'ellas', 'ello', 'ellos', 'en', 'entre', 'era', 'erais', 'eran',
    'eras', 'eres', 'es', 'esa', 'esas', 'ese', 'eso', 'esos', 'esta',
    'estaba', 'estaban', 'estais', 'estamos', 'estan', 'estas', 'este',
    'esto', 'estos', 'estoy', 'fue', 'fueron', 'fui', 'fuimos', 'ha',
    'habeis', 'habia', 'habian', 'habias', 'han', 'has', 'hasta', 'hay',
    'he', 'hemos', 'hizo', 'la', 'las', 'le', 'les', 'lo', 'los', 'mas',
    'me', 'mi', 'mis', 'misma', 'mismo', 'muy', 'nada', 'ni', 'no', 'nos',
    'nosotros', 'nuestra', 'nuestras', 'nuestro', 'nuestros', 'o', 'os',
    'otra', 'otras', 'otro', 'otros', 'para', 'pero', 'por', 'porque',
    'pues', 'que', 'quien', 'quienes', 'se', 'sea', 'sean', 'segun', 'ser',
    'sera', 'seran', 'si', 'sido', 'sin', 'sino', 'sobre', 'sois', 'somos',
    'son', 'soy', 'su', 'sus', 'suya', 'suyas', 'suyo', 'suyos', 'tal',
    'tambien', 'tan', 'tanto', 'te', 'ti', 'tiene', 'tienen', 'toda',
    'todas', 'todo', 'todos', 'tu', 'tus', 'un', 'una', 'unas', 'uno',
    'unos', 'usted', 'vosotros', 'vuestra', 'vuestras', 'vuestro', 'vuestros',
    'y', 'ya', 'yo',
  };

  // Lematizador de verbos arcaicos e irregulares propios de la Reina-Valera 1960
  static const Map<String, String> _irregularAndArchaicRoots = {
    // Nacer
    'nacer': 'nac', 'naciere': 'nac', 'nacieres': 'nac', 'nacieren': 'nac',
    'nacido': 'nac', 'nacidos': 'nac', 'nacio': 'nac', 'nace': 'nac',
    'nacen': 'nac', 'nazca': 'nac', 'nacimiento': 'nac',
    // Creer
    'creer': 'cre', 'creyere': 'cre', 'creyeres': 'cre', 'creyeren': 'cre',
    'creed': 'cre', 'creyendo': 'cre', 'creyo': 'cre', 'creyeron': 'cre',
    'cree': 'cre', 'creen': 'cre', 'creais': 'cre', 'creido': 'cre',
    // Pedir
    'pedir': 'ped', 'pidiere': 'ped', 'pidiereis': 'ped', 'pidieren': 'ped',
    'pedid': 'ped', 'pidiendo': 'ped', 'pidio': 'ped', 'pidieron': 'ped',
    'pide': 'ped', 'piden': 'ped', 'pida': 'ped', 'pidais': 'ped',
    // Buscar
    'buscar': 'busc', 'buscareis': 'busc', 'buscare': 'busc', 'buscad': 'busc',
    'buscando': 'busc', 'busco': 'busc', 'buscaron': 'busc', 'busca': 'busc',
    'buscan': 'busc', 'busque': 'busc', 'busquen': 'busc',
    // Decir
    'decir': 'dec', 'dijere': 'dec', 'dijeres': 'dec', 'dijeren': 'dec',
    'decid': 'dec', 'diciendo': 'dec', 'dijo': 'dec', 'dijeron': 'dec',
    'dice': 'dec', 'dicen': 'dec', 'diga': 'dec', 'digais': 'dec', 'dicho': 'dec',
    // Hacer
    'hacer': 'hac', 'hiciere': 'hac', 'hicieres': 'hac', 'hicieren': 'hac',
    'haced': 'hac', 'haciendo': 'hac', 'hizo': 'hac', 'hicieron': 'hac',
    'hace': 'hac', 'hacen': 'hac', 'haga': 'hac', 'hagais': 'hac', 'hecho': 'hac',
    // Tener
    'tener': 'ten', 'tuviere': 'ten', 'tuvieres': 'ten', 'tuvieren': 'ten',
    'tened': 'ten', 'teniendo': 'ten', 'tuvo': 'ten', 'tuvieron': 'ten',
    'tiene': 'ten', 'tienen': 'ten', 'tenga': 'ten', 'tengais': 'ten', 'tengas': 'ten',
    // Venir
    'venir': 'ven', 'viniere': 'ven', 'vinieres': 'ven', 'vinieren': 'ven',
    'venid': 'ven', 'viniendo': 'ven', 'vino': 'ven', 'vinieron': 'ven',
    'viene': 'ven', 'vienen': 'ven', 'venga': 'ven', 'vendra': 'ven',
    // Poder
    'poder': 'pod', 'pudiere': 'pod', 'pudieren': 'pod', 'pudiendo': 'pod',
    'pudo': 'pod', 'pudieron': 'pod', 'puede': 'pod', 'pueden': 'pod',
    'puedo': 'pod', 'pueda': 'pod', 'podais': 'pod', 'podra': 'pod',
    // Querer
    'querer': 'quer', 'quisiere': 'quer', 'quisieres': 'quer', 'quisieren': 'quer',
    'queriendo': 'quer', 'quiso': 'quer', 'quisieron': 'quer', 'quiere': 'quer',
    'quieren': 'quer', 'quiera': 'quer', 'querais': 'quer',
    // Saber
    'saber': 'sab', 'supiere': 'sab', 'supieren': 'sab', 'sabed': 'sab',
    'sabiendo': 'sab', 'supo': 'sab', 'supieron': 'sab', 'sabe': 'sab',
    'saben': 'sab', 'sepa': 'sab', 'sepais': 'sab',
    // Ver
    'ver': 'ver', 'viere': 'ver', 'vieren': 'ver', 'ved': 'ver',
    'viendo': 'ver', 'vio': 'ver', 'vieron': 'ver', 've': 'ver',
    'ven': 'ver', 'vea': 'ver', 'veais': 'ver', 'visto': 'ver',
    // Oír
    'oir': 'oir', 'oyere': 'oir', 'oyeres': 'oir', 'oyeren': 'oir',
    'oid': 'oir', 'oyendo': 'oir', 'oyo': 'oir', 'oyeron': 'oir',
    'oye': 'oir', 'oyen': 'oir', 'oiga': 'oir', 'oigais': 'oir', 'oido': 'oir',
    // Morir / Muerte
    'morir': 'mor', 'muriere': 'mor', 'murieren': 'mor', 'muriendo': 'mor',
    'murio': 'mor', 'murieron': 'mor', 'muere': 'mor', 'mueren': 'mor',
    'muera': 'mor', 'muerto': 'mor', 'muertos': 'mor', 'muerte': 'mor',
    // Dar
    'dar': 'dar', 'diere': 'dar', 'dieres': 'dar', 'dieren': 'dar',
    'dad': 'dar', 'dando': 'dar', 'dio': 'dar', 'dieron': 'dar',
    'da': 'dar', 'dan': 'dar', 'deis': 'dar', 'dado': 'dar', 'dara': 'dar',
    // Poner
    'poner': 'pon', 'pusiere': 'pon', 'pusieren': 'pon', 'poned': 'pon',
    'poniendo': 'pon', 'puso': 'pon', 'pusieron': 'pon', 'pone': 'pon',
    'puesto': 'pon', 'ponga': 'pon',
    // Amar / Amor
    'amar': 'am', 'amare': 'am', 'amares': 'am', 'amaren': 'am',
    'amad': 'am', 'amando': 'am', 'amo': 'am', 'amaron': 'am',
    'ama': 'am', 'aman': 'am', 'ame': 'am', 'ameis': 'am',
    'amado': 'am', 'amados': 'am', 'amor': 'am',
    // Temer / Temor
    'temer': 'tem', 'temiere': 'tem', 'temieren': 'tem', 'temed': 'tem',
    'temiendo': 'tem', 'temio': 'tem', 'temieron': 'tem', 'teme': 'tem',
    'temen': 'tem', 'temas': 'tem', 'temais': 'tem', 'temor': 'tem',
    // Llorar / Llanto
    'llorar': 'llor', 'lloro': 'llor', 'lloraron': 'llor', 'llorando': 'llor',
    'lloraban': 'llor', 'llora': 'llor', 'lloran': 'llor', 'llorad': 'llor',
    'llorareis': 'llor', 'llanto': 'llor',
    // Perdonar / Perdón
    'perdonar': 'perdon', 'perdonado': 'perdon', 'perdonados': 'perdon',
    'perdona': 'perdon', 'perdonad': 'perdon', 'perdono': 'perdon',
    'perdonare': 'perdon', 'perdon': 'perdon',
    // Salvar / Salvación
    'salvar': 'salv', 'salvo': 'salv', 'salvara': 'salv', 'salvado': 'salv',
    'salvacion': 'salv', 'salvador': 'salv', 'salva': 'salv',
    // Nombres propios bíblicos terminados en -s/-a para evitar colisión de raíces (ej. Judas != Judá)
    'judas': 'judas', 'juda': 'juda', 'jesus': 'jesus', 'dios': 'dios',
    'moises': 'moises', 'elias': 'elias', 'isaias': 'isaias', 'jeremias': 'jeremias',
    'zacarias': 'zacarias', 'jonas': 'jonas', 'amos': 'amos', 'oseas': 'oseas',
    'miqueas': 'miqueas', 'sofonias': 'sofonias', 'malaquias': 'malaquias',
    'esdras': 'esdras', 'nehemias': 'nehemias', 'tomas': 'tomas', 'lucas': 'lucas',
    'marcos': 'marcos', 'satanas': 'satanas', 'barrabas': 'barrabas',
    'caifas': 'caifas', 'ananias': 'ananias', 'herodes': 'herodes',
    'silas': 'silas', 'andres': 'andres', 'mesias': 'mesias',
    'genesis': 'genesis', 'apocalipsis': 'apocalipsis',
  };

  // Tesauro Semántico: conecta palabras del español moderno con términos propios de RVR60
  static const Map<String, List<String>> _semanticThesaurus = {
    'paciente': ['sufrido', 'paciencia', 'longanimidad', 'benigno', 'espera'],
    'paciencia': ['paciencia', 'sufrido', 'longanimidad', 'esperanza'],
    'sufrido': ['sufrido', 'paciencia', 'longanimidad'],
    'amable': ['benigno', 'bondad', 'misericordioso', 'afable', 'clemente'],
    'bondad': ['benigno', 'bondad', 'misericordia', 'bueno'],
    'orgullo': ['soberbia', 'soberbio', 'altivo', 'altivez', 'jactancia', 'envanece'],
    'orgulloso': ['soberbio', 'altivo', 'soberbia', 'envanece', 'arrogante'],
    'arrogante': ['soberbio', 'altivo', 'jactancioso', 'envanece'],
    'humilde': ['humilde', 'manso', 'humildad', 'mansedumbre', 'sencillo'],
    'humildad': ['humildad', 'mansedumbre', 'humilde', 'manso'],
    'enojo': ['ira', 'enojo', 'furor', 'airado', 'airarse'],
    'enojado': ['airado', 'ira', 'enojo', 'furor'],
    'rabia': ['ira', 'furor', 'enojo', 'indignacion'],
    'ira': ['ira', 'furor', 'enojo', 'airado'],
    'miedo': ['temor', 'temas', 'temer', 'miedo', 'desmayes', 'espanto', 'cobardia'],
    'asustado': ['temor', 'temas', 'amedrentado', 'espanto', 'turbado'],
    'cobardia': ['cobardia', 'temor', 'miedo', 'desmayes'],
    'temor': ['temor', 'temas', 'temer', 'miedo'],
    'ansiedad': ['afan', 'afanoso', 'afaneis', 'ansiedad', 'solicitud', 'congoja', 'turbado'],
    'preocupacion': ['afan', 'afanoso', 'afaneis', 'ansiedad', 'congoja', 'cuidado'],
    'preocupado': ['afanoso', 'afaneis', 'afan', 'turbado', 'angustiado'],
    'estres': ['afan', 'cargados', 'trabajados', 'angustia', 'fatiga'],
    'afan': ['afan', 'afanoso', 'afaneis', 'ansiedad'],
    'triste': ['triste', 'tristeza', 'abatido', 'afligido', 'quebrantado', 'angustia', 'lloro'],
    'tristeza': ['tristeza', 'afliccion', 'abatido', 'angustia', 'llanto', 'dolor'],
    'deprimido': ['abatido', 'quebrantado', 'afligido', 'angustia', 'desmayado'],
    'depresion': ['abatido', 'afliccion', 'quebrantado', 'angustia', 'espiritu'],
    'soledad': ['solo', 'desamparado', 'abandonado', 'contigo', 'dejare'],
    'solo': ['solo', 'contigo', 'desamparado', 'abandonado'],
    'feliz': ['bienaventurado', 'bienaventurados', 'gozo', 'alegre', 'alegria', 'regocijo'],
    'felicidad': ['gozo', 'alegria', 'bienaventurado', 'bienaventuranza', 'regocijo'],
    'alegria': ['gozo', 'alegria', 'regocijo', 'alegre', 'cantad'],
    'gozo': ['gozo', 'alegria', 'regocijaos', 'regocijo'],
    'cansado': ['trabajados', 'cargados', 'cansado', 'fatigado', 'desfallece', 'descanso'],
    'agotado': ['trabajados', 'cargados', 'fatigado', 'cansado', 'fuerzas'],
    'descanso': ['descanso', 'reposo', 'trabajados', 'cargados', 'paz'],
    'perdon': ['perdon', 'perdonar', 'remision', 'misericordia', 'limpiar', 'pecados'],
    'perdonar': ['perdonar', 'perdon', 'perdonad', 'remision', 'misericordia'],
    'dinero': ['riquezas', 'avaricia', 'plata', 'oro', 'mamon', 'tesoro'],
    'riqueza': ['riquezas', 'rico', 'tesoro', 'abundancia', 'prosperidad'],
    'pobre': ['pobre', 'pobres', 'menesteroso', 'necesitado', 'humilde'],
    'mentira': ['mentira', 'mentiroso', 'engano', 'falso', 'falsedad'],
    'mentiroso': ['mentiroso', 'mentira', 'engano', 'falso'],
    'infierno': ['seol', 'hades', 'infierno', 'fuego', 'azufre', 'condenacion'],
    'ayuda': ['socorro', 'ayuda', 'amparo', 'refugio', 'fortaleza', 'ayudador'],
    'auxilio': ['socorro', 'amparo', 'refugio', 'ayuda', 'librador'],
    'fuerza': ['fuerzas', 'fortaleza', 'esfuerzate', 'poder', 'valiente'],
    'debil': ['debil', 'flaco', 'fuerzas', 'cansado', 'fortaleza'],
    'sabiduria': ['sabiduria', 'sabio', 'entendimiento', 'prudencia', 'inteligencia'],
    'matrimonio': ['marido', 'mujer', 'esposa', 'casados', 'carne'],
    'esposo': ['marido', 'esposo', 'mujer'],
    'esposa': ['mujer', 'esposa', 'marido'],
    'amigo': ['amigo', 'amigos', 'companero', 'hermano'],
    'pecado': ['pecado', 'pecados', 'iniquidad', 'transgresion', 'maldad'],
    'milagro': ['maravillas', 'prodigios', 'senales', 'milagros'],
    'enfermedad': ['enfermedad', 'enfermo', 'dolencia', 'sanar', 'llaga'],
    'sanidad': ['sanar', 'sano', 'llaga', 'curar', 'medicina'],
    'sanar': ['sanar', 'sano', 'curar', 'restaurar', 'llaga'],
    'curar': ['sanar', 'sano', 'curar', 'medicina'],
    'proteger': ['guardar', 'guardara', 'amparo', 'refugio', 'escudo', 'librar'],
    'proteccion': ['amparo', 'refugio', 'escudo', 'abrigo', 'fortaleza', 'guarda'],
    'cuidar': ['guarda', 'guardara', 'cuida', 'pastor', 'sustenta'],
    'ayudar': ['socorro', 'ayuda', 'socorrer', 'sustentar', 'fortalecer'],
    'guiar': ['guiara', 'encaminar', 'senda', 'camino', 'dirigir', 'luz'],
    'perdido': ['perdido', 'extraviado', 'descarriado', 'buscar', 'salvar'],
    'confiar': ['confiad', 'confia', 'confianza', 'esperar', 'fe'],
    'confianza': ['confianza', 'confiad', 'seguridad', 'fe', 'esperanza'],
    'paz': ['paz', 'reposo', 'descanso', 'quietud', 'sosiego'],
    'calma': ['paz', 'quietud', 'sosiego', 'reposo', 'calla'],
    'tranquilo': ['paz', 'reposo', 'quietud', 'confiado'],
    'promesa': ['promesa', 'prometido', 'pacto', 'fiel', 'juramento'],
    'tentacion': ['tentacion', 'tentado', 'prueba', 'lazo', 'escapar'],
    'enemigo': ['enemigos', 'adversario', 'contrario', 'opresor'],
    'familia': ['casa', 'hijos', 'padres', 'familia', 'linaje'],
    'hijos': ['hijos', 'hijo', 'descendencia', 'ninos', 'herencia'],
    'trabajo': ['trabajo', 'obra', 'labor', 'afan', 'manos', 'esfuerzo'],
    'valiente': ['esfuerzate', 'valiente', 'animo', 'aliento', 'fuerte'],
    'animo': ['esfuerzate', 'aliento', 'animo', 'consolacion', 'confortar'],
    'oscuridad': ['tinieblas', 'oscuridad', 'sombra', 'noche', 'luz'],
    'fuerzas': ['fuerzas', 'fortaleza', 'vigor', 'poder', 'esfuerza'],
    'levantar': ['levantara', 'alzar', 'sostener', 'restaurar', 'caido'],
    'caer': ['caer', 'caido', 'tropezar', 'resbalar', 'levantar'],
  };

  // Pasajes célebres y búsquedas icónicas para respuesta inmediata en #1
  static final List<_CuratedPassage> _curatedPassages = [
    _CuratedPassage(
      keywords: ['jesus', 'lloro'],
      ref: packRef(43, 11, 35), // Juan 11:35
      boost: 600.0,
    ),
    _CuratedPassage(
      keywords: ['amor', 'paciente'],
      ref: packRef(46, 13, 4), // 1 Corintios 13:4
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['amor', 'sufrido'],
      ref: packRef(46, 13, 4), // 1 Corintios 13:4
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['jehova', 'pastor', 'nada', 'faltara'],
      ref: packRef(19, 23, 1), // Salmos 23:1
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['todo', 'puedo', 'cristo', 'fortalece'],
      ref: packRef(50, 4, 13), // Filipenses 4:13
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['tal', 'manera', 'amo', 'dios', 'mundo'],
      ref: packRef(43, 3, 16), // Juan 3:16
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['principio', 'creo', 'dios', 'cielos', 'tierra'],
      ref: packRef(1, 1, 1), // Génesis 1:1
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['esfuerzate', 'valiente'],
      ref: packRef(6, 1, 9), // Josué 1:9
      boost: 520.0,
    ),
    _CuratedPassage(
      keywords: ['no', 'temas', 'contigo', 'desmayes'],
      ref: packRef(23, 41, 10), // Isaías 41:10
      boost: 520.0,
    ),
    _CuratedPassage(
      keywords: ['no', 'tengas', 'miedo'],
      ref: packRef(23, 41, 10), // Isaías 41:10
      boost: 520.0,
    ),
    _CuratedPassage(
      keywords: ['hijo', 'prodigo'],
      ref: packRef(42, 15, 11), // Lucas 15:11
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['buen', 'samaritano'],
      ref: packRef(42, 10, 25), // Lucas 10:25
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['padre', 'nuestro', 'cielos'],
      ref: packRef(40, 6, 9), // Mateo 6:9
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['armadura', 'dios'],
      ref: packRef(49, 6, 10), // Efesios 6:10
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['fruto', 'espiritu'],
      ref: packRef(48, 5, 22), // Gálatas 5:22
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['bienaventuranzas'],
      ref: packRef(40, 5, 1), // Mateo 5:1
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['diez', 'mandamientos'],
      ref: packRef(2, 20, 1), // Éxodo 20:1
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['david', 'goliat'],
      ref: packRef(9, 17, 4), // 1 Samuel 17:4
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['lampara', 'pies', 'lumbrera', 'camino'],
      ref: packRef(19, 119, 105), // Salmos 119:105
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['todas', 'cosas', 'ayudan', 'bien'],
      ref: packRef(45, 8, 28), // Romanos 8:28
      boost: 550.0,
    ),
    _CuratedPassage(
      keywords: ['pensamientos', 'paz', 'bien', 'esperais'],
      ref: packRef(24, 29, 11), // Jeremías 29:11
      boost: 520.0,
    ),
    _CuratedPassage(
      keywords: ['clama', 'mi', 'respondere'],
      ref: packRef(24, 33, 3), // Jeremías 33:3
      boost: 520.0,
    ),
    _CuratedPassage(
      keywords: ['camino', 'verdad', 'vida'],
      ref: packRef(43, 14, 6), // Juan 14:6
      boost: 520.0,
    ),
    _CuratedPassage(
      keywords: ['trabajados', 'cargados', 'descansar'],
      ref: packRef(40, 11, 28), // Mateo 11:28
      boost: 520.0,
    ),
    _CuratedPassage(
      keywords: ['naciere', 'agua', 'espiritu'],
      ref: packRef(43, 3, 5), // Juan 3:5
      boost: 520.0,
    ),
  ];

  // Versículos universalmente conocidos (desempate tipo PageRank)
  static final Set<int> _canonicalPopularRefs = {
    packRef(1, 1, 1),
    packRef(1, 1, 27),
    packRef(6, 1, 9),
    packRef(19, 23, 1),
    packRef(19, 23, 4),
    packRef(19, 27, 1),
    packRef(19, 46, 1),
    packRef(19, 51, 10),
    packRef(19, 91, 1),
    packRef(19, 119, 105),
    packRef(19, 121, 1),
    packRef(20, 3, 5),
    packRef(20, 3, 6),
    packRef(20, 4, 23),
    packRef(23, 40, 31),
    packRef(23, 41, 10),
    packRef(23, 53, 5),
    packRef(24, 29, 11),
    packRef(24, 33, 3),
    packRef(40, 5, 3),
    packRef(40, 6, 9),
    packRef(40, 6, 33),
    packRef(40, 11, 28),
    packRef(40, 28, 19),
    packRef(43, 1, 1),
    packRef(43, 1, 12),
    packRef(43, 3, 5),
    packRef(43, 3, 16),
    packRef(43, 8, 32),
    packRef(43, 10, 10),
    packRef(43, 11, 25),
    packRef(43, 11, 35),
    packRef(43, 14, 6),
    packRef(43, 14, 27),
    packRef(43, 16, 33),
    packRef(45, 3, 23),
    packRef(45, 5, 8),
    packRef(45, 6, 23),
    packRef(45, 8, 1),
    packRef(45, 8, 28),
    packRef(45, 8, 31),
    packRef(45, 10, 9),
    packRef(45, 12, 2),
    packRef(46, 10, 13),
    packRef(46, 13, 4),
    packRef(46, 13, 13),
    packRef(47, 5, 17),
    packRef(47, 12, 9),
    packRef(48, 2, 20),
    packRef(48, 5, 22),
    packRef(49, 2, 8),
    packRef(49, 6, 10),
    packRef(49, 6, 11),
    packRef(50, 4, 6),
    packRef(50, 4, 7),
    packRef(50, 4, 8),
    packRef(50, 4, 13),
    packRef(55, 1, 7),
    packRef(55, 3, 16),
    packRef(58, 4, 12),
    packRef(58, 11, 1),
    packRef(58, 12, 2),
    packRef(59, 1, 5),
    packRef(60, 5, 7),
    packRef(62, 1, 9),
    packRef(62, 4, 8),
    packRef(62, 4, 18),
    packRef(66, 3, 20),
    packRef(66, 21, 4),
  };

  static const int _kIndexVersion = 5;
  int _builtIndexVersion = 0;

  bool get isReady => _isInitialized && _builtIndexVersion == _kIndexVersion;

  static int? _parseKeyToPacked(String key) {
    final parts = key.split(':');
    if (parts.length != 3) return null;
    final int book = int.tryParse(parts[0]) ?? 0;
    final int chapter = int.tryParse(parts[1]) ?? 0;
    final int verse = int.tryParse(parts[2]) ?? 0;
    if (book <= 0 || chapter <= 0 || verse <= 0) return null;
    return packRef(book, chapter, verse);
  }

  static int? _parseStudyRefToPacked(String key) {
    final List<String> rangeSplit = key.split('-');
    final List<String> parts = rangeSplit.first.split(':');
    if (parts.length != 3) return null;
    final int book = int.tryParse(parts[0]) ?? 0;
    final int chapter = int.tryParse(parts[1]) ?? 0;
    final int verseFrom = int.tryParse(parts[2]) ?? 0;
    final int verseTo = rangeSplit.length > 1
        ? (int.tryParse(rangeSplit[1]) ?? verseFrom)
        : verseFrom;
    if (book <= 0 || chapter <= 0 || verseFrom <= 0) return null;
    return packStudyRef(book, chapter, verseFrom, verseTo);
  }

  static String _formatTopicDisplayTitle(String rawTopic) {
    String s = rawTopic
        .replaceAll(RegExp(r'\(Ver\s+[^)]+\)', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (s.isEmpty) s = rawTopic.trim();
    if (s == s.toUpperCase() && s.length > 1) {
      final lower = s.toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
    }
    return s;
  }

  /// Construye todo el índice invertido y la enciclopedia de estudios en un Isolate secundario (0 ms de bloqueo en la UI).
  static _BuiltSearchIndex _buildSearchIndexInBackground() {
    final Map<int, String> cleanVerses = {};
    final Map<int, String> normalizedVerses = {};
    final Map<int, String> cleanTitles = {};
    final Map<int, String> normalizedTitles = {};
    final Map<int, String> extraCleanTitles = {};
    final Map<int, String> extraNormalizedTitles = {};
    final Map<String, List<int>> exactTokenIndex = {};
    final Map<String, List<int>> stemTokenIndex = {};
    final Map<String, List<int>> phoneticTokenIndex = {};
    final Map<String, List<int>> titleTokenIndex = {};
    final Map<String, List<int>> conceptTokenIndex = {};
    final Map<String, List<int>> conceptStemIndex = {};
    final Map<String, List<int>> conceptPhoneticIndex = {};
    final Map<int, int> versePageRank = {};
    final List<_TrainedTopicChain> trainedTopics = [];
    final Map<String, List<int>> topicTokenToChainIdx = {};
    final List<BibleStudyGuide> studyGuides = [];
    final Map<String, int> studyGuideByKey = {};
    final Map<String, List<int>> studyTokenToGuideIdx = {};
    final Set<String> vocabSet = {};

    // 1. Indexar títulos de secciones oficiales (rvr60_titles)
    for (final entry in rvr60_titles.entries) {
      final int? packed = _parseKeyToPacked(entry.key);
      if (packed == null) continue;

      final String cleanTitle = _stripTitleHtml(entry.value);
      if (cleanTitle.isEmpty) continue;

      cleanTitles[packed] = cleanTitle;
      final String normTitle = _normalizeText(cleanTitle);
      normalizedTitles[packed] = normTitle;

      final tokens = _extractTokens(normTitle);
      for (final token in tokens) {
        if (token.length < 2 || _stopWords.contains(token)) continue;
        (titleTokenIndex[token] ??= []).add(packed);
        vocabSet.add(token);
        final stem = _stemSpanish(token);
        if (stem != token && stem.length >= 2) {
          (titleTokenIndex[stem] ??= []).add(packed);
        }
        final phon = _phoneticCode(token);
        if (phon.length >= 2) {
          (titleTokenIndex[phon] ??= []).add(packed);
        }
      }
    }

    // 1.B Indexar títulos modernos adicionales de NTV y NVI (trainedExtraTitles)
    for (final entry in trainedExtraTitles.entries) {
      final int? packed = _parseKeyToPacked(entry.key);
      if (packed == null) continue;

      final String cleanTitle = _stripTitleHtml(entry.value);
      if (cleanTitle.isEmpty) continue;

      extraCleanTitles[packed] = cleanTitle;
      final String normTitle = _normalizeText(cleanTitle);
      extraNormalizedTitles[packed] = normTitle;

      final tokens = _extractTokens(normTitle);
      for (final token in tokens) {
        if (token.length < 2 || _stopWords.contains(token)) continue;
        (titleTokenIndex[token] ??= []).add(packed);
        vocabSet.add(token);
        final stem = _stemSpanish(token);
        if (stem != token && stem.length >= 2) {
          (titleTokenIndex[stem] ??= []).add(packed);
        }
        final phon = _phoneticCode(token);
        if (phon.length >= 2) {
          (titleTokenIndex[phon] ??= []).add(packed);
        }
      }
    }

    // 1.C Indexar PageRank Teológico (trainedVersePageRank)
    for (final entry in trainedVersePageRank.entries) {
      final int? packed = _parseKeyToPacked(entry.key);
      if (packed != null) {
        versePageRank[packed] = entry.value;
      }
    }

    // 1.D Indexar Cadenas Temáticas y Doctrinales (LBLA, Concordancia CFME, Vila-Escuain)
    for (final entry in trainedTopicChains.entries) {
      final String displayTitle = _formatTopicDisplayTitle(entry.key);
      final String normTitle = _normalizeText(displayTitle);
      if (normTitle.isEmpty) continue;

      final List<String> titleTokens = _extractTokens(normTitle)
          .where((t) => t.length >= 2 && !_stopWords.contains(t))
          .toList();
      if (titleTokens.isEmpty) continue;

      final List<int> refs = [];
      for (final rawRef in entry.value.split(' ')) {
        if (rawRef.isEmpty) continue;
        final int? packed = _parseKeyToPacked(rawRef);
        if (packed != null) refs.add(packed);
      }
      if (refs.isEmpty) continue;

      final int chainIdx = trainedTopics.length;
      trainedTopics.add(
        _TrainedTopicChain(
          displayTitle: displayTitle,
          normTitle: normTitle,
          titleTokens: titleTokens,
          packedRefs: refs,
        ),
      );

      final Set<String> indexedKeys = {};
      for (final token in titleTokens) {
        vocabSet.add(token);
        if (indexedKeys.add(token)) {
          (topicTokenToChainIdx[token] ??= []).add(chainIdx);
        }
        final String stem = _stemSpanish(token);
        if (stem.length >= 2 && indexedKeys.add(stem)) {
          (topicTokenToChainIdx[stem] ??= []).add(chainIdx);
        }
      }
    }

    // 1.E Indexar Enciclopedia de Estudios Bíblicos Ordenados (trainedStudyGuidesJson)
    try {
      final Map<String, dynamic> decoded =
          jsonDecode(trainedStudyGuidesJson) as Map<String, dynamic>;
      decoded.forEach((key, rawVal) {
        if (rawVal is! Map<String, dynamic>) return;
        final String title = (rawVal['t'] as String?) ?? key;
        final String normTitle = _normalizeText(title);
        final List<String> aliases = ((rawVal['a'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList();
        final String definition = (rawVal['d'] as String?) ?? '';
        final List<String> relatedTopics = ((rawVal['r'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList();

        final List<BibleStudySection> sections = [];
        final Set<int> uniqueVerses = {};
        final List? rawSecs = rawVal['s'] as List?;
        if (rawSecs != null) {
          for (final secObj in rawSecs) {
            if (secObj is! Map<String, dynamic>) continue;
            final String heading = (secObj['heading'] as String?) ?? 'Estudio';
            final List? rawItems = secObj['items'] as List?;
            if (rawItems == null) continue;
            final List<BibleStudyItem> items = [];
            for (final itObj in rawItems) {
              if (itObj is! Map<String, dynamic>) continue;
              final String aspect = (itObj['aspect'] as String?) ?? heading;
              final List? rawRefs = itObj['refs'] as List?;
              if (rawRefs == null) continue;
              final List<int> pRefs = [];
              for (final rStr in rawRefs) {
                final int? p = _parseStudyRefToPacked(rStr.toString());
                if (p != null) {
                  pRefs.add(p);
                  uniqueVerses.add(packRef(unpackBook(p), unpackChapter(p), unpackVerse(p)));
                }
              }
              if (pRefs.isNotEmpty) {
                items.add(BibleStudyItem(aspect: aspect, packedRefs: pRefs));
              }
            }
            if (items.isNotEmpty) {
              sections.add(BibleStudySection(heading: heading, items: items));
            }
          }
        }
        if (sections.isEmpty) return;

        final int guideIdx = studyGuides.length;
        studyGuides.add(
          BibleStudyGuide(
            id: key,
            title: title,
            normTitle: normTitle,
            aliases: aliases,
            definition: definition,
            sections: sections,
            relatedTopics: relatedTopics,
            totalVersesCount: uniqueVerses.length,
          ),
        );

        studyGuideByKey[key] = guideIdx;
        studyGuideByKey[normTitle] = guideIdx;
        for (final al in aliases) {
          studyGuideByKey.putIfAbsent(al, () => guideIdx);
        }

        final Set<String> guideTokens = {
          ..._extractTokens(key),
          ..._extractTokens(normTitle),
          for (final al in aliases) ..._extractTokens(al),
        };
        final Set<String> indexedGuideToks = {};
        for (final gt in guideTokens) {
          if (gt.length < 2 || _stopWords.contains(gt)) continue;
          vocabSet.add(gt);
          if (indexedGuideToks.add(gt)) {
            (studyTokenToGuideIdx[gt] ??= []).add(guideIdx);
          }
          final String gStem = _stemSpanish(gt);
          if (gStem.length >= 2 && indexedGuideToks.add(gStem)) {
            (studyTokenToGuideIdx[gStem] ??= []).add(guideIdx);
          }
        }
      });
    } catch (_) {}

    // 2. Indexar los 31,102 versículos RVR60
    for (final entry in rvr60_verses.entries) {
      final int? packed = _parseKeyToPacked(entry.key);
      if (packed == null) continue;

      final String clean = _stripVerseHtml(entry.value);
      cleanVerses[packed] = clean;

      final String norm = _normalizeText(clean);
      normalizedVerses[packed] = norm;

      final tokens = _extractTokens(norm);
      final Set<String> seenExact = {};
      final Set<String> seenStem = {};
      final Set<String> seenPhon = {};

      for (final token in tokens) {
        if (token.length < 2 || _stopWords.contains(token)) continue;

        if (seenExact.add(token)) {
          (exactTokenIndex[token] ??= []).add(packed);
          vocabSet.add(token);
        }

        final String stem = _stemSpanish(token);
        if (stem.length >= 2 && seenStem.add(stem)) {
          (stemTokenIndex[stem] ??= []).add(packed);
        }

        final String phon = _phoneticCode(token);
        if (phon.length >= 2 && seenPhon.add(phon)) {
          (phoneticTokenIndex[phon] ??= []).add(packed);
        }
      }
    }

    // 3. Indexar Conceptos Destilados de Biblias de Estudio y Versiones Modernas (trainedVerseConcepts)
    for (final entry in trainedVerseConcepts.entries) {
      final int? packed = _parseKeyToPacked(entry.key);
      if (packed == null) continue;

      final List<String> concepts = entry.value.split(' ');
      final Set<String> seenConceptStem = {};
      final Set<String> seenConceptPhon = {};

      for (final token in concepts) {
        if (token.length < 2 || _stopWords.contains(token)) continue;
        (conceptTokenIndex[token] ??= []).add(packed);
        vocabSet.add(token);

        final String stem = _stemSpanish(token);
        if (stem.length >= 2 && seenConceptStem.add(stem)) {
          (conceptStemIndex[stem] ??= []).add(packed);
        }

        final String phon = _phoneticCode(token);
        if (phon.length >= 2 && seenConceptPhon.add(phon)) {
          (conceptPhoneticIndex[phon] ??= []).add(packed);
        }
      }
    }

    return _BuiltSearchIndex(
      cleanVerses: cleanVerses,
      normalizedVerses: normalizedVerses,
      cleanTitles: cleanTitles,
      normalizedTitles: normalizedTitles,
      extraCleanTitles: extraCleanTitles,
      extraNormalizedTitles: extraNormalizedTitles,
      exactTokenIndex: exactTokenIndex,
      stemTokenIndex: stemTokenIndex,
      phoneticTokenIndex: phoneticTokenIndex,
      titleTokenIndex: titleTokenIndex,
      conceptTokenIndex: conceptTokenIndex,
      conceptStemIndex: conceptStemIndex,
      conceptPhoneticIndex: conceptPhoneticIndex,
      versePageRank: versePageRank,
      trainedTopics: trainedTopics,
      topicTokenToChainIdx: topicTokenToChainIdx,
      studyGuides: studyGuides,
      studyGuideByKey: studyGuideByKey,
      studyTokenToGuideIdx: studyTokenToGuideIdx,
      vocabulary: vocabSet.toList(growable: false),
    );
  }

  /// Inicializa todo el motor en un Isolate en segundo plano: 0 ms de bloqueo en el hilo de la pantalla.
  Future<void> ensureInitialized() async {
    if (_isInitialized && _builtIndexVersion == _kIndexVersion) return;
    if (_isInitializing) {
      return _initCompleter!.future;
    }

    _isInitializing = true;
    _isInitialized = false;
    _initCompleter = Completer<void>();

    try {
      final _BuiltSearchIndex built =
          await Isolate.run(_buildSearchIndexInBackground);

      _cleanVerses = built.cleanVerses;
      _normalizedVerses = built.normalizedVerses;
      _cleanTitles = built.cleanTitles;
      _normalizedTitles = built.normalizedTitles;
      _extraCleanTitles = built.extraCleanTitles;
      _extraNormalizedTitles = built.extraNormalizedTitles;
      _exactTokenIndex = built.exactTokenIndex;
      _stemTokenIndex = built.stemTokenIndex;
      _phoneticTokenIndex = built.phoneticTokenIndex;
      _titleTokenIndex = built.titleTokenIndex;
      _conceptTokenIndex = built.conceptTokenIndex;
      _conceptStemIndex = built.conceptStemIndex;
      _conceptPhoneticIndex = built.conceptPhoneticIndex;
      _versePageRank = built.versePageRank;
      _trainedTopics = built.trainedTopics;
      _topicTokenToChainIdx = built.topicTokenToChainIdx;
      _studyGuides = built.studyGuides;
      _studyGuideByKey = built.studyGuideByKey;
      _studyTokenToGuideIdx = built.studyTokenToGuideIdx;
      _vocabulary = built.vocabulary;

      _builtIndexVersion = _kIndexVersion;
      _isInitialized = true;
      _initCompleter!.complete();
    } catch (e, st) {
      if (!(_initCompleter?.isCompleted ?? true)) {
        _initCompleter!.completeError(e, st);
      }
    } finally {
      _isInitializing = false;
    }
  }

  /// Obtiene el texto limpio de un versículo al instante (con fallback directo si el índice aún está construyéndose)
  String getCleanVerseText(int book, int chapter, int verse) {
    final int packed = packRef(book, chapter, verse);
    final cached = _cleanVerses[packed];
    if (cached != null) return cached;
    final raw = rvr60_verses['$book:$chapter:$verse'] ?? '';
    return _stripVerseHtml(raw);
  }

  String? getCleanTitle(int book, int chapter, int verse) {
    final int packed = packRef(book, chapter, verse);
    final cached = _cleanTitles[packed];
    if (cached != null) return cached;
    final raw = rvr60_titles['$book:$chapter:$verse'];
    if (raw != null) {
      final clean = _stripTitleHtml(raw);
      if (clean.isNotEmpty) return clean;
    }
    return _extraCleanTitles[packed];
  }

  /// Obtiene la nota de estudio combinada (MacArthur BEM + Diario Vivir DV) de un versículo
  String? getVerseStudyNote(int book, int chapter, int verse) {
    return trainedVerseStudyNotes['$book:$chapter:$verse'];
  }

  /// Obtiene las notas de estudio de un rango corto de versículos sin duplicar fuentes
  String? getVerseStudyNoteRange(int book, int chapter, int verseFrom, int verseTo) {
    final int safeEnd = verseTo > verseFrom ? (verseTo - verseFrom > 4 ? verseFrom + 4 : verseTo) : verseFrom;
    final List<String> segments = [];
    final Set<String> seen = {};
    for (int v = verseFrom; v <= safeEnd; v++) {
      final String? n = getVerseStudyNote(book, chapter, v);
      if (n == null || n.isEmpty) continue;
      for (final part in n.split(' | ')) {
        final String clean = part.trim();
        if (clean.isNotEmpty && seen.add(clean)) {
          segments.add(clean);
        }
      }
    }
    return segments.isEmpty ? null : segments.join(' | ');
  }

  /// Lista completa de Guías de Estudio indexadas (para el catálogo de la pestaña Estudios)
  List<BibleStudyGuide> getAllStudyGuides() {
    return isReady ? List<BibleStudyGuide>.unmodifiable(_studyGuides) : const [];
  }

  /// Busca una Guía de Estudio Bíblico por título o clave exacta (para navegar entre temas relacionados)
  BibleStudyGuide? getStudyGuideByTitleOrKey(String rawTopic) {
    if (!isReady) return null;
    final String norm = _normalizeText(rawTopic);
    if (norm.isEmpty) return null;
    final int? directIdx = _studyGuideByKey[norm];
    if (directIdx != null && directIdx >= 0 && directIdx < _studyGuides.length) {
      return _studyGuides[directIdx];
    }
    final List<BibleStudyGuide> matches = searchStudyGuides(rawTopic, limit: 1);
    return matches.isNotEmpty ? matches.first : null;
  }

  /// Busca Guías de Estudio Bíblico Ordenadas que correspondan a la consulta del usuario
  List<BibleStudyGuide> searchStudyGuides(String rawQuery, {int limit = 3}) {
    if (!isReady) return [];
    final String trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return [];
    if (RegExp(r'\d').hasMatch(trimmed)) return [];

    final String normQuery = _normalizeText(trimmed);
    if (normQuery.length < 2) return [];

    final List<String> qTokens = _extractTokens(normQuery)
        .where((t) => t.length >= 2 && !_stopWords.contains(t))
        .toList();
    if (qTokens.isEmpty) return [];

    final Map<int, double> guideScores = {};
    final Set<int> candidates = {};

    final int? directIdx = _studyGuideByKey[normQuery];
    if (directIdx != null) {
      candidates.add(directIdx);
    }

    for (final qt in qTokens) {
      final exactHits = _studyTokenToGuideIdx[qt];
      if (exactHits != null) candidates.addAll(exactHits);
      final String qtStem = _stemSpanish(qt);
      if (qtStem != qt) {
        final stemHits = _studyTokenToGuideIdx[qtStem];
        if (stemHits != null) candidates.addAll(stemHits);
      }
      final List<String>? syns =
          _semanticThesaurus[qt] ?? _semanticThesaurus[qtStem];
      if (syns != null) {
        for (final syn in syns) {
          final synHits = _studyTokenToGuideIdx[syn];
          if (synHits != null) candidates.addAll(synHits);
        }
      }
    }

    for (final idx in candidates) {
      final BibleStudyGuide g = _studyGuides[idx];
      double sc = 0.0;

      if (g.id == normQuery || g.normTitle == normQuery) {
        sc += 2400.0;
      } else if (g.aliases.contains(normQuery)) {
        sc += 1900.0;
      } else if (normQuery.length >= 3 &&
          (g.normTitle.startsWith('$normQuery ') ||
              g.id.startsWith('$normQuery '))) {
        sc += 1200.0;
      } else if (normQuery.length >= 4 && g.normTitle.contains(normQuery)) {
        sc += 900.0;
      }

      int matchedToks = 0;
      for (final qt in qTokens) {
        final String qtStem = _stemSpanish(qt);
        bool tokHit = false;
        if (g.normTitle.contains(qt) ||
            (qtStem.length >= 3 && g.normTitle.contains(qtStem))) {
          sc += 280.0;
          tokHit = true;
        } else if (g.aliases.any((al) =>
            al == qt ||
            al.contains(qt) ||
            (qtStem.length >= 3 && al.contains(qtStem)))) {
          sc += 210.0;
          tokHit = true;
        }
        if (tokHit) matchedToks++;
      }

      if (qTokens.length >= 2 && matchedToks < qTokens.length) {
        sc *= 0.35;
      }

      if (sc >= 190.0) {
        if (g.definition.isNotEmpty) sc += 65.0;
        sc += (g.sections.length * 25.0) + (g.totalVersesCount.clamp(0, 25) * 3.0);
        guideScores[idx] = sc;
      }
    }

    if (guideScores.isEmpty) return [];

    final sortedEntries = guideScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedEntries
        .take(limit)
        .map((e) => _studyGuides[e.key])
        .toList();
  }

  static String _stripVerseHtml(String raw) {
    return raw
        .replaceAll(RegExp(r'<f>.*?</f>'), '')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('*', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _stripTitleHtml(String raw) {
    final firstLine = raw.split('\n').first;
    return firstLine
        .replaceAll(RegExp(r'<f>.*?</f>'), '')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('*', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _normalizeText(String input) {
    return removeDiacritics(input.toLowerCase())
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static List<String> _extractTokens(String normalized) {
    if (normalized.isEmpty) return const [];
    return normalized.split(' ').where((t) => t.isNotEmpty).toList();
  }

  /// Lematizador y reductor de raíces para español + castellano bíblico RVR60
  static String _stemSpanish(String word) {
    if (word.length <= 3) return word;

    final directRoot = _irregularAndArchaicRoots[word];
    if (directRoot != null) return directRoot;

    String w = word;

    // Pronombres enclíticos frecuentes en RVR60 (ej. "buscadlo", "oidme", "levantate")
    for (final enclitic in const [
      'ariamos', 'eriamos', 'iriamos', 'andolos', 'iendolos',
      'andolo', 'iendolo', 'adlos', 'edlos', 'idlos', 'adlo', 'edlo', 'idlo',
      'arme', 'arte', 'arse', 'arnos', 'aros', 'arlos', 'arlas', 'arle', 'arlo', 'arla',
      'erme', 'erte', 'erse', 'ernos', 'erlos', 'erle', 'erlo',
      'irme', 'irte', 'irse', 'irnos', 'irlos', 'irle', 'irlo',
    ]) {
      if (w.length > enclitic.length + 2 && w.endsWith(enclitic)) {
        w = w.substring(0, w.length - enclitic.length);
        break;
      }
    }

    final afterEncliticRoot = _irregularAndArchaicRoots[w];
    if (afterEncliticRoot != null) return afterEncliticRoot;

    // Sufijos verbales (incluyendo futuro de subjuntivo -iere/-are/-iereis) y nominales
    const List<String> suffixes = [
      'amientos', 'imientos', 'aciones', 'iciones',
      'amiento', 'imiento', 'abamos', 'ieramos', 'aremos', 'iremos',
      'asteis', 'isteis', 'abais', 'iereis', 'areis', 'ierais',
      'iendo', 'ando', 'aron', 'ieron', 'aban', 'ian', 'iere', 'ieren',
      'ieres', 'are', 'aren', 'ares', 'ase', 'asen', 'iese', 'iesen',
      'anza', 'anzas', 'encia', 'encias', 'mente', 'acion', 'icion',
      'ador', 'adora', 'adores', 'ante', 'antes',
      'ado', 'ada', 'ados', 'adas', 'ido', 'ida', 'idos', 'idas',
      'oso', 'osa', 'osos', 'osas', 'ivo', 'iva',
      'ar', 'er', 'ir', 'ad', 'ed', 'id',
      'es', 'as', 'os', 'an', 'en', 'on', 'o', 'a', 'e',
    ];

    for (final suffix in suffixes) {
      if (w.length - suffix.length >= 3 && w.endsWith(suffix)) {
        final candidate = w.substring(0, w.length - suffix.length);
        return _irregularAndArchaicRoots[candidate] ?? candidate;
      }
    }

    return w;
  }

  /// Clave fonética hispana: unifica b/v, s/c/z, ll/y, h muda, g/j, qu/k/c y letras dobles
  static String _phoneticCode(String word) {
    if (word.isEmpty) return '';
    String s = word.toLowerCase();
    s = s
        .replaceAll('qu', 'k')
        .replaceAll('ce', 'se')
        .replaceAll('ci', 'si')
        .replaceAll('ge', 'je')
        .replaceAll('gi', 'ji')
        .replaceAll('ll', 'y')
        .replaceAll('ch', 'x')
        .replaceAll('h', '')
        .replaceAll('v', 'b')
        .replaceAll('z', 's')
        .replaceAll('c', 'k');

    // Colapsar letras repetidas consecutivas
    final StringBuffer buf = StringBuffer();
    String? prev;
    for (int i = 0; i < s.length; i++) {
      final ch = s[i];
      if (ch != prev) {
        buf.write(ch);
        prev = ch;
      }
    }
    return buf.toString();
  }

  /// Búsqueda maestra híbrida: combina Citas Bíblicas + Títulos + Texto Completo (BM25 + Sinónimos + Fuzzy)
  List<BibleSearchResult> search(
    String rawQuery, {
    SearchScopeFilter scope = SearchScopeFilter.all,
    int? currentBook,
    int limit = 45,
  }) {
    final String trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return const [];

    final List<BibleSearchResult> results = [];
    final Set<int> addedRefs = {};

    // 1. Intentar detectar referencias bíblicas (ej. "juan 3 5", "jn 3.16", "1co 13:4", "sal 23")
    final List<List<int>> refMatches = parseReferenceQuery(trimmed);
    for (int i = 0; i < refMatches.length; i++) {
      final ref = refMatches[i];
      final int b = ref[0];
      final int c = ref[1];
      final int v = ref[2];
      if (!_matchesScope(b, scope, currentBook)) continue;

      final int packed = packRef(b, c, v);
      if (addedRefs.add(packed)) {
        results.add(
          BibleSearchResult(
            book: b,
            chapter: c,
            verse: v,
            verseText: getCleanVerseText(b, c, v),
            sectionTitle: getCleanTitle(b, c, v),
            verseStudyNote: getVerseStudyNote(b, c, v),
            type: SearchResultType.reference,
            score: 10000.0 - (i * 10.0),
            matchedTerms: const [],
          ),
        );
      }
    }

    // 2. Búsqueda de texto completo / conceptos / títulos si el índice está listo
    if (!isReady) {
      ensureInitialized();
      return results;
    }

    final String normalizedQuery = _normalizeText(trimmed);
    final List<String> rawTokens = _extractTokens(normalizedQuery);
    if (rawTokens.isEmpty) return results;

    // Si la consulta es puramente un formato de cita numérica (ej. "juan 3:5" o "1 jn 4:8")
    // y ya devolvió referencias exactas con números, no necesitamos mezclar versículos sueltos
    final bool hasDigits = RegExp(r'\d').hasMatch(trimmed);
    if (hasDigits && refMatches.isNotEmpty) {
      return results.take(limit).toList();
    }

    // Filtramos stopwords, salvo que TODA la consulta sean stopwords (ej. "yo soy el que soy")
    List<String> queryTokens =
        rawTokens.where((t) => !_stopWords.contains(t) && t.length >= 2).toList();
    if (queryTokens.isEmpty) {
      queryTokens = rawTokens.where((t) => t.length >= 2).toList();
    }
    if (queryTokens.isEmpty) return results;

    final Map<int, double> scores = {};
    final Map<int, Set<int>> matchedQueryTermIndices = {};
    final Map<int, String> studyBadges = {};
    final Set<String> highlightWords = {...queryTokens};

    // 2.A Boost para pasajes célebres curados (ej. "jesus lloro", "amor es paciente", "hijo prodigo")
    for (final curated in _curatedPassages) {
      int matchedCurated = 0;
      for (final kw in curated.keywords) {
        final String kwStem = _stemSpanish(kw);
        final String kwPhon = _phoneticCode(kw);
        final bool hit = rawTokens.any((qt) =>
            qt == kw ||
            _stemSpanish(qt) == kwStem ||
            _phoneticCode(qt) == kwPhon ||
            _levenshteinBounded(qt, kw, 1) <= 1);
        if (hit) matchedCurated++;
      }
      if (matchedCurated == curated.keywords.length ||
          (curated.keywords.length >= 3 &&
              matchedCurated >= curated.keywords.length - 1 &&
              queryTokens.length >= 2)) {
        final int book = unpackBook(curated.ref);
        if (_matchesScope(book, scope, currentBook)) {
          scores[curated.ref] = (scores[curated.ref] ?? 0.0) + curated.boost;
        }
      }
    }

    // 2.A-bis Boost directo sobre Títulos de Sección (rvr60_titles y títulos modernos NTV/NVI)
    if (normalizedQuery.length >= 4) {
      void scoreTitleMap(Map<int, String> titleMap, {required bool isExtraModern}) {
        titleMap.forEach((packed, normTitle) {
          final int book = unpackBook(packed);
          if (!_matchesScope(book, scope, currentBook)) return;

          final double scale = isExtraModern ? 0.85 : 1.0;
          bool matched = false;
          if (normTitle == normalizedQuery) {
            scores[packed] = (scores[packed] ?? 0.0) + (1400.0 * scale);
            for (int i = 0; i < queryTokens.length; i++) {
              (matchedQueryTermIndices[packed] ??= {}).add(i);
            }
            matched = true;
          } else if (normTitle.contains(normalizedQuery)) {
            scores[packed] = (scores[packed] ?? 0.0) + (900.0 * scale);
            for (int i = 0; i < queryTokens.length; i++) {
              (matchedQueryTermIndices[packed] ??= {}).add(i);
            }
            matched = true;
          } else if (queryTokens.length >= 2) {
            int titleTokenHits = 0;
            for (int i = 0; i < queryTokens.length; i++) {
              final String qt = queryTokens[i];
              if (normTitle.contains(qt) || normTitle.contains(_stemSpanish(qt))) {
                titleTokenHits++;
                (matchedQueryTermIndices[packed] ??= {}).add(i);
              }
            }
            if (titleTokenHits == queryTokens.length) {
              scores[packed] = (scores[packed] ?? 0.0) + (650.0 * scale);
              matched = true;
            }
          }
          if (matched && isExtraModern && _cleanTitles.containsKey(packed)) {
            final String? extraTitle = _extraCleanTitles[packed];
            if (extraTitle != null) {
              studyBadges[packed] ??= 'Título NTV/NVI: $extraTitle';
            }
          }
        });
      }

      scoreTitleMap(_normalizedTitles, isExtraModern: false);
      scoreTitleMap(_extraNormalizedTitles, isExtraModern: true);
    }

    // 2.A-ter Cadenas Temáticas Entrenadas
    final Set<int> candidateChainIndices = {};
    for (final qt in queryTokens) {
      final exactChains = _topicTokenToChainIdx[qt];
      if (exactChains != null) candidateChainIndices.addAll(exactChains);
      final String qtStem = _stemSpanish(qt);
      if (qtStem != qt) {
        final stemChains = _topicTokenToChainIdx[qtStem];
        if (stemChains != null) candidateChainIndices.addAll(stemChains);
      }
    }

    for (final chainIdx in candidateChainIndices) {
      final _TrainedTopicChain chain = _trainedTopics[chainIdx];
      double topicBoost = 0.0;

      if (chain.normTitle == normalizedQuery ||
          chain.normTitle.startsWith('$normalizedQuery:') ||
          chain.normTitle.startsWith('$normalizedQuery (')) {
        topicBoost = 680.0;
      } else if (queryTokens.length >= 2) {
        int matchedTopicTokens = 0;
        for (final qt in queryTokens) {
          final String qtStem = _stemSpanish(qt);
          if (chain.normTitle.contains(qt) ||
              (qtStem.length >= 3 && chain.normTitle.contains(qtStem))) {
            matchedTopicTokens++;
          }
        }
        if (matchedTopicTokens == queryTokens.length) {
          topicBoost = chain.normTitle.startsWith(queryTokens.first) ? 560.0 : 450.0;
        }
      } else if (queryTokens.length == 1 && chain.titleTokens.isNotEmpty) {
        final String qt = queryTokens.first;
        final String qtStem = _stemSpanish(qt);
        final String firstTopicTok = chain.titleTokens.first;
        if (firstTopicTok == qt || _stemSpanish(firstTopicTok) == qtStem) {
          topicBoost = 460.0 / (1.0 + (chain.titleTokens.length - 1) * 0.35);
        }
      }

      if (topicBoost >= 180.0) {
        final int refsLen = chain.packedRefs.length;
        for (int idx = 0; idx < refsLen; idx++) {
          final int packed = chain.packedRefs[idx];
          final int book = unpackBook(packed);
          if (!_matchesScope(book, scope, currentBook)) continue;

          final double rankDecay = (topicBoost - (idx * 14.0)).clamp(140.0, topicBoost);
          scores[packed] = (scores[packed] ?? 0.0) + rankDecay;
          for (int qIdx = 0; qIdx < queryTokens.length; qIdx++) {
            (matchedQueryTermIndices[packed] ??= {}).add(qIdx);
          }
          studyBadges[packed] ??= 'Estudio: ${chain.displayTitle}';
        }
      }
    }

    // 2.B Evaluar cada token de la consulta (Exacto + Raíz + Fonético + Conceptos Entrenados + Sinónimos RVR60 + Fuzzy)
    // Guardamos el mejor puntaje por (versículo, token de consulta) para evitar que una misma palabra
    // sume 5-6 veces en distintas capas e infle artificialmente un resultado parcial.
    final Map<int, Map<int, double>> perTokenBestScore = {};

    for (int qIdx = 0; qIdx < queryTokens.length; qIdx++) {
      final String token = queryTokens[qIdx];
      final String stem = _stemSpanish(token);
      final String phon = _phoneticCode(token);

      void recordTokenScore(int packed, double pts) {
        final int book = unpackBook(packed);
        if (!_matchesScope(book, scope, currentBook)) return;
        final Map<int, double> tokenMap = perTokenBestScore[packed] ??= {};
        final double prev = tokenMap[qIdx] ?? 0.0;
        if (pts > prev) {
          tokenMap[qIdx] = pts;
        }
        (matchedQueryTermIndices[packed] ??= {}).add(qIdx);
      }

      // 1) Coincidencia en Títulos de Sección (rvr60_titles + NTV/NVI)
      final titleExactHits = _titleTokenIndex[token];
      if (titleExactHits != null) {
        for (final packed in titleExactHits) {
          recordTokenScore(packed, 95.0);
        }
      }
      final titleStemHits = <int>{
        if (stem != token) ...?_titleTokenIndex[stem],
        if (phon != token) ...?_titleTokenIndex[phon],
      };
      for (final packed in titleStemHits) {
        recordTokenScore(packed, 45.0);
      }

      // 2) Coincidencia Exacta en Versículos (con peso IDF: palabras raras valen más)
      final exactHits = _exactTokenIndex[token];
      final Set<int> exactHitSet = exactHits != null ? exactHits.toSet() : const {};
      if (exactHits != null && exactHits.isNotEmpty) {
        final double idfBoost = _computeIdfWeight(exactHits.length);
        for (final packed in exactHits) {
          recordTokenScore(packed, 55.0 * idfBoost);
        }
      }

      // 3) Coincidencia por Raíz / Lema Verbal RVR60 (ej. "nacer" -> "naciere", "llorar" -> "lloró")
      final stemHits = _stemTokenIndex[stem];
      if (stemHits != null && stemHits.isNotEmpty) {
        final double idfBoost = _computeIdfWeight(stemHits.length);
        for (final packed in stemHits) {
          recordTokenScore(packed, 22.0 * idfBoost);
        }
      }

      // 4) Coincidencia Fonética (ej. "jezus yoro" -> "jesús lloró", "vienaventurados")
      final phonHits = _phoneticTokenIndex[phon];
      if (phonHits != null && phonHits.isNotEmpty) {
        final double idfBoost = _computeIdfWeight(phonHits.length);
        for (final packed in phonHits) {
          recordTokenScore(packed, 15.0 * idfBoost);
        }
      }

      // 5) Conceptos Destilados de Biblias de Estudio (MacArthur, Diario Vivir, Plenitud, Ryrie, Wiersbe, NTV, NVI)
      final conceptExact = _conceptTokenIndex[token];
      if (conceptExact != null && conceptExact.isNotEmpty) {
        final double idfBoost = _computeIdfWeight(conceptExact.length);
        for (final packed in conceptExact) {
          recordTokenScore(packed, 42.0 * idfBoost);
          if (!exactHitSet.contains(packed)) {
            studyBadges[packed] ??= 'Concepto de Estudio: $token';
          }
        }
      }
      if (stem != token) {
        final conceptStem = _conceptStemIndex[stem];
        if (conceptStem != null && conceptStem.isNotEmpty) {
          final double idfBoost = _computeIdfWeight(conceptStem.length);
          for (final packed in conceptStem) {
            recordTokenScore(packed, 21.0 * idfBoost);
            if (!exactHitSet.contains(packed)) {
              studyBadges[packed] ??= 'Concepto de Estudio: $token';
            }
          }
        }
      }
      final conceptPhon = _conceptPhoneticIndex[phon];
      if (conceptPhon != null && conceptPhon.isNotEmpty) {
        final double idfBoost = _computeIdfWeight(conceptPhon.length);
        for (final packed in conceptPhon) {
          recordTokenScore(packed, 13.0 * idfBoost);
        }
      }

      // 6) Puente Semántico Español Moderno <-> Español RVR60 (ej. "paciente" -> "sufrido")
      final List<String>? synonyms = _semanticThesaurus[token] ?? _semanticThesaurus[stem];
      if (synonyms != null) {
        for (final syn in synonyms) {
          highlightWords.add(syn);
          final synExact = _exactTokenIndex[syn];
          if (synExact != null) {
            final double idfBoost = _computeIdfWeight(synExact.length);
            for (final packed in synExact) {
              recordTokenScore(packed, 28.0 * idfBoost);
            }
          }
          final String synStem = _stemSpanish(syn);
          final synStemHits = _stemTokenIndex[synStem];
          if (synStemHits != null) {
            final double idfBoost = _computeIdfWeight(synStemHits.length);
            for (final packed in synStemHits) {
              recordTokenScore(packed, 16.0 * idfBoost);
            }
          }
          final synConceptHits = _conceptTokenIndex[syn];
          if (synConceptHits != null) {
            final double idfBoost = _computeIdfWeight(synConceptHits.length);
            for (final packed in synConceptHits) {
              recordTokenScore(packed, 20.0 * idfBoost);
              if (!exactHitSet.contains(packed)) {
                studyBadges[packed] ??= 'Concepto de Estudio: $token';
              }
            }
          }
        }
      }

      // 7) Corrección Difusa (Levenshtein) o Prefijo si el usuario escribió con error tipográfico
      if ((exactHits == null || exactHits.isEmpty) &&
          (stemHits == null || stemHits.isEmpty) &&
          (conceptExact == null || conceptExact.isEmpty) &&
          token.length >= 4) {
        final int maxDist = token.length >= 7 ? 2 : 1;
        int fuzzyMatchedWords = 0;
        for (final vocabWord in _vocabulary) {
          if (vocabWord.startsWith(token)) {
            highlightWords.add(vocabWord);
            final hits = _exactTokenIndex[vocabWord] ?? _conceptTokenIndex[vocabWord];
            if (hits != null) {
              final double idf = _computeIdfWeight(hits.length);
              for (final packed in hits) {
                recordTokenScore(packed, 20.0 * idf);
              }
            }
            if (++fuzzyMatchedWords >= 10) break;
          } else if ((vocabWord.length - token.length).abs() <= maxDist &&
              vocabWord[0] == token[0]) {
            final int dist = _levenshteinBounded(token, vocabWord, maxDist);
            if (dist <= maxDist) {
              highlightWords.add(vocabWord);
              final hits = _exactTokenIndex[vocabWord] ?? _conceptTokenIndex[vocabWord];
              if (hits != null) {
                final double idf = _computeIdfWeight(hits.length);
                final double distFactor = dist == 1 ? 18.0 : 11.0;
                for (final packed in hits) {
                  recordTokenScore(packed, distFactor * idf);
                }
              }
              if (++fuzzyMatchedWords >= 10) break;
            }
          }
        }
      }
    }

    perTokenBestScore.forEach((packed, tokenMap) {
      double sum = 0.0;
      for (final pts in tokenMap.values) {
        sum += pts;
      }
      scores[packed] = (scores[packed] ?? 0.0) + sum;
    });

    if (scores.isEmpty) return results;

    // 2.C Multiplicador por Cobertura de Términos + PageRank Teológico proporcional a la cobertura
    final int totalQueryTerms = queryTokens.length;
    final List<MapEntry<int, double>> prelim = [];

    scores.forEach((packed, baseScore) {
      final int matchedCount = matchedQueryTermIndices[packed]?.length ?? 1;
      final double coverageRatio =
          totalQueryTerms > 1 ? (matchedCount / totalQueryTerms) : 1.0;
      double finalScore = baseScore;

      if (totalQueryTerms > 1) {
        // Gran bonificación exponencial cuando el versículo reúne todos o casi todos los conceptos
        finalScore *= (0.30 + (coverageRatio * coverageRatio * 2.70));
        if (matchedCount == totalQueryTerms) {
          finalScore += 160.0;
        }
      }

      final double authorityScale = coverageRatio * coverageRatio;
      if (_canonicalPopularRefs.contains(packed)) {
        finalScore += 28.0 * authorityScale;
      }

      // Bonificación por Autoridad Teológica escalada por cobertura (evita que versículos famosos
      // con 1 sola coincidencia desplacen versículos que cubren toda la frase)
      final int pr = _versePageRank[packed] ?? 0;
      if (pr > 0) {
        finalScore += pr * 0.85 * authorityScale;
        if (matchedCount == totalQueryTerms) {
          finalScore += pr * 0.65;
        }
      }

      prelim.add(MapEntry(packed, finalScore));
    });

    // Ordenamos los mejores 160 candidatos para aplicar análisis fino de frase exacta y proximidad
    prelim.sort((a, b) => b.value.compareTo(a.value));
    final int topCandidatesCount = prelim.length < 160 ? prelim.length : 160;

    // Precomputar variantes (raíz + sinónimos) por cada token de consulta para proximidad semántica
    final List<Set<String>> queryTokenVariants = queryTokens.map((qt) {
      final Set<String> variants = {qt, _stemSpanish(qt)};
      final List<String>? syns =
          _semanticThesaurus[qt] ?? _semanticThesaurus[_stemSpanish(qt)];
      if (syns != null) {
        for (final s in syns) {
          variants.add(s);
          variants.add(_stemSpanish(s));
        }
      }
      return variants;
    }).toList();

    final List<MapEntry<int, double>> refined = [];
    for (int i = 0; i < topCandidatesCount; i++) {
      final int packed = prelim[i].key;
      double sc = prelim[i].value;

      final String normVerse = _normalizedVerses[packed] ?? '';
      final String? normTitle = _normalizedTitles[packed] ?? _extraNormalizedTitles[packed];

      // Bonificación por Frase Exacta en el versículo o en el título
      if (normalizedQuery.length >= 4) {
        if (normVerse.contains(normalizedQuery)) {
          sc += 280.0;
        }
        if (normTitle != null && normTitle.contains(normalizedQuery)) {
          sc += 310.0;
        }
      }

      // Bonificación por Proximidad por Palabra Real (incluyendo raíces y sinónimos RVR60)
      if (queryTokens.length >= 2 && normVerse.isNotEmpty) {
        final List<String> verseWords = _extractTokens(normVerse);
        final List<List<int>> positionsPerTerm = [];

        for (final variants in queryTokenVariants) {
          final List<int> posList = [];
          for (int wIdx = 0; wIdx < verseWords.length; wIdx++) {
            final String vw = verseWords[wIdx];
            final String vwStem = _stemSpanish(vw);
            if (variants.contains(vw) || variants.contains(vwStem)) {
              posList.add(wIdx);
            }
          }
          if (posList.isNotEmpty) {
            positionsPerTerm.add(posList);
          }
        }

        if (positionsPerTerm.length >= 2) {
          int orderedPairs = 0;
          int tightPairs = 0;
          int nearPairs = 0;
          for (int t = 0; t < positionsPerTerm.length - 1; t++) {
            int bestDist = 9999;
            bool bestOrdered = false;
            for (final p1 in positionsPerTerm[t]) {
              for (final p2 in positionsPerTerm[t + 1]) {
                final int d = (p2 - p1).abs();
                if (d < bestDist || (d == bestDist && p2 > p1)) {
                  bestDist = d;
                  bestOrdered = p2 > p1;
                }
              }
            }
            if (bestOrdered) orderedPairs++;
            if (bestDist <= 2) {
              tightPairs++;
            } else if (bestDist <= 6) {
              nearPairs++;
            }
          }
          sc += (orderedPairs * 38.0) + (tightPairs * 70.0) + (nearPairs * 35.0);
        }
      }

      // Leve preferencia por versículos concisos cuando tienen la misma coincidencia
      if (normVerse.length < 95) {
        sc += 14.0;
      }

      refined.add(MapEntry(packed, sc));
    }

    refined.sort((a, b) => b.value.compareTo(a.value));

    final List<String> matchedTermsList = highlightWords.toList();
    for (final entry in refined) {
      if (results.length >= limit) break;
      final int packed = entry.key;
      if (!addedRefs.add(packed)) continue;

      final int b = unpackBook(packed);
      final int c = unpackChapter(packed);
      final int v = unpackVerse(packed);
      final String? secTitle = getCleanTitle(b, c, v);
      final String? normTitle = _normalizedTitles[packed] ?? _extraNormalizedTitles[packed];

      final bool isTitleHit = normTitle != null &&
          queryTokens.any((qt) =>
              normTitle.contains(qt) || normTitle.contains(_stemSpanish(qt)));

      results.add(
        BibleSearchResult(
          book: b,
          chapter: c,
          verse: v,
          verseText: getCleanVerseText(b, c, v),
          sectionTitle: secTitle,
          studyBadge: studyBadges[packed],
          verseStudyNote: getVerseStudyNote(b, c, v),
          type: isTitleHit
              ? SearchResultType.passageTitle
              : SearchResultType.verseText,
          score: entry.value,
          matchedTerms: matchedTermsList,
        ),
      );
    }

    return results;
  }

  static bool _matchesScope(int book, SearchScopeFilter scope, int? currentBook) {
    switch (scope) {
      case SearchScopeFilter.all:
        return true;
      case SearchScopeFilter.oldTestament:
        return book <= 39;
      case SearchScopeFilter.newTestament:
        return book >= 40;
      case SearchScopeFilter.currentBook:
        return currentBook == null || book == currentBook;
    }
  }

  static double _computeIdfWeight(int docFreq) {
    if (docFreq <= 5) return 3.2;
    if (docFreq <= 25) return 2.6;
    if (docFreq <= 100) return 2.1;
    if (docFreq <= 400) return 1.6;
    if (docFreq <= 1500) return 1.2;
    return 0.85;
  }

  /// Parser universal de citas bíblicas: acepta "juan 3 5", "jn 3:16", "jn3.16", "1co 13,4", "salmos 23", etc.
  List<List<int>> parseReferenceQuery(String rawInput) {
    final List<List<int>> matches = [];
    String clean = removeDiacritics(rawInput.toLowerCase()).trim();
    if (clean.isEmpty) return matches;

    // Normalizar números romanos iniciales ("i juan" -> "1 juan", "ii reyes" -> "2 reyes", "iii juan" -> "3 juan")
    clean = clean
        .replaceFirst(RegExp(r'^iii\s+'), '3 ')
        .replaceFirst(RegExp(r'^ii\s+'), '2 ')
        .replaceFirst(RegExp(r'^i\s+'), '1 ')
        .replaceFirst(RegExp(r'^1ra\s+|^1ro\s+'), '1 ')
        .replaceFirst(RegExp(r'^2da\s+|^2do\s+'), '2 ')
        .replaceFirst(RegExp(r'^3ra\s+|^3ro\s+'), '3 ');

    // Separar letras pegadas a números (ej. "1jn3:16" -> "1 jn 3:16", "jn3 5" -> "jn 3 5")
    clean = clean
        .replaceAllMapped(
          RegExp(r'^([1-3])([a-z])'),
          (m) => '${m.group(1)} ${m.group(2)}',
        )
        .replaceAllMapped(
          RegExp(r'([a-z])(\d)'),
          (m) => '${m.group(1)} ${m.group(2)}',
        );

    // Reemplazar separadores de capítulo/versículo (':', '.', ',', '-') por espacio
    clean = clean
        .replaceAll(RegExp(r'[:.,\-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // Expresión regular: [Prefijo 1-3 opcional] + [Nombre del libro] + [Capítulo opcional] + [Versículo opcional]
    final RegExp refRegex = RegExp(
      r'^([1-3]\s+)?([a-z]+(?:\s+[a-z]+)?)(?:\s+(\d+))?(?:\s+(\d+))?$',
    );
    final match = refRegex.firstMatch(clean);
    if (match == null) return matches;

    final String bookPrefix = (match.group(1) ?? '').trim();
    final String bookWords = (match.group(2) ?? '').trim();
    final String? chapterStr = match.group(3);
    final String? verseStr = match.group(4);

    final String bookQuery =
        bookPrefix.isEmpty ? bookWords : '$bookPrefix $bookWords';
    if (bookQuery.isEmpty) return matches;

    final int? rawChapter =
        chapterStr != null ? int.tryParse(chapterStr) : null;
    final int? rawVerse = verseStr != null ? int.tryParse(verseStr) : null;

    // Buscar libros coincidentes con prioridad: exacto > empieza con > contiene > fonético/difuso
    final List<MapEntry<int, int>> matchedBooks = [];

    for (int i = 1; i <= 66; i++) {
      final String fullBook = removeDiacritics(intToBook[i]!.toLowerCase());
      final String abbrBook = removeDiacritics(
        intToAbreviatura[i]!.toLowerCase().replaceAll('.', ''),
      );

      // Si el usuario especificó un número de libro (1, 2, 3), exigir que coincida
      if (bookPrefix.isNotEmpty && !fullBook.startsWith(bookPrefix)) {
        continue;
      }

      int? priority;
      if (fullBook == bookQuery || abbrBook == bookQuery) {
        priority = 1;
      } else if (fullBook.startsWith(bookQuery) ||
          abbrBook.startsWith(bookQuery)) {
        priority = 2;
      } else if (bookPrefix.isEmpty &&
          fullBook.replaceFirst(RegExp(r'^[1-3]\s+'), '').startsWith(bookQuery)) {
        priority = 3;
      } else if (fullBook.contains(bookQuery)) {
        priority = 4;
      } else if (bookQuery.length >= 3) {
        final String fullNoNum =
            fullBook.replaceFirst(RegExp(r'^[1-3]\s+'), '');
        if (_phoneticCode(fullNoNum).startsWith(_phoneticCode(bookWords)) ||
            _levenshteinBounded(bookWords, fullNoNum, 2) <= 1) {
          priority = 5;
        }
      }

      if (priority != null) {
        matchedBooks.add(MapEntry(i, priority));
      }
    }

    // Si el usuario escribió más de 1 palabra sin números (ej. "jesus lloro" o "hijo prodigo")
    // y ninguna coincide con un libro bíblico real, devolvemos vacío para que actúe el buscador de texto
    if (matchedBooks.isEmpty) return matches;
    if (rawChapter == null && bookWords.contains(' ') && matchedBooks.first.value > 2) {
      return matches;
    }

    matchedBooks.sort((a, b) => a.value.compareTo(b.value));

    for (final entry in matchedBooks) {
      final int bookId = entry.key;
      final int adjustedChapter = rawChapter != null
          ? valuesOfBooksChapterAdjuster(bookId, rawChapter)
          : 1;
      final int adjustedVerse = rawVerse != null
          ? valuesOfBooksVerseAdjuster(bookId, adjustedChapter, rawVerse)
          : 1;
      matches.add([bookId, adjustedChapter, adjustedVerse]);
    }

    return matches;
  }

  /// Distancia de Levenshtein acotada O(N) para tolerancia a errores de escritura
  static int _levenshteinBounded(String s, String t, int maxDist) {
    final int n = s.length;
    final int m = t.length;
    if ((n - m).abs() > maxDist) return maxDist + 1;
    if (s == t) return 0;

    List<int> prev = List<int>.generate(m + 1, (i) => i);
    List<int> curr = List<int>.filled(m + 1, 0);

    for (int i = 1; i <= n; i++) {
      curr[0] = i;
      int minInRow = curr[0];
      final int sChar = s.codeUnitAt(i - 1);

      for (int j = 1; j <= m; j++) {
        final int cost = (sChar == t.codeUnitAt(j - 1)) ? 0 : 1;
        int val = prev[j] + 1;
        final int ins = curr[j - 1] + 1;
        final int sub = prev[j - 1] + cost;
        if (ins < val) val = ins;
        if (sub < val) val = sub;
        curr[j] = val;
        if (val < minInRow) minInRow = val;
      }

      if (minInRow > maxDist) return maxDist + 1;
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }

    return prev[m];
  }
}

class _CuratedPassage {
  final List<String> keywords;
  final int ref;
  final double boost;

  const _CuratedPassage({
    required this.keywords,
    required this.ref,
    required this.boost,
  });
}

class _TrainedTopicChain {
  final String displayTitle;
  final String normTitle;
  final List<String> titleTokens;
  final List<int> packedRefs;

  const _TrainedTopicChain({
    required this.displayTitle,
    required this.normTitle,
    required this.titleTokens,
    required this.packedRefs,
  });
}

class _BuiltSearchIndex {
  final Map<int, String> cleanVerses;
  final Map<int, String> normalizedVerses;
  final Map<int, String> cleanTitles;
  final Map<int, String> normalizedTitles;
  final Map<int, String> extraCleanTitles;
  final Map<int, String> extraNormalizedTitles;
  final Map<String, List<int>> exactTokenIndex;
  final Map<String, List<int>> stemTokenIndex;
  final Map<String, List<int>> phoneticTokenIndex;
  final Map<String, List<int>> titleTokenIndex;
  final Map<String, List<int>> conceptTokenIndex;
  final Map<String, List<int>> conceptStemIndex;
  final Map<String, List<int>> conceptPhoneticIndex;
  final Map<int, int> versePageRank;
  final List<_TrainedTopicChain> trainedTopics;
  final Map<String, List<int>> topicTokenToChainIdx;
  final List<BibleStudyGuide> studyGuides;
  final Map<String, int> studyGuideByKey;
  final Map<String, List<int>> studyTokenToGuideIdx;
  final List<String> vocabulary;

  const _BuiltSearchIndex({
    required this.cleanVerses,
    required this.normalizedVerses,
    required this.cleanTitles,
    required this.normalizedTitles,
    required this.extraCleanTitles,
    required this.extraNormalizedTitles,
    required this.exactTokenIndex,
    required this.stemTokenIndex,
    required this.phoneticTokenIndex,
    required this.titleTokenIndex,
    required this.conceptTokenIndex,
    required this.conceptStemIndex,
    required this.conceptPhoneticIndex,
    required this.versePageRank,
    required this.trainedTopics,
    required this.topicTokenToChainIdx,
    required this.studyGuides,
    required this.studyGuideByKey,
    required this.studyTokenToGuideIdx,
    required this.vocabulary,
  });
}
