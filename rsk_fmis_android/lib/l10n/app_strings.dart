enum AppLang { en, te }

class AppStrings {
  final AppLang lang;
  const AppStrings(this.lang);

  bool get isTe => lang == AppLang.te;
  String t(String en, String te) => isTe ? te : en;

  String get appTitle => t('SSS RSK FMIS', 'శ్రీ సత్యసాయి RSK పశుగ్రాసం');
  String get wordmarkLead => 'RSK-';
  String get wordmarkTail => 'FMIS';
  String get districtSubtitle => t(
        'RSK Fodder Management Information System',
        'రైతు సేవా కేంద్ర పశుగ్రాస నిర్వహణ వ్యవస్థ',
      );
  String get tagline => t(
        'Healthy Livestock · Resilient Villages',
        'ఆరోగ్యకర పశువులు · బలమైన గ్రామాలు',
      );
  String get pilotBanner => t(
        'Pilot mode: offline on this device with sample data. Import the official 348 RSK CSV before district rollout.',
        'పైలట్ మోడ్: నమూనా డేటాతో ఆఫ్‌లైన్ యాప్. జిల్లా స్థాయి అమలుకు ముందు అధికారిక 348 RSK CSV దిగుమతి చేయండి.',
      );

  // Navigation
  String get navDashboard => t('Home', 'హోమ్');
  String get navReports => t('Reports', 'నివేదికలు');
  String get navMandals => t('Mandals', 'మండలాలు');
  String get navVillages => t('Villages', 'గ్రామాలు');
  String get navMore => t('More', 'మరిన్ని');

  // Auth
  String get signIn => t('Sign in', 'సైన్ ఇన్');
  String get signOut => t('Sign out', 'లాగ్ అవుట్');
  String get username => t('Username', 'వినియోగదారు పేరు');
  String get password => t('Password', 'పాస్‌వర్డ్');
  String get demoAccounts => t('Quick pilot sign-in', 'త్వరిత పైలట్ లాగిన్');
  String get loginMissingError => t(
        'Enter both username and password to continue.',
        'కొనసాగడానికి వినియోగదారు పేరు మరియు పాస్‌వర్డ్ నమోదు చేయండి.',
      );
  String get loginInvalidError => t(
        'Incorrect username or password. Check details and try again.',
        'వినియోగదారు పేరు లేదా పాస్‌వర్డ్ తప్పు. వివరాలు తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.',
      );

  // Errors & status copy
  String get exportCsvError => t(
        'Unable to export CSV. Check available storage and try again.',
        'CSV ఎగుమతి చేయలేకపోయాము. నిల్వ స్థలాన్ని తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.',
      );
  String get saveReportError => t(
        'Unable to save report. Check available storage and try again.',
        'నివేదిక సేవ్ చేయలేకపోయాము. నిల్వ స్థలాన్ని తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.',
      );
  String get offlineReady => t('Offline ready', 'ఆఫ్‌లైన్ సిద్ధం');

  // Dashboard
  String get reportingMonth => t('Reporting month', 'నివేదిక నెల');
  String get assignedVillages => t('Assigned villages', 'కేటాయించిన గ్రామాలు');
  String get submitted => t('Submitted', 'సమర్పించినవి');
  String get pending => t('Pending', 'పెండింగ్');
  String get verified => t('Verified', 'ధృవీకరించబడినవి');
  String get adequate => t('Adequate', 'సరిపడా');
  String get needsRevision => t('Needs revision', 'సవరణ అవసరం');
  String get draft => t('Draft', 'ముసాయిదా');
  String get fodderStatus => t('Fodder status', 'పశుగ్రాస స్థితి');
  String get allReports => t('All reports', 'అన్ని నివేదికలు');
  String get alerts => t('Alerts', 'హెచ్చరికలు');
  String get cattleAndBuffalo => t('Cattle & buffaloes', 'ఆవులు & గేదెలు');
  String get sheepAndGoats => t('Sheep & goats', 'గొర్రెలు & మేకలు');
  String get dryFodder => t('Dry fodder (30-day)', 'ఎండు గడ్డి (30 రోజులు)');
  String get greenFodder => t('Green fodder (30-day)', 'పచ్చి గడ్డి (30 రోజులు)');
  String get dryAvailable => t('Dry available', 'లభ్యమైన ఎండు గడ్డి');
  String get dryRequired => t('Dry required', 'అవసరమైన ఎండు గడ్డి');
  String get dryDeficit => t('Dry deficit', 'ఎండు గడ్డి లోటు');
  String get dryGap => t('Dry gap', 'ఎండు గడ్డి తేడా');
  String get greenAvailable => t('Green available', 'లభ్యమైన పచ్చి గడ్డి');
  String get greenRequired => t('Green required', 'అవసరమైన పచ్చి గడ్డి');
  String get greenDeficit => t('Green deficit', 'పచ్చి గడ్డి లోటు');
  String get greenGap => t('Green gap', 'పచ్చి గడ్డి తేడా');
  String get expectedProduction => t('Expected future production', 'ఆశించిన భవిష్యత్ ఉత్పత్తి');
  String get excludedFromStock => t(
        'Excluded from current physical stock',
        'ప్రస్తుత నిల్వలో కలపబడదు',
      );
  String get seedBalance => t('Seed balance', 'విత్తన నిల్వ');
  String get emptyTroughs => t('Empty troughs', 'ఖాళీ తొట్టెలు');
  String get repairTroughs => t('Need repair', 'మరమ్మత్తు అవసరం');
  String get waterFillRate => t('Water fill %', 'నీటి లభ్యత %');
  String get deficitVillages => t('Deficit', 'లోటు');
  String get criticalShortages => t('Critical (<50%)', 'తీవ్ర లోటు (<50%)');
  String get reviewFlags => t('Review flags', 'సమీక్ష ఫ్లాగ్‌లు');
  String get criticalAlerts => t('Alerts requiring action', 'చర్య అవసరమైన హెచ్చరికలు');
  String get monthSummary => t('Monthly summary', 'నెలవారీ సారాంశం');

