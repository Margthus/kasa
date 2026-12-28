import 'package:material_ui/material_ui.dart';

part 'strings_tr_en.dart';
part 'strings_eu_west.dart';
part 'strings_eu_east.dart';
part 'strings_mena_asia.dart';

/// KASA'nın 18 arayüz dili (LTR + RTL tam destek).
enum KasaLanguage {
  tr(
    code: 'tr',
    iso639_3: 'tur',
    nativeName: 'Türkçe',
    englishName: 'Turkish',
    shortCode: 'TR',
  ),
  en(
    code: 'en',
    iso639_3: 'eng',
    nativeName: 'English',
    englishName: 'English',
    shortCode: 'EN',
  ),
  es(
    code: 'es',
    iso639_3: 'spa',
    nativeName: 'Español',
    englishName: 'Spanish',
    shortCode: 'ES',
  ),
  fr(
    code: 'fr',
    iso639_3: 'fra',
    nativeName: 'Français',
    englishName: 'French',
    shortCode: 'FR',
  ),
  de(
    code: 'de',
    iso639_3: 'deu',
    nativeName: 'Deutsch',
    englishName: 'German',
    shortCode: 'DE',
  ),
  it(
    code: 'it',
    iso639_3: 'ita',
    nativeName: 'Italiano',
    englishName: 'Italian',
    shortCode: 'IT',
  ),
  pt(
    code: 'pt',
    iso639_3: 'por',
    nativeName: 'Português',
    englishName: 'Portuguese',
    shortCode: 'PT',
  ),
  nl(
    code: 'nl',
    iso639_3: 'nld',
    nativeName: 'Nederlands',
    englishName: 'Dutch',
    shortCode: 'NL',
  ),
  pl(
    code: 'pl',
    iso639_3: 'pol',
    nativeName: 'Polski',
    englishName: 'Polish',
    shortCode: 'PL',
  ),
  uk(
    code: 'uk',
    iso639_3: 'ukr',
    nativeName: 'Українська',
    englishName: 'Ukrainian',
    shortCode: 'UK',
  ),
  ru(
    code: 'ru',
    iso639_3: 'rus',
    nativeName: 'Русский',
    englishName: 'Russian',
    shortCode: 'RU',
  ),
  ar(
    code: 'ar',
    iso639_3: 'ara',
    nativeName: 'العربية',
    englishName: 'Arabic',
    shortCode: 'AR',
    isRtl: true,
  ),
  he(
    code: 'he',
    iso639_3: 'heb',
    nativeName: 'עברית',
    englishName: 'Hebrew',
    shortCode: 'HE',
    isRtl: true,
  ),
  fa(
    code: 'fa',
    iso639_3: 'fas',
    nativeName: 'فارسی',
    englishName: 'Persian',
    shortCode: 'FA',
    isRtl: true,
  ),
  hi(
    code: 'hi',
    iso639_3: 'hin',
    nativeName: 'हिन्दी',
    englishName: 'Hindi',
    shortCode: 'HI',
  ),
  zh(
    code: 'zh',
    iso639_3: 'zho',
    nativeName: '中文',
    englishName: 'Chinese',
    shortCode: 'ZH',
  ),
  ja(
    code: 'ja',
    iso639_3: 'jpn',
    nativeName: '日本語',
    englishName: 'Japanese',
    shortCode: 'JA',
  ),
  ko(
    code: 'ko',
    iso639_3: 'kor',
    nativeName: '한국어',
    englishName: 'Korean',
    shortCode: 'KO',
  );

  const KasaLanguage({
    required this.code,
    required this.iso639_3,
    required this.nativeName,
    required this.englishName,
    required this.shortCode,
    this.isRtl = false,
  });

  final String code;
  final String iso639_3;
  final String nativeName;
  final String englishName;
  final String shortCode;
  final bool isRtl;

  Locale get locale => Locale(code);
  TextDirection get textDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;
}

