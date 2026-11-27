# YHWH — Base de Conocimiento, Arquitectura y Hoja de Ruta

> **Propósito de este documento:** Mantener el contexto técnico completo del proyecto para que cualquier sesión futura en Antigravity pueda retomar el trabajo de forma inmediata, sin perder ningún detalle de arquitectura, decisiones de diseño ni del plan de entrenamiento semántico del buscador.

---

## 1. Resumen de Mejoras Ya Implementadas

### 1.1. Navegación Directa y Exacta a Versículos (`Single-Jump Scroll`)
- **Archivo clave:** `lib/controllers/BiblePageController.dart` (`_computeExactVerseOffset` y `setReferenceSafeScroll`).
- **Cómo funciona:**
  - Se eliminó el bucle antiguo de múltiples saltos animados que causaba decenas de movimientos en pantalla.
  - Antes del layout, se amplía dinámicamente `activeCacheExtent` en función del versículo destino (`(verseNumber + 10) * (fontSize * 24.0) + 1500.0`) y se posiciona en `0.0` para que `RenderSliverList` mida todos los widgets en un solo pase continuo.
  - En el `endOfFrame`, `_computeExactVerseOffset` obtiene mediante `RenderAbstractViewport.maybeOf(renderObject).getOffsetToReveal(renderObject, 0.0)` la coordenada exacta del versículo.
  - Se descuenta `effectiveStatusBar` para que el versículo quede perfectamente alineado debajo de la barra de estado acrílica superior, ocultando el versículo anterior.
  - Si el versículo (distinto del primero) tiene título de sección (`rvr60_titles`), se compensa únicamente el margen blanco superior (`fontHeight + 30.0`) para que el **título de la sección y el versículo buscado** queden visibles y alineados en el tope.

### 1.2. Efecto Visual de Enfoque al Buscar (`_SearchSpotlightDimmer`)
- **Archivos clave:** `lib/widgets/Verse.dart`, `lib/pages/BiblePage.dart`, `lib/controllers/BiblePageController.dart`.
- **Cómo funciona:**
  - En lugar de pintar un fondo de color sobre el versículo buscado (lo cual se confundía con los versículos resaltados por el usuario), se aplica **Atenuación de Contexto (Spotlight)**:
  - Cuando `isSearchFocusActive` es `true`, todos los versículos que **no** son el objetivo (`!isSearchTarget`) se envuelven en `_SearchSpotlightDimmer` (`FadeTransition` en GPU, sin `saveLayer`).
  - **Importante:** Cuando un versículo es el objetivo (`isSearchTarget == true`), **tanto su título de sección (`titleWidget`) como el cuerpo del versículo permanecen al 100% de opacidad** (resaltados y nítidos), mientras el resto del capítulo se atenúa a `0.22` de opacidad y regresa suavemente a `1.0`.
  - **Dónde cambiar la duración del efecto:** En `lib/widgets/Verse.dart`, dentro de `_SearchSpotlightDimmerState.initState()` (`duration: const Duration(milliseconds: 3600)` y los pesos del `TweenSequence`).

### 1.3. Espaciado Inferior Dinámico (`ChapterFooter`)
- **Archivo clave:** `lib/widgets/ChapterFooter.dart`.
- **Cómo funciona:**
  - Calcula dinámicamente el espacio inferior seguro (`MediaQuery.of(context).padding.bottom + CompactCenterFloatFabLocation.kCapsuleBottomMargin + 52.0 + 32.0`) para que la píldora flotante nunca tape el último versículo ni el pie de capítulo al llegar al final del scroll.

### 1.4. Sincronización Instantánea de Resaltados (`HighlighterPage`)
- **Archivos clave:** `lib/controllers/HighlighterPageController.dart`, `lib/controllers/BiblePageController.dart`, `lib/controllers/MainPageController.dart`, `lib/pages/HighlighterPage.dart`.
- **Cómo funciona:**
  - `HighlighterPageController` expone `refreshData()`, que recarga las cajas de Hive (`highlighterBox` y `highlighterOrderBox`), reconstruye `highlights` y `filteredHighlights` respetando los filtros activos y llama a `update()`.
  - `BiblePageController.addToHighlighter` y `removeFromHighlighter` esperan (`await`) la escritura en `HighlighterManager` y disparan `refreshData()`.
  - Cada `CardVerseHightlight` usa `ValueKey('${item.id}_${item.color}_${item.verses.join(",")}')` para que Flutter actualice el estado interno de cada tarjeta al instante.