  // Form sections & buttons
  String get newReport => t('New report', 'కొత్త నివేదిక');
  String get startReport => t('Start report', 'నివేదిక ప్రారంభించు');
  String get editReport => t('Enter village report', 'గ్రామ నివేదిక నమోదు');
  String get formSubtitle => t(
        'Record 30-day fodder stock, seed, and water trough status.',
        '30 రోజుల పశుగ్రాస నిల్వ, విత్తనాలు మరియు నీటి తొట్టెల వివరాలు నమోదు చేయండి.',
      );
  String get secA => t('A. Identity', 'A. గుర్తింపు వివరాలు');
  String get secB => t('B. Livestock', 'B. పశు సంపద');
  String get secC => t('C. Fodder (30-day stock)', 'C. పశుగ్రాసం (30 రోజుల నిల్వ)');
  String get secD => t('D. Cultivation (future)', 'D. పశుగ్రాస సాగు (భవిష్యత్)');
  String get secE => t('E. Seed', 'E. విత్తనాలు');
  String get secF => t('F. Water troughs', 'F. నీటి తొట్టెలు');
  String get secG => t('G. Drought & remarks', 'G. కరువు & వ్యాఖ్యలు');
  String get saveDraft => t('Save draft', 'ముసాయిదా సేవ్');
  String get submitReport => t('Submit report', 'నివేదిక సమర్పించు');
  String get updateReport => t('Update report', 'నివేదిక నవీకరించు');
  String get verifyReport => t('Verify report', 'ధృవీకరించు');
  String get returnForRevision => t('Return for revision', 'సవరణకు తిప్పి పంపు');
  String get clearFilter => t('Clear filters', 'ఫిల్టర్లు క్లియర్');
  String get searchHint => t(
        'Search village, GP, RSK code, or mandal',
        'గ్రామం, GP, RSK కోడ్ లేదా మండలం వెతకండి',
      );

  // Actions & Admin
  String get exportCsv => t('Export CSV', 'CSV ఎగుమతి');
  String get importRskCsv => t('Import RSK CSV', 'RSK CSV దిగుమతి');
  String get manageVillages => t('Manage villages & RSKs', 'గ్రామాలు & RSKల నిర్వహణ');
  String get manageUsers => t('Manage users & roles', 'వినియోగదారుల నిర్వహణ');
  String get language => t('Telugu language (తెలుగు)', 'తెలుగు భాష (Telugu)');
  String get calculationRules => t('Calculation rules & privacy', 'లెక్కింపు నియమాలు & గోప్యత');
  String get serverSync => t('Server sync URL (optional)', 'సర్వర్ సింక్ URL (ఐచ్ఛికం)');
  String get cancel => t('Cancel', 'రద్దు');
  String get close => t('Close', 'మూసివేయి');
  String get deleteAllReports => t('Delete all local reports', 'అన్ని స్థానిక నివేదికలను తొలగించు');

  // Helper pluralization
  String issueCount(int n) => isTe
      ? (n == 1 ? '1 సమస్య' : '$n సమస్యలు')
      : (n == 1 ? '1 issue' : '$n issues');
}