class AppStrings {
  const AppStrings._({
    required this.dashboardSearchHint,
    required this.dashboardModulesLabel,
    required this.dashboardActiveSystems,
    required this.navHome,
    required this.navAi,
    required this.navMaps,
    required this.navMarket,
    required this.storageBreakdownTitle,
    required this.storageMapsLabel,
    required this.storageOtherLabel,
    required this.storageFreeLabel,
    required this.mostStableLabel,
    required this.settingsTitle,
    required this.appearanceSection,
    required this.languageSection,
    required this.systemInfoSection,
    required this.dbEncryptionTitle,
    required this.searchEngineTitle,
    required this.themeDarkLabel,
    required this.themeOledLabel,
    required this.themeLightLabel,
    required this.marketTitle,
    required this.offlineStorageTitle,
    required this.installedPackagesSummary,
    required this.searchPackagesHint,
    required this.allCategories,
    required this.allLanguages,
    required this.globalLanguage,
    required this.moreLanguages,
    required this.searchLanguageHint,
    required this.catAiModels,
    required this.catKnowledge,
    required this.catVideos,
    required this.catMaps,
    required this.catSurvival,
    required this.sortDefault,
    required this.sortSizeAsc,
    required this.sortSizeDesc,
    required this.noPackagesFound,
    required this.downloadLabel,
    required this.pauseLabel,
    required this.resumeLabel,
    required this.cancelLabel,
    required this.deleteLabel,
    required this.retryLabel,
    required this.installedLabel,
    required this.verifyingSha256,
    required this.deleteDialogTitle,
    required this.cancelAction,
    required this.subAi,
    required this.subKnowledge,
    required this.subMaps,
    required this.subSurvival,
    required this.subVault,
    required this.subMarket,
    // Assistant
    required this.aiUnloadTooltip,
    required this.aiClearChatTooltip,
    required this.aiRefreshTooltip,
    required this.aiLoadButton,
    required this.aiReadyLabel,
    required this.aiRagContext,
    required this.aiReadyPrompt,
    required this.aiAutoLoadPrompt,
    required this.aiThinking,
    required this.aiInputHint,
    required this.aiNoModelTitle,
    required this.aiNoModelSubtitle,
    required this.aiOpenAssetsButton,
    required this.aiImportGgufButton,
    // Global Search
    required this.globalSearchTitle,
    required this.globalSearchHint,
    required this.globalSearchEmpty,
    required this.sourceMapWaypoint,
    required this.sourceKnowledgeDoc,
    // Knowledge Base
    required this.knowledgeSearchHint,
    required this.knowledgeEmptySearch,
    required this.knowledgeEmptyTitle,
    required this.knowledgeEmptySubtitle,
    required this.knowledgeOpenAssetsButton,
    required this.knowledgeImportButton,
    required this.knowledgeAddFab,
    required this.refreshLabel,
    // Survival
    required this.survivalSearchHint,
    required this.survivalEmptySearch,
    required this.survivalEmptyTitle,
    required this.survivalEmptySubtitle,
    required this.survivalDownloadButton,
    required this.survivalChecklistSteps,
    required this.survivalKiwixArchive,
    required this.survivalArticlesWord,
    // Vault
    required this.vaultLockTooltip,
    required this.vaultNewNoteButton,
    required this.vaultSearchHint,
    required this.vaultEmptyNotes,
    required this.vaultSetupPinTitle,
    required this.vaultLockedTitle,
    required this.vaultSetupPinSubtitle,
    required this.vaultLockedSubtitle,
    required this.vaultNewPinHint,
    required this.vaultCreateUnlockButton,
    required this.vaultUnlockButton,
    required this.vaultBiometricButton,
    required this.vaultNewNoteTitle,
    required this.vaultTitleLabel,
    required this.vaultTagsLabel,
    required this.vaultContentLabel,
    required this.saveAction,
    // Maps
    required this.mapsWaypointsTooltip,
    required this.mapsDefaultLayer,
    required this.mapsDefaultLayerSub,
    required this.mapsGpsCopied,
    required this.mapsGpsHint,
    required this.mapsNoWaypoints,
    required this.mapsLayersTitle,
    required this.mapsWaypointNameHint,
    required this.mapsSettingsTitle,
    required this.mapsThemeTitle,
    required this.mapsThemeDark,
    required this.mapsThemeDarkSub,
    required this.mapsThemeLight,
    required this.mapsThemeLightSub,
    // System Manager
    required this.loadingLiveResources,
    required this.activeDownloadsTitle,
    required this.noActiveDownloads,
    // Emergency Quick Tools
    required this.quickToolsLabel,
    required this.toolFlashlight,
    required this.toolCompass,
    required this.toolPhrasebook,
    required this.toolWhistle,
    required this.compassTitle,
    required this.compassNoSensor,
    required this.compassCalibrateHint,
    required this.compassAccuracyHigh,
    required this.compassAccuracyMedium,
    required this.compassAccuracyLow,
    required this.compassLevelLabel,
    required this.phrasebookTitle,
    required this.phrasebookSubtitle,
    required this.phrasebookSearchHint,
    required this.phrasebookTapToSpeak,
    required this.phrasebookTtsMissing,
    required this.phrasebookStopTooltip,
    required this.phraseCatAll,
    required this.phraseCatEmergency,
    required this.phraseCatMedical,
    required this.phraseCatNeeds,
  });