### 1.5. Motor de Búsqueda Inteligente v1 (`BibleSearchEngine`)
- **Archivo clave:** `lib/classes/BibleSearchEngine.dart`.
- **Arquitectura actual:**
  - Pre-indexación cooperativa en segundo plano (`ensureInitialized()`) al iniciar la app, procesando los `31,102` versículos (`rvr60_verses.dart`) y los títulos de sección (`rvr60_titles.dart`).
  - Empaquetado de referencias en un entero de 32 bits: `packRef(book, chapter, verse) => (book << 16) | (chapter << 8) | verse`.
  - **4 Índices Invertidos en Memoria:**
    1. `_exactTokenIndex`: Palabras normalizadas sin tildes ni signos.
    2. `_stemTokenIndex`: Raíces morfológicas en español + verbos arcaicos de la RVR60 (`naciere -> nac`, `creyere -> cre`, `dijere -> dec`, `buscareis -> busc`, etc.) + protección explícita de nombres propios bíblicos terminados en `-s`/`-a` (`judas`, `juda`, `jesus`, `dios`, `moises`, `elias`, `isaias`, `jeremias`, `zacarias`, `jonas`, `lucas`, `marcos`, `tomas`, `satanas`, `barrabas`, `caifas`, etc.) para evitar colisiones como `judas <-> judá`.
    3. `_phoneticTokenIndex`: Clave fonética española tolerante a errores ortográficos (`b/v`, `c/s/z`, `ll/y`, `h` muda, `g/j`, `qu/k/c`).
    4. `_titleTokenIndex`: Tokens de los encabezados de pericopa (`rvr60_titles.dart`).
  - **Puntuación de Títulos de Sección antes del corte de candidatos (`prelim`):**
    - Se evalúa `_normalizedTitles` directamente para coincidencias exactas (`+1400`), frases contenidas (`+900`) o todos los tokens presentes en el título (`+650`), asegurando que búsquedas como `"muerte de judas"` (Mateo 27:3) o `"hijo prodigo"` (Lucas 15:11) aparezcan en el puesto `#1`.
  - **Parser de Citas Directas:** Reconoce abreviaturas con o sin puntos/espacios (`jn 3 16`, `1 co 13:4`, `sal 23`, `ap 21.4`).

### 1.6. Interfaz Elástica y Accesible de Búsqueda (`ReferencesPage`)
- **Archivos clave:** `lib/pages/ReferencesPage.dart`, `lib/controllers/ReferencesPageController.dart`.
- **Patrón de Accesibilidad (`ReadPreferencesController`):**
  - Toda la pantalla escucha `ReadPreferencesController` (`currentFontSize` de `16 pt` a `36 pt` y `currentFontFamily`) y bloquea el escalado descontrolado del sistema con `TextScaler.noScaling` (mismo patrón elástico de `lib/widgets/ReferenceBottomSheet.dart`).
  - **Tarjetas de Resultados en 3 Filas:**
    - **Fila 1:** `[Ícono] + [Referencia en Expanded + FittedBox(fit: BoxFit.scaleDown, maxLines: 1)] + [Badge AT/NT]`. La referencia jamás se parte en 2 líneas, incluso con la fuente al máximo (`36 pt`).
    - **Fila 2 (cuando hay `sectionTitle`):** Contenedor dedicado de ancho completo con `softWrap: true`, permitiendo leer el 100% del título de la sección sin recortes `"..."`.
    - **Fila 3:** Vista previa del versículo (hasta 4 líneas) con la fuente y tamaño configurados por el usuario y resaltado exacto de los términos buscados.
  - **Selector de 3 Columnas (`Libro · Capítulo · Verso`):** Escala proporcionalmente con `currentFontSize` usando `FittedBox(fit: BoxFit.scaleDown)` para que ninguna celda se corte en tamaños grandes.

---

## 2. Próxima Fase: "Entrenamiento" Teológico y Semántico del Buscador (Estilo IA)

### 2.1. Selección Óptima de Módulos de `ph4.org/b4_1.php?l=es` (Kit Maestro de Entrenamiento)
Tras auditar los 187 módulos en español disponibles en `https://www.ph4.org/b4_1.php?l=es`, estos son los módulos exactos (con su número de fila y sigla en la página) que mayor valor aportan al entrenamiento sin redundancia:

