import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';

/// Textos de la app en español e inglés.
///
/// Cada texto tiene sus dos versiones juntas, así es fácil ver y corregir la
/// traducción. Uso en widgets: `final s = S.of(context);` → `s.save`.
/// Fuera de widgets (controladores, formatos): `S.current`.
class S {
  const S(this.lang);

  /// `es` o `en`.
  final String lang;

  bool get _en => lang == 'en';
  String _t(String es, String en) => _en ? en : es;

  static const supported = ['es', 'en'];

  /// Idioma del teléfono si es inglés; si no, español.
  static String get deviceLanguage =>
      PlatformDispatcher.instance.locale.languageCode == 'en' ? 'en' : 'es';

  /// Idioma activo (se actualiza al cambiar el de la app).
  static S current = S(deviceLanguage);

  static S of(BuildContext context) =>
      Localizations.of<S>(context, S) ?? current;

  static const LocalizationsDelegate<S> delegate = _SDelegate();

  // ── General ────────────────────────────────────────────────────
  String get cancel => _t('Cancelar', 'Cancel');
  String get save => _t('Guardar', 'Save');
  String get saveChanges => _t('Guardar cambios', 'Save changes');
  String get delete => _t('Eliminar', 'Delete');
  String get close => _t('Cerrar', 'Close');
  String get undo => _t('Deshacer', 'Undo');
  String get total => _t('TOTAL', 'TOTAL');
  String get name => _t('Nombre', 'Name');
  String get email => _t('Correo', 'Email');
  String get password => _t('Contraseña', 'Password');
  String get emailHint => _t('tu@correo.com', 'you@email.com');
  String get category => _t('Categoría', 'Category');
  String get categories => _t('Categorías', 'Categories');
  String get date => _t('Fecha', 'Date');
  String get time => _t('Hora', 'Time');
  String get note => _t('Nota', 'Note');
  String get merchant => _t('Comercio', 'Merchant');
  String get expensesWord => _t('Gastos', 'Expenses');
  String get noCategory => _t('Sin categoría', 'No category');
  String get noMerchant => _t('Sin comercio', 'No merchant');
  String get defaultUserName => _t('Usuario', 'User');
  String get today => _t('Hoy', 'Today');
  String get yesterday => _t('Ayer', 'Yesterday');
  String get thousandShort => _t('mil', 'k');
  String expenseCount(int n) => _en
      ? '$n ${n == 1 ? 'expense' : 'expenses'}'
      : '$n ${n == 1 ? 'gasto' : 'gastos'}';

  // ── Errores ────────────────────────────────────────────────────
  String get errorGeneric => _t(
    'No se pudo completar. Intenta de nuevo.',
    "Couldn't finish that. Try again.",
  );
  String get errorDuplicate =>
      _t('Ya existe un registro igual.', 'That record already exists.');
  String get errorPermission => _t(
    'No tienes permiso para hacer esto.',
    "You don't have permission to do this.",
  );
  String get errorOffline => _t(
    'Sin conexión. Revisa tu internet e intenta de nuevo.',
    'No connection. Check your internet and try again.',
  );
  String get errorConnect => _t(
    'No pudimos conectarnos. Intenta de nuevo.',
    "We couldn't connect. Try again.",
  );

  // ── Navegación ─────────────────────────────────────────────────
  String get navHome => _t('Inicio', 'Home');
  String get navExpenses => _t('Gastos', 'Expenses');
  String get navAssistant => _t('Asistente', 'Assistant');
  String get navProfile => _t('Perfil', 'Profile');
  String get scanReceipt => _t('Escanear recibo', 'Scan receipt');