  final String dashboardSearchHint;
  final String dashboardModulesLabel;
  final String dashboardActiveSystems;
  final String navHome;
  final String navAi;
  final String navMaps;
  final String navMarket;
  final String storageBreakdownTitle;
  final String storageMapsLabel;
  final String storageOtherLabel;
  final String storageFreeLabel;
  final String mostStableLabel;
  final String settingsTitle;
  final String appearanceSection;
  final String languageSection;
  final String systemInfoSection;
  final String dbEncryptionTitle;
  final String searchEngineTitle;
  final String themeDarkLabel;
  final String themeOledLabel;
  final String themeLightLabel;
  final String marketTitle;
  final String offlineStorageTitle;
  final String installedPackagesSummary;
  final String searchPackagesHint;
  final String allCategories;
  final String allLanguages;
  final String globalLanguage;
  final String moreLanguages;
  final String searchLanguageHint;
  final String catAiModels;
  final String catKnowledge;
  final String catVideos;
  final String catMaps;
  final String catSurvival;
  final String sortDefault;
  final String sortSizeAsc;
  final String sortSizeDesc;
  final String noPackagesFound;
  final String downloadLabel;
  final String pauseLabel;
  final String resumeLabel;
  final String cancelLabel;
  final String deleteLabel;
  final String retryLabel;
  final String installedLabel;
  final String verifyingSha256;
  final String deleteDialogTitle;
  final String cancelAction;
  final String subAi;
  final String subKnowledge;
  final String subMaps;
  final String subSurvival;
  final String subVault;
  final String subMarket;
  // Assistant
  final String aiUnloadTooltip;
  final String aiClearChatTooltip;
  final String aiRefreshTooltip;
  final String aiLoadButton;
  final String aiReadyLabel;
  final String aiRagContext;
  final String aiReadyPrompt;
  final String aiAutoLoadPrompt;
  final String aiThinking;
  final String aiInputHint;
  final String aiNoModelTitle;
  final String aiNoModelSubtitle;
  final String aiOpenAssetsButton;
  final String aiImportGgufButton;
  // Global Search
  final String globalSearchTitle;
  final String globalSearchHint;
  final String globalSearchEmpty;
  final String sourceMapWaypoint;
  final String sourceKnowledgeDoc;
  // Knowledge Base
  final String knowledgeSearchHint;
  final String knowledgeEmptySearch;
  final String knowledgeEmptyTitle;
  final String knowledgeEmptySubtitle;
  final String knowledgeOpenAssetsButton;
  final String knowledgeImportButton;
  final String knowledgeAddFab;
  final String refreshLabel;
  // Survival
  final String survivalSearchHint;
  final String survivalEmptySearch;
  final String survivalEmptyTitle;
  final String survivalEmptySubtitle;
  final String survivalDownloadButton;
  final String survivalChecklistSteps;
  final String survivalKiwixArchive;
  final String survivalArticlesWord;
  // Vault
  final String vaultLockTooltip;
  final String vaultNewNoteButton;
  final String vaultSearchHint;
  final String vaultEmptyNotes;
  final String vaultSetupPinTitle;
  final String vaultLockedTitle;
  final String vaultSetupPinSubtitle;
  final String vaultLockedSubtitle;
  final String vaultNewPinHint;
  final String vaultCreateUnlockButton;
  final String vaultUnlockButton;
  final String vaultBiometricButton;
  final String vaultNewNoteTitle;
  final String vaultTitleLabel;
  final String vaultTagsLabel;
  final String vaultContentLabel;
  final String saveAction;
  // Maps
  final String mapsWaypointsTooltip;
  final String mapsDefaultLayer;
  final String mapsDefaultLayerSub;
  final String mapsGpsCopied;
  final String mapsGpsHint;
  final String mapsNoWaypoints;
  final String mapsLayersTitle;
  final String mapsWaypointNameHint;
  final String mapsSettingsTitle;
  final String mapsThemeTitle;
  final String mapsThemeDark;
  final String mapsThemeDarkSub;
  final String mapsThemeLight;
  final String mapsThemeLightSub;
  // System Manager
  final String loadingLiveResources;
  final String activeDownloadsTitle;
  final String noActiveDownloads;
  // Emergency Quick Tools
  final String quickToolsLabel;
  final String toolFlashlight;
  final String toolCompass;
  final String toolPhrasebook;
  final String toolWhistle;
  final String compassTitle;
  final String compassNoSensor;
  final String compassCalibrateHint;
  final String compassAccuracyHigh;
  final String compassAccuracyMedium;
  final String compassAccuracyLow;
  final String compassLevelLabel;
  final String phrasebookTitle;
  final String phrasebookSubtitle;
  final String phrasebookSearchHint;
  final String phrasebookTapToSpeak;
  final String phrasebookTtsMissing;
  final String phrasebookStopTooltip;
  final String phraseCatAll;
  final String phraseCatEmergency;
  final String phraseCatMedical;
  final String phraseCatNeeds;

  static AppStrings of(KasaLanguage lang) {
    return switch (lang) {
      KasaLanguage.tr => _stringsTr,
      KasaLanguage.en => _stringsEn,
      KasaLanguage.es => _stringsEs,
      KasaLanguage.fr => _stringsFr,
      KasaLanguage.de => _stringsDe,
      KasaLanguage.it => _stringsIt,
      KasaLanguage.pt => _stringsPt,
      KasaLanguage.nl => _stringsNl,
      KasaLanguage.pl => _stringsPl,
      KasaLanguage.uk => _stringsUk,
      KasaLanguage.ru => _stringsRu,
      KasaLanguage.ar => _stringsAr,
      KasaLanguage.he => _stringsHe,
      KasaLanguage.fa => _stringsFa,
      KasaLanguage.hi => _stringsHi,
      KasaLanguage.zh => _stringsZh,
      KasaLanguage.ja => _stringsJa,
      KasaLanguage.ko => _stringsKo,
    };
  }
}