#### A. Comentarios y Biblias de Estudio (`COMMENTARIES`)
1. **Fila #162 — `BEM` (1999) — *Biblia de Estudio de MacArthur*:**
   - **Aporte:** Exégesis profunda, doctrina, teología sistemática y miles de referencias cruzadas versículo por versículo en toda la Biblia.
2. **Fila #154 — `DV` (1960) — *Comentario Diario Vivir*:**
   - **Aporte:** El complemento perfecto de MacArthur. Conecta los versículos con problemas prácticos, emocionales y cotidianos del ser humano (*ansiedad, depresión, matrimonio, perdón, finanzas, crianza, miedo, tentación*).
3. **Fila #156 — `Ryrie-c` (1991) — *Biblia de Estudio Ryrie*:**
   - **Aporte:** Notas doctrinales concisas y precisas de teología sistemática.
4. **Fila #165 — `PL` (1999) — *Comentario Plenitud*:**
   - **Aporte:** Riqueza literaria, estudio de palabras clave y temas de vida espiritual.
5. **Fila #158 — `WEO-ES` (1999) — *Bosquejos Expositivos de la Biblia (Warren Wiersbe)*:**
   - **Aporte:** Frases resumen y bosquejos temáticos por pasaje, ideales para enriquecer la búsqueda por títulos/temas de pericopa.

#### B. Índices de Tópicos, Concordancias Temáticas y Diccionarios (`DICTIONARIES`)
6. **Fila #133 — `LBLA2000` (2000) — *Diccionario Bíblico de las Américas — Índice de Tópicos*:**
   - **Aporte:** Funciona igual que las cadenas temáticas de Thompson: agrupa temas bíblicos y doctrinales con la lista exacta de versículos que tratan cada tópico.
7. **Fila #117 — `CFME` — *Concordancia Ministerios Ebenezer ("Dónde Buscarlo")*:**
   - **Aporte:** Guía temática directa de qué pasajes buscar según el tema o necesidad.
8. **Fila #106 — `NDBI` (1995) — *Nuevo Diccionario Bíblico Vila-Escuain*** *(o Fila #132 `Nelson`)*:
   - **Aporte:** Definiciones teológicas, biografías de personajes y lugares bíblicos con sus citas clave.

#### C. Versiones Modernas para Alineación de Vocabulario (`BIBLE`)
9. **Fila #21 — `NTV` (1996) — *Nueva Traducción Viviente***:
   - **Aporte:** Español actual claro y natural para mapear términos del siglo XXI hacia los versículos equivalentes de la RVR60.
10. **Fila #22 (o #58) — `NVI` — *Nueva Versión Internacional*** *(y opcionalmente Fila #173 `NVI Referencias y notas`)*:
    - **Aporte:** Vocabulario contemporáneo estándar + red adicional de referencias cruzadas.

#### D. Módulos Disponibles en la Carpeta MEGA del Usuario (`https://mega.nz/folder/K48U3aLb#WcYbw4-HNEPrce7QBQVPWg`)
Contiene 60 módulos de e-Sword 11 en formato SQLite3 (`.bbli`, `.cmti`, `.cmtx`, `.dctx`, `.topx`, `.harx`), descargables directamente vía API de MEGA con desencriptación AES:
- **Comentarios clave ya incluidos:**
  - `VD Comentario Biblia Diario Vivir.cmtx` (6.12 MB)
  - `BP Comentario Biblia Plenitud.cmtx` (4.20 MB)
  - `CMH Comentario Mathew Henry.cmtx` (17.47 MB)
  - `02RVR1960x.cmti` (3.09 MB — Referencias cruzadas y notas RVR1960)
  - `02NVI.cmti` (0.75 MB) y `02PDT.cmti` (1.19 MB)
- **Diccionarios, Concordancias y Armonías clave ya incluidos:**
  - `Donde Buscarlo.dctx` (3.84 MB) y `Concordancia.dctx` (5.31 MB)
  - `Certeza.dctx` (19.47 MB — Nuevo Diccionario Bíblico Certeza) y `NELSON-test.dctx` (7.87 MB)
  - `Vine (ESP) AT.dctx` (3.05 MB), `Vine (ESP) NT.dctx` (8.15 MB) y `Strong (Esp) Diccionario Strong en Español.dctx` (3.25 MB)
  - `Armonia Thompson.harx` (0.03 MB), `Armonía Biblia del Diario Vivir.harx` (0.07 MB), `Top Halley Compendio Manual.topx` (0.33 MB)