  // ── Bienvenida y cuenta ────────────────────────────────────────
  String get welcomeTitle1 => _t('Tus gastos,\n', 'Your expenses,\n');
  String get welcomeTitle2 => _t('sin libreta.', 'no notebook.');
  String get welcomeBody => _t(
    'Toma una foto del recibo y listo. GastoSmart lo lee, '
        'lo organiza y te dice en qué se te va la plata.',
    'Snap a photo of the receipt and you are done. GastoSmart reads it, '
        'organizes it and tells you where your money goes.',
  );
  String get createMyAccount => _t('Crear mi cuenta', 'Create my account');
  String get haveAccount => _t('Ya tengo cuenta', 'I have an account');
  String get stampRead => _t('Leído', 'Read');
  String get loginTitle => _t('Hola de nuevo', 'Welcome back');
  String get loginSubtitle => _t(
    'Entra para seguir con tus cuentas al día.',
    'Sign in to keep your spending on track.',
  );
  String get noAccount =>
      _t('¿No tienes cuenta? Crea una', "Don't have an account? Create one");
  String get signIn => _t('Entrar', 'Sign in');
  String get registerTitle => _t('Crea tu cuenta', 'Create your account');
  String get registerSubtitle => _t(
    'Te toma menos de un minuto. Ya vienes con categorías listas.',
    'It takes less than a minute. Categories come ready to use.',
  );
  String get alreadyAccount =>
      _t('¿Ya tienes cuenta? Entra', 'Already have an account? Sign in');
  String get writeYourName => _t('Escribe tu nombre', 'Enter your name');
  String get nameHint => _t('¿Cómo te llamas?', "What's your name?");
  String get minPassword => _t('Mínimo 6 caracteres', 'At least 6 characters');
  String get privacyNote => _t(
    'Tus datos son solo tuyos: nadie más puede verlos.',
    'Your data is yours alone: nobody else can see it.',
  );
  String get createAccount => _t('Crear cuenta', 'Create account');
  String get show => _t('Mostrar', 'Show');
  String get hide => _t('Ocultar', 'Hide');
  String get writeEmail => _t('Escribe tu correo', 'Enter your email');
  String get emailInvalid =>
      _t('Ese correo no parece válido', "That email doesn't look right");
  String get confirmEmail => _t(
    'Te enviamos un correo para confirmar tu cuenta. Ábrelo y luego inicia sesión.',
    'We sent you an email to confirm your account. Open it, then sign in.',
  );
  String get wrongCredentials =>
      _t('Correo o contraseña incorrectos.', 'Wrong email or password.');
  String get emailTaken => _t(
    'Ya existe una cuenta con ese correo.',
    'An account with that email already exists.',
  );
  String get passwordTooShort => _t(
    'La contraseña debe tener al menos 6 caracteres.',
    'Your password must have at least 6 characters.',
  );
  String get emailNotConfirmed => _t(
    'Confirma tu correo antes de iniciar sesión.',
    'Confirm your email before signing in.',
  );
  String get emailNotValid =>
      _t('Ese correo no es válido.', 'That email is not valid.');
  String get signupsClosed => _t(
    'Por ahora no se pueden crear cuentas nuevas.',
    "New accounts can't be created right now.",
  );
  String get tooManyAttempts => _t(
    'Demasiados intentos. Espera un momento e intenta de nuevo.',
    'Too many attempts. Wait a moment and try again.',
  );

  // ── Inicio (panel) ─────────────────────────────────────────────
  String hello(String name) => _t('Hola, $name', 'Hi, $name');
  String get noExpensesMonth =>
      _t('Sin gastos este mes', 'No expenses this month');
  String get noExpensesMonthBody => _t(
    'Escanea un recibo o agrega un gasto para ver tu resumen.',
    'Scan a receipt or add an expense to see your summary.',
  );
  String get addExpense => _t('Agregar gasto', 'Add expense');
  String get whereItWent => _t('¿En qué se fue?', 'Where did it go?');
  String get last6Months => _t('Últimos 6 meses', 'Last 6 months');
  String get recent => _t('Recientes', 'Recent');
  String get seeAll => _t('Ver todos', 'See all');
  String totalOf(String month) => _t('TOTAL DE $month', '$month TOTAL');
  String get perDay => _t('Promedio / día', 'Daily average');
  String get askYourAssistant =>
      _t('Pregúntale a tu asistente', 'Ask your assistant');
  String get assistantPromo => _t(
    'Responde con tus gastos reales, sin hojas de cálculo.',
    'It answers with your real expenses, no spreadsheets.',
  );
  List<String> get dashboardQuestions => _en
      ? const [
          'What do I spend most on?',
          'How am I doing vs last month?',
          'My biggest expense?',
        ]
      : const [
          '¿En qué gasto más?',
          '¿Cómo voy vs el mes pasado?',
          '¿Mi gasto más grande?',
        ];

