import 'package:material_ui/material_ui.dart';

/// KASA'nın arayüz dilleri (şimdilik Türkçe ve İngilizce).
enum KasaLanguage {
  tr(
    code: 'tr',
    iso639_3: 'tur',
    nativeName: 'Türkçe',
    shortCode: 'TR',
  ),
  en(
    code: 'en',
    iso639_3: 'eng',
    nativeName: 'English',
    shortCode: 'EN',
  );

  const KasaLanguage({
    required this.code,
    required this.iso639_3,
    required this.nativeName,
    required this.shortCode,
  });

  final String code;
  final String iso639_3;
  final String nativeName;
  final String shortCode;

  Locale get locale => Locale(code);
  TextDirection get textDirection => TextDirection.ltr;
}

class AppStrings {
  const AppStrings._({
    required this.offlineReadyTitle,
    required this.offlineReadySubtitle,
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
    required this.catMaps,
    required this.catSurvival,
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
  });

  final String offlineReadyTitle;
  final String offlineReadySubtitle;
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
  final String catMaps;
  final String catSurvival;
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

  static AppStrings of(KasaLanguage lang) => _byLanguage[lang]!;

  static const Map<KasaLanguage, AppStrings> _byLanguage = {
    KasaLanguage.tr: AppStrings._(
      offlineReadyTitle: 'Çevrimdışı Çekirdek Hazır',
      offlineReadySubtitle: 'SQLCipher + FTS5 çekirdeği aktif • 6 ana sistem bağlı',
      settingsTitle: 'Ayarlar',
      appearanceSection: 'Görünüm ve Pil Profili',
      languageSection: 'Uygulama Dili / App Language',
      systemInfoSection: 'Sistem Bilgisi',
      dbEncryptionTitle: 'Veritabanı Şifreleme',
      searchEngineTitle: 'Arama Motoru',
      themeDarkLabel: 'Koyu • Rust Turuncusu',
      themeOledLabel: 'Acil Durum • OLED Siyah',
      themeLightLabel: 'Açık',
      marketTitle: 'Paket Marketi',
      offlineStorageTitle: 'Çevrimdışı Depolama',
      installedPackagesSummary:
          'kurulu paket • Tüm içerikler isteğe bağlı indirilir',
      searchPackagesHint: 'Model, Wikipedia, harita veya rehber ara...',
      allCategories: 'Tümü',
      allLanguages: 'Tüm Diller',
      globalLanguage: 'Global',
      moreLanguages: 'Tüm Kiwix Dilleri',
      searchLanguageHint: 'Dil adı veya ISO kodu ara (örn: tur, deu, jpn)...',
      catAiModels: 'AI Modelleri',
      catKnowledge: 'Bilgi Arşivi',
      catMaps: 'Haritalar',
      catSurvival: 'Survival',
      noPackagesFound: 'Seçilen filtrelere uygun paket bulunamadı.',
      downloadLabel: 'İndir',
      pauseLabel: 'Duraklat',
      resumeLabel: 'Devam Et',
      cancelLabel: 'İptal',
      deleteLabel: 'Sil',
      retryLabel: 'Tekrar Dene',
      installedLabel: 'Kurulu',
      verifyingSha256: 'SHA-256 bütünlüğü doğrulanıyor...',
      deleteDialogTitle: 'Paketi Sil',
      cancelAction: 'Vazgeç',
      subAi: 'Çevrimdışı GGUF asistan',
      subKnowledge: 'Kiwix / ZIM ve PDF arşivi',
      subMaps: 'Vektör harita ve GPS',
      subSurvival: 'Acil durum rehberleri',
      subVault: 'Şifreli notlar ve belgeler',
      subMarket: 'Paket Marketi ve depolama',
    ),
    KasaLanguage.en: AppStrings._(
      offlineReadyTitle: 'Offline Core Ready',
      offlineReadySubtitle: 'SQLCipher + FTS5 engine active • 6 core systems linked',
      settingsTitle: 'Settings',
      appearanceSection: 'Appearance & Battery Profile',
      languageSection: 'App Language',
      systemInfoSection: 'System Info',
      dbEncryptionTitle: 'Database Encryption',
      searchEngineTitle: 'Search Engine',
      themeDarkLabel: 'Dark • Rust Orange',
      themeOledLabel: 'Emergency • OLED Black',
      themeLightLabel: 'Light',
      marketTitle: 'Package Market',
      offlineStorageTitle: 'Offline Storage',
      installedPackagesSummary:
          'installed packages • All data is downloaded on demand',
      searchPackagesHint: 'Search models, Wikipedia, maps, or guides...',
      allCategories: 'All',
      allLanguages: 'All Languages',
      globalLanguage: 'Global',
      moreLanguages: 'All Kiwix Languages',
      searchLanguageHint: 'Search language name or ISO code (e.g. tur, deu, jpn)...',
      catAiModels: 'AI Models',
      catKnowledge: 'Knowledge Base',
      catMaps: 'Maps',
      catSurvival: 'Survival',
      noPackagesFound: 'No packages match your current filters.',
      downloadLabel: 'Download',
      pauseLabel: 'Pause',
      resumeLabel: 'Resume',
      cancelLabel: 'Cancel',
      deleteLabel: 'Delete',
      retryLabel: 'Retry',
      installedLabel: 'Installed',
      verifyingSha256: 'Verifying SHA-256 integrity...',
      deleteDialogTitle: 'Delete Package',
      cancelAction: 'Cancel',
      subAi: 'Offline GGUF assistant',
      subKnowledge: 'Kiwix / ZIM & PDF archive',
      subMaps: 'Vector maps & GPS',
      subSurvival: 'Emergency field guides',
      subVault: 'Encrypted notes & files',
      subMarket: 'Package Market & storage',
    ),
  };
}