- **Biblias modernas ya incluidas:**
  - `01NVI.bbli` (8.69 MB), `01PDT.bbli` (9.59 MB), `nblh.bblx` (5.19 MB)

#### E. Módulos Activos en `eswordbibliotecahispana.blogspot.com`
- Varios enlaces antiguos del blog (2017–2019) apuntaban a `bibliotecahispana.com` (dominio caducado), pero esos mismos módulos están activos en `ph4.org` y en la carpeta MEGA.
- **Módulos exclusivos con enlaces activos en Google Drive / MediaFire dentro del blog:**
  - **`BE-EXPOSITOR` (*Biblia de Estudio del Expositor*)**: Enlace Google Drive activo (`1KVKeRQ3jwMV1xkgPKdwgdj2Ray2XaSlN` e-Sword / `1rAGkCytNDec6v5xS3fvbcg6IVjVhNj2c` MySword).
  - **`LBLA` (*La Biblia de las Américas con Notas de Estudio 2000*)**: Enlace Google Drive activo (`147veXDqwwOrThFymv6fTgU9UDF4AJgwo` e-Sword / `1KWJrpDUU3ksTT2jTqX77yh5zW7kkSIhh` MySword).
  - **Libros temáticos doctrinales en MediaFire (autoextraíbles `.exe` con SQLite `.refx` adentro):** *L.S. Chafer - Grandes Temas Bíblicos*, *E. Trenchard - Bosquejos de Doctrina Fundamental*.

---

### 2.2. Los 4 Pilares del Entrenamiento Semántico

#### Pilar 1: Destilación Conceptual de Comentarios (MacArthur `BEM 1999`, etc.)
- **Objetivo:** Que el usuario pueda buscar doctrinas, preguntas teológicas o conceptos modernos cuya palabra exacta no aparece en el texto de la RVR60 (ej. *"Trinidad"*, *"Arrebatamiento / Rapto"*, *"Aborto"*, *"Pecado imperdonable"*, *"Depresión"*, *"Suicidio"*, *"Deidad de Cristo"*).
- **Mecanismo de Entrenamiento:**
  - Un script pre-compilador procesa la tabla `commentaries` de los módulos `.commentaries.SQLite3`.
  - Aplica **BM25 / TF-IDF teológico** sobre el comentario de cada versículo `(book, chapter, verse)`.
  - Extrae los sustantivos, sintagmas doctrinales y conceptos de mayor peso semántico que explican ese versículo.
  - Genera un índice compacto de **Conceptos de Estudio por Versículo** (`_studyConceptIndex`) con pesos diferenciados según si el concepto es el tema central de la nota de MacArthur/Thompson.

#### Pilar 2: Cadenas Temáticas de la Biblia Thompson
- **Objetivo:** Conectar los más de 4,000 temas doctrinales y pastorales de Thompson con sus cadenas de versículos maestros.
- **Mecanismo de Entrenamiento:**
  - Extraer los títulos de cadena y eslabones temáticos de Thompson.
  - Cuando la búsqueda del usuario coincide con un tema de Thompson (ej. *"Perdón"*, *"Ansiedad"*, *"Espíritu Santo"*, *"Mayordomía"*, *"Atributos de Dios"*), impulsar los versículos cabeza de cadena y mostrar en la tarjeta de búsqueda la etiqueta del tema correspondiente.

#### Pilar 3: "PageRank Bíblico" con Grafo de Referencias Cruzadas (`TSK` + Comentarios)
- **Objetivo:** Ordenar los resultados por **autoridad e importancia teológica real** en toda la Biblia.
- **Mecanismo de Entrenamiento:**
  - Construir un grafo dirigido donde cada referencia cruzada (`TSK`, `rvr60_commentaries.dart` y citas dentro de los comentarios de MacArthur/Thompson) es un voto hacia el versículo citado.
  - Ejecutar el algoritmo **PageRank** sobre los `31,102` versículos.
  - Versículos pilares (como `Juan 3:16`, `Romanos 8:28`, `Efesios 2:8-9`, `Isaías 53:5`, `Mateo 28:19`, `1 Corintios 13:4`, `Filipenses 4:6-7`) obtienen un puntaje de autoridad alto que desempata y prioriza los pasajes clave ante cualquier consulta conceptual o por palabra.