  // ── Gastos ─────────────────────────────────────────────────────
  String get deleteExpenseQ =>
      _t('¿Eliminar este gasto?', 'Delete this expense?');
  String get canUndoAfter => _t(
    'Podrás deshacerlo justo después.',
    "You'll be able to undo it right after.",
  );
  String get expenseDeleted => _t('Gasto eliminado', 'Expense deleted');
  String get expenseNotFound => _t('Gasto no encontrado', 'Expense not found');
  String get maybeDeleted =>
      _t('Puede que haya sido eliminado.', 'It may have been deleted.');
  String get origin => _t('Registro', 'Entry');
  String get receiptPhoto => _t('Foto del recibo', 'Receipt photo');
  String get manual => _t('Manual', 'Manual');
  String get thanks =>
      _t('*** GRACIAS POR REGISTRAR ***', '*** THANKS FOR LOGGING ***');
  String get stampScanned => _t('Escaneado', 'Scanned');
  String get editExpense => _t('Editar gasto', 'Edit expense');
  String get expenseDate => _t('Fecha del gasto', 'Expense date');
  String get changesSaved => _t('Cambios guardados', 'Changes saved');
  String get expenseSaved => _t('Gasto registrado', 'Expense saved');
  String get couldNotSave =>
      _t('No se pudo guardar. Intenta de nuevo.', "Couldn't save. Try again.");
  String get reviewReceipt => _t('Revisa el recibo', 'Check the receipt');
  String get newExpense => _t('Nuevo gasto', 'New expense');
  String get whereWasIt => _t('¿Dónde fue?', 'Where was it?');
  String get noteOptional => _t('Nota (opcional)', 'Note (optional)');
  String get noteHint =>
      _t('Ej: almuerzo con el equipo', 'E.g. lunch with the team');
  String get saveExpense => _t('Guardar gasto', 'Save expense');
  String get enterAmount => _t('ESCRIBE EL MONTO', 'ENTER THE AMOUNT');
  String amountIn(String currency) =>
      _t('MONTO ($currency)', 'AMOUNT ($currency)');
  String get pickCategory => _t('Elige una categoría', 'Pick a category');
  String get photoSaved => _t('Foto guardada', 'Photo saved');
  String get readByAi => _t('Leído por IA', 'Read by AI');
  String get aiFailed => _t(
    'No pudimos leer el recibo. Completa los datos a mano.',
    "We couldn't read the receipt. Fill in the details by hand.",
  );
  String get checkBeforeSave => _t(
    'Revisa que los datos estén bien antes de guardar.',
    'Check that everything is right before saving.',
  );
  String get exportStatement => _t('Exportar extracto', 'Export statement');
  String get searchHint =>
      _t('Buscar comercio o nota', 'Search merchant or note');
  String get all => _t('Todas', 'All');
  String get nothingHere => _t('Nada por aquí', 'Nothing here');
  String noExpensesIn(String month) =>
      _t('Sin gastos en $month', 'No expenses in $month');
  String get tryOtherFilter =>
      _t('Prueba con otro filtro o búsqueda.', 'Try another filter or search.');
  String get tapOrange => _t(
    'Toca el botón naranja para escanear tu primer recibo.',
    'Tap the orange button to scan your first receipt.',
  );
  String get receiptWord => _t('recibo', 'receipt');

