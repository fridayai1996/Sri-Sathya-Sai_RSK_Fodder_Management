enum AppLang { en, te }

class AppStrings {
  final AppLang lang;
  const AppStrings(this.lang);

  bool get isTe => lang == AppLang.te;
  String t(String en, String te) => isTe ? te : en;

  String get appTitle => t('SSS RSK FMIS', 'శ్రీ సత్యసాయి RSK పశుగ్రాసం');
  String get districtSubtitle => t(
        'Sri Sathya Sai District · Fodder Management',
        'శ్రీ సత్యసాయి జిల్లా · పశుగ్రాస నిర్వహణ',
      );
  String get pilotBanner => t(
        'PILOT · Local offline DB with synthetic sample data. Import official 348 RSK CSV before rollout.',
        'పైలట్ · నమూనా డేటాతో ఆఫ్‌లైన్ యాప్. అధికారిక 348 RSK CSVను దిగుమతి చేయండి.',
      );

  // Navigation
  String get navDashboard => t('Dashboard', 'డ్యాష్‌బోర్డ్');
  String get navReports => t('Reports', 'నివేదికలు');
  String get navMandals => t('Mandals', 'మండలాలు');
  String get navVillages => t('Villages', 'గ్రామాలు');
  String get navMore => t('More', 'మరిన్ని');

  // Auth
  String get signIn => t('Sign In', 'సైన్ ఇన్');
  String get signOut => t('Sign Out', 'లాగ్ అవుట్');
  String get username => t('Username', 'వినియోగదారు పేరు');
  String get password => t('Password', 'పాస్‌వర్డ్');
  String get demoAccounts => t('Quick Demo Sign-in (Pilot)', 'త్వరిత డెమో లాగిన్ (పైలట్)');

  // Dashboard
  String get reportingMonth => t('Reporting Month', 'నెల');
  String get assignedVillages => t('Assigned Villages', 'కేటాయించిన గ్రామాలు');
  String get submitted => t('Submitted', 'సమర్పించినవి');
  String get pending => t('Pending', 'పెండింగ్');
  String get verified => t('Verified', 'ధృవీకరించబడినవి');
  String get needsRevision => t('Needs Revision', 'సవరణ అవసరం');
  String get draft => t('Draft', 'ముసాయిదా');
  String get livestockTotal => t('Livestock', 'పశువులు');
  String get cattleAndBuffalo => t('Cattle & Buffaloes', 'ఆవులు & గేదెలు');
  String get sheepAndGoats => t('Sheep & Goats', 'గొర్రెలు & మేకలు');
  String get dryFodder => t('Dry Fodder (30-day)', 'ఎండు గడ్డి (30 రోజులు)');
  String get greenFodder => t('Green Fodder (30-day)', 'పచ్చి గడ్డి (30 రోజులు)');
  String get dryAvailable => t('Dry Available', 'లభ్యమైన ఎండు గడ్డి');
  String get dryRequired => t('Dry Required', 'అవసరమైన ఎండు గడ్డి');
  String get dryDeficit => t('Dry Deficit', 'ఎండు గడ్డి లోటు');
  String get greenAvailable => t('Green Available', 'లభ్యమైన పచ్చి గడ్డి');
  String get greenRequired => t('Green Required', 'అవసరమైన పచ్చి గడ్డి');
  String get greenDeficit => t('Green Deficit', 'పచ్చి గడ్డి లోటు');
  String get expectedProduction => t('Expected Future Production', 'ఆశించిన భవిష్యత్ ఉత్పత్తి');
  String get excludedFromStock => t(
        'Excluded from current physical stock',
        'ప్రస్తుత నిల్వలో కలపబడదు',
      );
  String get seedBalance => t('Seed Balance', 'విత్తన నిల్వ');
  String get emptyTroughs => t('Empty Troughs', 'ఖాళీ తొట్టెలు');
  String get repairTroughs => t('Need Repair', 'మరమ్మత్తు అవసరం');
  String get waterFillRate => t('Water Fill %', 'నీటి లభ్యత %');
  String get deficitVillages => t('Deficit Villages', 'లోటు గ్రామాలు');
  String get criticalShortages => t('Critical (<50%)', 'తీవ్ర లోటు (<50%)');
  String get reviewFlags => t('Data Review Flags', 'సమీక్ష ఫ్లాగ్‌లు');
  String get criticalAlerts => t('Alerts Requiring Action', 'చర్య అవసరమైన హెచ్చరికలు');

  // Form sections
  String get newReport => t('New Report', 'కొత్త నివేదిక');
  String get editReport => t('Village Fodder Report', 'గ్రామ పశుగ్రాస నివేదిక');
  String get secA => t('A. Identity', 'A. గుర్తింపు వివరాలు');
  String get secB => t('B. Livestock', 'B. పశు సంపద');
  String get secC => t('C. Fodder (30-day Stock)', 'C. పశుగ్రాసం (30 రోజుల నిల్వ)');
  String get secD => t('D. Cultivation (Future)', 'D. పశుగ్రాస సాగు (భవిష్యత్)');
  String get secE => t('E. Seed', 'E. విత్తనాలు');
  String get secF => t('F. Water Troughs', 'F. నీటి తొట్టెలు');
  String get secG => t('G. Drought & Remarks', 'G. కరువు & వ్యాఖ్యలు');
  String get saveDraft => t('Save Draft', 'ముసాయిదా సేవ్');
  String get submitReport => t('Submit Report', 'నివేదిక సమర్పించు');
  String get verifyReport => t('Verify Report', 'ధృవీకరించు');
  String get returnForRevision => t('Return', 'తిప్పి పంపు');

  // Actions
  String get exportCsv => t('Export CSV (Excel Format)', 'CSV ఎగుమతి (ఎక్సెల్)');
  String get importRskCsv => t('Import RSK Master CSV', 'RSK మాస్టర్ CSV దిగుమతి');
  String get manageVillages => t('Manage Villages / RSKs', 'గ్రామాలు / RSKల నిర్వహణ');
  String get manageUsers => t('Manage Users & Roles', 'వినియోగదారుల నిర్వహణ');
  String get language => t('Language / భాష', 'భాష / Language');
  String get calculationRules => t('Calculation Rules & Privacy', 'లెక్కింపు నియమాలు & గోప్యత');
  String get serverSync => t('Optional Server Sync URL', 'సర్వర్ సింక్ URL (ఐచ్ఛికం)');
}