#### Pilar 4: Alineación Léxica Español Moderno ↔ RVR60
- **Objetivo:** Permitir que el usuario busque con vocabulario moderno del siglo XXI y encuentre el versículo exacto en la RVR60 aunque la RVR60 use un arcaísmo del siglo XVI.
- **Mecanismo de Entrenamiento:**
  - Comparar versículo por versículo `(book, chapter, verse)` entre RVR60 y versiones contemporáneas (NTV / NVI).
  - Detectar palabras presentes en la versión moderna cuyas raíces no están en el mismo versículo de la RVR60 (ej. *"malos deseos"* ↔ *"concupiscencia"*, *"paciencia"* ↔ *"longanimidad"*, *"borracheras / divisiones"* ↔ *"disensiones / herejías"*).
  - Indexar esos tokens modernos apuntando al versículo RVR60 correspondiente.

---

### 2.3. Detalles Técnicos del Formato MyBible (`ph4.org`)
- **Numeración de Libros en MyBible (`book_number`):**
  - El formato MyBible de `ph4.org` usa múltiplos de 10 para los libros canónicos (igual a como aparecen los enlaces `B:540 4:6` en `lib/bibles/RVR60/rvr60_commentaries.dart`):
    - Antiguo Testamento: `10` (Génesis), `20` (Éxodo), `30` (Levítico) ... hasta `460` (Malaquías, ya que MyBible reserva números intermedios para deuterocanónicos entre `160` y `220` o `460`).
    - Nuevo Testamento: `470` (Mateo), `480` (Marcos), `490` (Lucas), `500` (Juan), `510` (Hechos), `520` (Romanos) ... hasta `730` (Apocalipsis).
  - Nuestro script entrenador incluirá la tabla exacta de conversión `myBibleBookNumber -> yhwhBookNumber (1..66)`.
- **Tablas habituales en `.SQLite3` de MyBible:**
  - En Biblias (`.SQLite3`): tabla `verses (book_number, chapter, verse, text)` y tabla `stories (book_number, chapter, verse, title)`.
  - En Comentarios (`.commentaries.SQLite3`): tabla `commentaries (book_number, chapter_number_from, verse_number_from, chapter_number_to, verse_number_to, marker, text)`.
  - En Referencias Cruzadas (`.xrefs.SQLite3`): tabla `cross_references (book, chapter, verse, verse_end, book_to, chapter_to, verse_to_start, verse_to_end, votes)`.
  - En Diccionarios (`.dictionary.SQLite3`): tabla `dictionary (topic, definition)`.

---

### 2.4. Estado del Entrenamiento Semántico (¡COMPLETADO E INTEGRADO!)
1. **13 Bases de Datos Descargadas y Extraídas en `training_data/` (`56.6 MB` SQLite3, ignoradas en `.gitignore`):**
   - `BEM_MacArthur/BEM-c.commentaries.SQLite3` (`10.66 MB` — *Biblia de Estudio MacArthur 1999*, 16,819 notas exegéticas)
   - `DV_DiarioVivir/DV-c.commentaries.SQLite3` (`6.91 MB` — *Comentario Biblia del Diario Vivir*, 1,255 capítulos desglosados por versículo)
   - `Plenitud/PL-c.commentaries.SQLite3` (`8.53 MB` — *Comentario Biblia Plenitud*, 1,255 capítulos desglosados por versículo)
   - `Ryrie/Ryrie-c.commentaries.SQLite3` (`1.91 MB` — *Biblia de Estudio Ryrie*, 7,918 notas doctrinales)
   - `Wiersbe_Bosquejos/WEO-ES-c.commentaries.SQLite3` (`4.09 MB` — *Bosquejos Expositivos de Warren Wiersbe*)
   - `LBLA2000_Topicos/LBLA2000.dictionary.SQLite3` (`2.62 MB` — *Índice de Tópicos de La Biblia de las Américas*, 921 grandes temas y miles de subtemas)
   - `CFME_DondeBuscarlo/CFME.dictionary.SQLite3` (`2.44 MB` — *Concordancia Temática "Dónde Buscarlo"*, 2,740 entradas)
   - `NDBI_VilaEscuain/NDBI.dictionary.SQLite3` (`6.00 MB` — *Nuevo Diccionario Bíblico Ilustrado Vila-Escuain*, 2,831 artículos)
   - `NTV_Biblia/NTV.SQLite3` (`6.07 MB` — *Nueva Traducción Viviente*, 31,104 versículos + 2,343 títulos modernos) y `NTV.commentaries.SQLite3` (`0.55 MB`)
   - `NVI_Biblia/NVI.SQLite3` (`6.06 MB` — *Nueva Versión Internacional*, 31,102 versículos + 2,930 títulos modernos), `NVI.commentaries.SQLite3` (`0.32 MB`) y `NVI_NotasRef/NVI-c.commentaries.SQLite3` (`0.44 MB`)