  // ── Ubicación y mapa ───────────────────────────────────────────
  String get location => _t('Ubicación', 'Location');
  String get locationOptional =>
      _t('Ubicación (opcional)', 'Location (optional)');
  String get tapMapToPlace => _t(
    'Toca el mapa para marcar dónde fue.',
    'Tap the map to mark where it was.',
  );
  String get useMyLocation => _t('Usar mi ubicación', 'Use my location');
  String get removeLocation => _t('Quitar', 'Remove');
  String get locationDisabled => _t(
    'Activa la ubicación del teléfono e intenta de nuevo.',
    "Turn on your phone's location and try again.",
  );
  String get locationDenied => _t(
    'Sin permiso de ubicación. Puedes marcar el lugar tocando el mapa.',
    'No location permission. You can mark the place by tapping the map.',
  );
  String get locationUnavailable => _t(
    'No pudimos obtener tu ubicación. Marca el lugar en el mapa.',
    "We couldn't get your location. Mark the place on the map.",
  );
  String get offlineBanner => _t(
    'Sin conexión · mostrando la copia guardada en el teléfono',
    'Offline · showing the copy saved on this phone',
  );
  String get frequentMerchants => _t('Frecuentes', 'Frequent');
  String get expensesMap => _t('Mapa de gastos', 'Expense map');
  String get noLocatedExpenses =>
      _t('Sin gastos en el mapa', 'No expenses on the map');
  String get noLocatedExpensesBody => _t(
    'Al registrar un gasto, marca dónde fue y aparecerá aquí.',
    'When you log an expense, mark where it was and it will show up here.',
  );
  String locatedCount(int n, int total) => _t(
    '$n de $total gastos tienen ubicación',
    '$n of $total expenses have a location',
  );

  // ── Extractos ──────────────────────────────────────────────────
  String get pdfSubtitle => _t(
    'Se descarga para ver, guardar o imprimir',
    'Downloads to view, save or print',
  );
  String get csvSubtitle => _t(
    'Para abrir en Excel o Google Sheets',
    'To open in Excel or Google Sheets',
  );
  String get pdfFailed => _t(
    'No pudimos crear el PDF. Prueba de nuevo.',
    "We couldn't create the PDF. Try again.",
  );
  String get fileFailed => _t(
    'No pudimos crear el archivo. Prueba de nuevo.',
    "We couldn't create the file. Try again.",
  );
  String get allCategories => _t('Todas las categorías', 'All categories');
  String get statementTitle => _t('Extracto de gastos', 'Expense statement');
  String get statementFile => _t('extracto', 'statement');
  String get byCategory => _t('POR CATEGORÍA', 'BY CATEGORY');
  String get noExpensesFilter => _t(
    'No hay gastos con estos filtros.',
    'No expenses match these filters.',
  );
  String get merchantOrNote => _t('Comercio / nota', 'Merchant / note');
  String get amount => _t('Monto', 'Amount');
  String get currencyWord => _t('Moneda', 'Currency');
  String get scannedReceipt => _t('Recibo escaneado', 'Scanned receipt');
  String generatedAt(String date, String time) =>
      _t('Generado el $date a las $time', 'Generated on $date at $time');
  String pageOf(int page, int count) =>
      _t('Página $page de $count', 'Page $page of $count');

  // ── Escanear ───────────────────────────────────────────────────
  String get uploadFailed => _t(
    'No pudimos subir la foto. Prueba de nuevo.',
    "We couldn't upload the photo. Try again.",
  );
  String get goodLight => _t('Buena luz', 'Good light');
  String get fullReceipt => _t('Recibo completo', 'Whole receipt');
  String get holdStill => _t('Sin moverlo', 'Hold still');
  String get takePhoto => _t('Tomar foto', 'Take photo');
  String get pickGallery => _t('Elegir de la galería', 'Choose from gallery');
  String get noReceipt =>
      _t('¿Sin recibo? Escríbelo a mano', 'No receipt? Type it in');
  String get frameReceipt =>
      _t('Encuadra el recibo aquí', 'Frame the receipt here');
  List<String> get scanSteps => _en
      ? const [
          'Reading the receipt…',
          'Looking for the total…',
          'Finding the merchant…',
          'Choosing the category…',
        ]
      : const [
          'Leyendo el recibo…',
          'Buscando el total…',
          'Identificando el comercio…',
          'Eligiendo la categoría…',
        ];
  String get fewSeconds =>
      _t('Solo toma unos segundos', 'It only takes a few seconds');

  // ── Categorías ─────────────────────────────────────────────────
  String get categoriesIntro => _t(
    'Organiza tus gastos como tú los piensas. Toca una para editarla.',
    'Organize your expenses your way. Tap one to edit it.',
  );
  String get newCategory => _t('Nueva categoría', 'New category');
  String get editCategory => _t('Editar categoría', 'Edit category');
  String get createCategory => _t('Crear categoría', 'Create category');
  String expensesThisMonth(int n) => n == 0
      ? noExpensesMonth
      : _t('${expenseCount(n)} este mes', '${expenseCount(n)} this month');
  String get duplicateCategory => _t(
    'Ya tienes una categoría con ese nombre.',
    'You already have a category with that name.',
  );
  String deleteCategoryQ(String name) =>
      _t('¿Eliminar "$name"?', 'Delete "$name"?');
  String get deleteCategoryBody => _t(
    'Los gastos de esta categoría quedarán como "Sin categoría".',
    'Expenses in this category will become "No category".',
  );
  String get categoryHint => _t('Ej: Mascotas', 'E.g. Pets');
  String get color => _t('Color', 'Color');
  String get icon => _t('Ícono', 'Icon');

  /// Nombres de las 7 categorías que se crean por defecto (se guardan en
  /// español en la base de datos y se muestran en el idioma elegido).
  String defaultCategory(String name) {
    if (!_en) return name;
    const en = {
      'Comida': 'Food',
      'Transporte': 'Transport',
      'Hogar': 'Home',
      'Ocio': 'Fun',
      'Salud': 'Health',
      'Educación': 'Education',
      'Otros': 'Other',
    };
    return en[name] ?? name;
  }

  // ── Perfil ─────────────────────────────────────────────────────
  String get yourName => _t('Tu nombre', 'Your name');
  String get currencyIntro => _t(
    'Cambia cómo se muestran los montos. No convierte los valores.',
    "Changes how amounts are shown. It doesn't convert them.",
  );
  String get language => _t('Idioma', 'Language');
  String get languageIntro => _t(
    'Cambia el idioma de toda la app, también el del asistente.',
    'Changes the language of the whole app, including the assistant.',
  );
  String get spanish => 'Español';
  String get english => 'English';
  String languageName(String code) => code == 'en' ? english : spanish;

  /// Nombre y país de la moneda en el idioma activo.
  (String, String) currencyLabel(String code, String name, String country) {
    if (!_en) return (name, country);
    const en = {
      'ARS': ('Argentine peso', 'Argentina'),
      'BOB': ('Boliviano', 'Bolivia'),
      'BRL': ('Brazilian real', 'Brazil'),
      'CLP': ('Chilean peso', 'Chile'),
      'COP': ('Colombian peso', 'Colombia'),
      'CRC': ('Costa Rican colón', 'Costa Rica'),
      'CUP': ('Cuban peso', 'Cuba'),
      'DOP': ('Dominican peso', 'Dominican Republic'),
      'GTQ': ('Quetzal', 'Guatemala'),
      'HNL': ('Lempira', 'Honduras'),
      'MXN': ('Mexican peso', 'Mexico'),
      'NIO': ('Córdoba', 'Nicaragua'),
      'PAB': ('Balboa', 'Panama'),
      'PEN': ('Sol', 'Peru'),
      'PYG': ('Guaraní', 'Paraguay'),
      'UYU': ('Uruguayan peso', 'Uruguay'),
      'VES': ('Bolívar', 'Venezuela'),
      'USD': ('US dollar', 'United States'),
      'EUR': ('Euro', 'European Union'),
    };
    return en[code] ?? (name, country);
  }