2. **Script Pre-Compilador Ejecutable (`training_data/train_search_brain.py`):**
   - Procesa las 13 bases de datos SQLite3 + `rvr60_verses.dart` + `rvr60_titles.dart` + `rvr60_commentaries.dart`.
   - Genera `lib/bibles/RVR60/rvr60_trained_brain.dart` (`2.6 MB`) con 4 mapas constantes:
     - `trainedTopicChains`: `8,202` cadenas temáticas y doctrinales (con resolución híbrida de abreviaturas bíblicas + códigos `B:num`).
     - `trainedExtraTitles`: `2,474` títulos de sección modernos adicionales de NTV y NVI.
     - `trainedVerseConcepts`: `30,953` versículos enriquecidos con conceptos teológicos, pastorales y léxico moderno destilados por TF-IDF.
     - `trainedVersePageRank`: `5,000` versículos clave jerarquizados (`10..100`) por autoridad de referencias cruzadas entrantes en todos los comentarios y diccionarios.
3. **Integración en `BibleSearchEngine.dart` (`_kIndexVersion = 4`), `StudyGuideBottomSheet.dart` y `ReferencesPage.dart`:**
   - **Cero Bloqueo de UI al Abrir la App (`Isolate.run`):** `BibleSearchEngine.ensureInitialized()` ejecuta `_buildSearchIndexInBackground` al 100% en un `Isolate` secundario de Dart con transferencia de memoria constante (`Isolate.exit()`), logrando **0 ms de congelamiento en el hilo principal de la UI**.
   - **Enciclopedia de Estudios Bíblicos Ordenados (`lib/bibles/RVR60/rvr60_study_guides.dart`, generada por `training_data/build_study_guides.py`):**
     - Contiene **`3,066` Guías de Estudio Bíblico Ordenado** (`trainedStudyGuidesJson`) sintetizando el Índice de Tópicos `LBLA2000` (con resolución automática de las 235 redirecciones `(véase X)` como `ANSIEDAD -> CUIDADO (PREOCUPACIÓN)`), la Concordancia `"Dónde Buscarlo"` (`CFME`), el Diccionario `NDBI` Vila-Escuain, y las Biblias de Estudio `MacArthur` (`BEM`) y `Diario Vivir` (`DV`).
     - Contiene **`7,335` Notas de Estudio por Versículo** (`trainedVerseStudyNotes`) con comentarios exegéticos y prácticos de **MacArthur** y **Diario Vivir**.
   - **Experiencia de Investigación y Descubrimiento (`ReferencesPage.dart` + `StudyGuideBottomSheet.dart`):**
     - **Barra de Descubrimiento:** Al abrir el buscador en blanco, muestra píldoras de estudios bíblicos destacados (*Ansiedad, Perdón, Oración, Fe, Espíritu Santo, Matrimonio, Paz, Depresión, Trinidad, Bautismo, Ira, Tentación*).
     - **Ficha Maestra de Estudio Bíblico Ordenado:** Al buscar un tema (ej. *"ansiedad"*), muestra en el tope la ficha del estudio con su definición, puntos clave del bosquejo y botón para abrir la **Guía de Estudio Bíblico Ordenado** (`StudyGuideBottomSheet.showGuide`).
     - **Modal de Estudio Ordenado (`StudyGuideBottomSheet`):** Permite filtrar por sección, leer cada punto del bosquejo con el **texto completo de los versículos RVR60 incrustado**, desplegar el comentario de **MacArthur / Diario Vivir** de cada pasaje, saltar al capítulo en el lector (`Leer cap. ↗`) o navegar entre **Temas Relacionados** con historial de retroceso.
     - **Notas de Estudio en Tarjetas de Versículos:** Los resultados individuales que cuentan con comentario en `trainedVerseStudyNotes` incluyen el botón `Ver comentario de estudio (MacArthur / Diario Vivir)` (`StudyGuideBottomSheet.showVerseNote`).