  String get signOutQ => _t('¿Cerrar sesión?', 'Sign out?');
  String get signOutBody => _t(
    'Tus gastos quedan guardados en tu cuenta.',
    'Your expenses stay saved in your account.',
  );
  String get signOut => _t('Cerrar sesión', 'Sign out');
  String get profile => _t('Perfil', 'Profile');
  String get scanned => _t('Escaneados', 'Scanned');
  String get scannedReceipts => _t('Recibos escaneados', 'Scanned receipts');
  String get scannedReceiptsHint => _t(
    'Todos tus recibos leídos con IA, de cualquier fecha.',
    'All your receipts read by AI, from any date.',
  );
  String get noScanned =>
      _t('Aún no escaneas recibos', 'No scanned receipts yet');
  String get noScannedBody => _t(
    'Toca el botón naranja del centro para fotografiar un recibo.',
    'Tap the orange button in the middle to photograph a receipt.',
  );
  String get photoInCloudinary =>
      _t('Foto en Cloudinary', 'Photo in Cloudinary');
  String get photoInStorage => _t('Foto guardada', 'Photo saved');
  String get noPhoto => _t('Sin foto', 'No photo');
  String get oldDate => _t('Fecha antigua', 'Old date');
  String oldReceiptDate(String date) => _t(
    'El recibo dice $date. Si lo pagaste hace poco, cambia la fecha; si no, el gasto quedará en ese mes.',
    'The receipt says $date. If you paid it recently, change the date; otherwise the expense will be filed in that month.',
  );
  String get account => _t('Cuenta', 'Account');
  String get organization => _t('Organización', 'Organization');
  String get about => _t('Acerca de', 'About');
  String get version => _t('Versión', 'Version');
  String get data => _t('Datos', 'Data');
  String get sampleData => _t('De ejemplo', 'Sample');

  // ── Asistente ──────────────────────────────────────────────────
  List<String> get assistantSuggestions => _en
      ? const [
          'How much did I spend this month?',
          'Which category do I spend most on?',
          'How much have I spent on Food?',
          'What was my biggest expense?',
          'How am I doing vs last month?',
          "What's my daily average?",
        ]
      : const [
          '¿Cuánto gasté este mes?',
          '¿En qué categoría gasto más?',
          '¿Cuánto llevo en Comida?',
          '¿Cuál fue mi gasto más grande?',
          '¿Cómo voy vs el mes pasado?',
          '¿Cuál es mi promedio diario?',
        ];
  String get assistantSubtitle =>
      _t('Responde con tus gastos reales', 'Answers with your real expenses');
  String get newConversation => _t('Nueva conversación', 'New conversation');
  String assistantHello(String name) => _t(
    'Hola $name,\n¿qué quieres saber\nde tu plata?',
    'Hi $name,\nwhat do you want to know\nabout your money?',
  );
  String get assistantIntro => _t(
    'Pregunta como le preguntarías a un amigo. Uso solo tus gastos '
        'registrados para responder.',
    'Ask like you would ask a friend. I only use your logged expenses '
        'to answer.',
  );
  String get tryWith => _t('Prueba con', 'Try');
  String get askHint => _t('Escribe tu pregunta…', 'Type your question…');
  String get send => _t('Enviar', 'Send');
  String get assistantError => _t(
    'Tuve un problema para responder. Intenta de nuevo en un momento.',
    'I had trouble answering. Try again in a moment.',
  );
}

class _SDelegate extends LocalizationsDelegate<S> {
  const _SDelegate();

  @override
  bool isSupported(Locale locale) => S.supported.contains(locale.languageCode);

  @override
  Future<S> load(Locale locale) async => S.current = S(locale.languageCode);

  @override
  bool shouldReload(_SDelegate old) => false;
}
