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
    // System Manager
    required this.loadingLiveResources,
    required this.activeDownloadsTitle,
    required this.noActiveDownloads,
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
  // System Manager
  final String loadingLiveResources;
  final String activeDownloadsTitle;
  final String noActiveDownloads;

  static AppStrings of(KasaLanguage lang) => _byLanguage[lang]!;

  static const Map<KasaLanguage, AppStrings> _byLanguage = {
    KasaLanguage.tr: AppStrings._(
      dashboardSearchHint: 'Çevrimdışı arşivde ara (FTS5)...',
      dashboardModulesLabel: 'SİSTEM MODÜLLERİ',
      dashboardActiveSystems: '6 MODÜL',
      navHome: 'Ana Sayfa',
      navAi: 'AI',
      navMaps: 'Harita',
      navMarket: 'Kaynaklar',
      storageBreakdownTitle: 'DEPOLAMA DAĞILIMI',
      storageMapsLabel: 'Harita',
      storageOtherLabel: 'Diğer',
      storageFreeLabel: 'Boş',
      mostStableLabel: 'En Stabil',
      settingsTitle: 'Ayarlar',
      appearanceSection: 'Görünüm ve Pil Profili',
      languageSection: 'Uygulama Dili / App Language',
      systemInfoSection: 'Sistem Bilgisi',
      dbEncryptionTitle: 'Veritabanı Şifreleme',
      searchEngineTitle: 'Arama Motoru',
      themeDarkLabel: 'Koyu • Rust Turuncusu',
      themeOledLabel: 'Acil Durum • OLED Siyah',
      themeLightLabel: 'Açık',
      marketTitle: 'Kaynaklar',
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
      catVideos: 'Videolar',
      catMaps: 'Haritalar',
      catSurvival: 'Survival',
      sortDefault: 'Varsayılan Sıralama',
      sortSizeAsc: 'Boyut: Küçükten Büyüğe',
      sortSizeDesc: 'Boyut: Büyükten Küçüğe',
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
      subMarket: 'Kaynaklar ve depolama',
      aiUnloadTooltip: 'Modeli RAM\'den Boşalt',
      aiClearChatTooltip: 'Sohbeti Temizle',
      aiRefreshTooltip: 'Modelleri Yenile',
      aiLoadButton: 'Yükle',
      aiReadyLabel: 'Hazır',
      aiRagContext: 'RAG Bağlamı',
      aiReadyPrompt:
          'Model RAM\'de hazır. İnternet olmadan istediğini sorabilirsin.',
      aiAutoLoadPrompt:
          'Soru gönderdiğinde seçili GGUF modeli otomatik olarak cihazına yüklenecek.',
      aiThinking: 'Düşünüyor...',
      aiInputHint: 'Çevrimdışı asistana sor...',
      aiNoModelTitle: 'Henüz Yerel AI Modeli Kurulu Değil',
      aiNoModelSubtitle:
          'Kaynaklar\'dan Gemma 4 E2B veya Qwen 2.5 GGUF modellerini indirebilir ya da cihazındaki bir .gguf dosyasını ekleyebilirsin.',
      aiOpenAssetsButton: 'Kaynaklar (AI Modelleri)',
      aiImportGgufButton: 'Cihazdan .GGUF Ekle',
      globalSearchTitle: 'Global Çevrimdışı Arama (FTS5)',
      globalSearchHint: 'Rehber, harita noktası veya belge ara...',
      globalSearchEmpty: 'Eşleşen çevrimdışı kayıt bulunamadı.',
      sourceMapWaypoint: 'Harita Noktası',
      sourceKnowledgeDoc: 'Bilgi Arşivi',
      knowledgeSearchHint: 'ZIM ve PDF arşivinde ara (FTS5)...',
      knowledgeEmptySearch: 'Aramanızla eşleşen arşiv bulunamadı.',
      knowledgeEmptyTitle: 'Bilgi Arşivin Boş',
      knowledgeEmptySubtitle:
          'Kaynaklar\'dan Kiwix/Wikipedia (.zim) indirebilir veya cihazındaki PDF / ZIM dosyalarını doğrudan içeri aktarabilirsin.',
      knowledgeOpenAssetsButton: 'Kaynaklar (ZIM)',
      knowledgeImportButton: 'Cihazdan PDF / ZIM Ekle',
      knowledgeAddFab: 'PDF / ZIM Ekle',
      refreshLabel: 'Yenile',
      survivalSearchHint: 'Rehberlerde ara (FTS5)...',
      survivalEmptySearch: 'Aramanızla eşleşen rehber bulunamadı.',
      survivalEmptyTitle: 'Henüz Survival Paketi Kurulu Değil',
      survivalEmptySubtitle:
          'KASA hafif kalmak için gömülü veri içermez. İstediğin dildeki acil durum ve ilk yardım rehberlerini Kaynaklar üzerinden indirebilirsin.',
      survivalDownloadButton: 'Kaynaklar\'dan İndir',
      survivalChecklistSteps: 'kontrol adımı',
      survivalKiwixArchive: 'Resmi Kiwix Arşivi',
      survivalArticlesWord: 'madde',
      vaultLockTooltip: 'Kasayı Kilitle',
      vaultNewNoteButton: 'Yeni Not',
      vaultSearchHint: 'Şifreli notlarda ara (FTS5)...',
      vaultEmptyNotes:
          'Henüz şifreli not yok.\n"Yeni Not" ile ilk kaydını ekleyebilirsin.',
      vaultSetupPinTitle: 'Kasa PIN\'i Belirle',
      vaultLockedTitle: 'Personal Vault Kilitli',
      vaultSetupPinSubtitle:
          'Kişisel notlarını ve AES-256 şifreli dosyalarını korumak için 4–8 haneli bir PIN oluştur.',
      vaultLockedSubtitle:
          'Devam etmek için PIN kodunu gir veya biyometrik doğrulama kullan.',
      vaultNewPinHint: 'Yeni PIN (4–8 hane)',
      vaultCreateUnlockButton: 'PIN Oluştur ve Aç',
      vaultUnlockButton: 'Kilidi Aç',
      vaultBiometricButton: 'Biyometrik ile Aç',
      vaultNewNoteTitle: 'Yeni Şifreli Not',
      vaultTitleLabel: 'Başlık',
      vaultTagsLabel: 'Etiketler (virgülle ayır)',
      vaultContentLabel: 'İçerik',
      saveAction: 'Kaydet',
      mapsWaypointsTooltip: 'Kayıtlı Noktalar',
      mapsDefaultLayer: 'OpenFreeMap Dark (Varsayılan)',
      mapsDefaultLayerSub: 'Ücretsiz global vektör harita',
      mapsGpsCopied: 'GPS koordinatı kopyalandı.',
      mapsGpsHint:
          'Konum almak için sağ alttaki GPS butonuna bas • Uzun bas: Nokta ekle',
      mapsNoWaypoints:
          'Henüz kayıtlı nokta yok. Haritada uzun basarak veya sağ alttaki + butonundan nokta ekleyebilirsin.',
      mapsLayersTitle: 'Harita Katmanları & Çevrimdışı Paketler',
      mapsWaypointNameHint: 'Nokta Adı (örn: Su Kaynağı, Toplanma Alanı)',
      loadingLiveResources: 'Canlı kaynaklar yükleniyor...',
      activeDownloadsTitle: 'Aktif İndirmeler',
      noActiveDownloads: 'Şu anda inen kaynak yok.',
    ),
    KasaLanguage.en: AppStrings._(
      dashboardSearchHint: 'Search offline archive (FTS5)...',
      dashboardModulesLabel: 'CORE MODULES',
      dashboardActiveSystems: '6 MODULES',
      navHome: 'Home',
      navAi: 'AI',
      navMaps: 'Maps',
      navMarket: 'Assets',
      storageBreakdownTitle: 'STORAGE BREAKDOWN',
      storageMapsLabel: 'Maps',
      storageOtherLabel: 'Other',
      storageFreeLabel: 'Free',
      mostStableLabel: 'Most Stable',
      settingsTitle: 'Settings',
      appearanceSection: 'Appearance & Battery Profile',
      languageSection: 'App Language',
      systemInfoSection: 'System Info',
      dbEncryptionTitle: 'Database Encryption',
      searchEngineTitle: 'Search Engine',
      themeDarkLabel: 'Dark • Rust Orange',
      themeOledLabel: 'Emergency • OLED Black',
      themeLightLabel: 'Light',
      marketTitle: 'Assets',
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
      catVideos: 'Videos',
      catMaps: 'Maps',
      catSurvival: 'Survival',
      sortDefault: 'Default Order',
      sortSizeAsc: 'Size: Small → Large',
      sortSizeDesc: 'Size: Large → Small',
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
      subMarket: 'Assets & storage',
      aiUnloadTooltip: 'Unload model from RAM',
      aiClearChatTooltip: 'Clear Chat',
      aiRefreshTooltip: 'Refresh Models',
      aiLoadButton: 'Load',
      aiReadyLabel: 'Ready',
      aiRagContext: 'RAG Context',
      aiReadyPrompt:
          'Model is ready in RAM. Ask anything completely offline.',
      aiAutoLoadPrompt:
          'The selected GGUF model will load automatically when you send a message.',
      aiThinking: 'Thinking...',
      aiInputHint: 'Ask the offline assistant...',
      aiNoModelTitle: 'No Local AI Model Installed Yet',
      aiNoModelSubtitle:
          'Download Gemma 4 E2B or Qwen 2.5 GGUF models from Assets, or import a .gguf file from your device.',
      aiOpenAssetsButton: 'Assets (AI Models)',
      aiImportGgufButton: 'Import .GGUF from Device',
      globalSearchTitle: 'Global Offline Search (FTS5)',
      globalSearchHint: 'Search guides, map waypoints, or documents...',
      globalSearchEmpty: 'No matching offline records found.',
      sourceMapWaypoint: 'Map Waypoint',
      sourceKnowledgeDoc: 'Knowledge Base',
      knowledgeSearchHint: 'Search ZIM & PDF archive (FTS5)...',
      knowledgeEmptySearch: 'No matching archive items found.',
      knowledgeEmptyTitle: 'Your Knowledge Base Is Empty',
      knowledgeEmptySubtitle:
          'Download Kiwix/Wikipedia (.zim) from Assets or import PDF / ZIM files directly from your device.',
      knowledgeOpenAssetsButton: 'Assets (ZIM)',
      knowledgeImportButton: 'Import PDF / ZIM',
      knowledgeAddFab: 'Add PDF / ZIM',
      refreshLabel: 'Refresh',
      survivalSearchHint: 'Search guides (FTS5)...',
      survivalEmptySearch: 'No matching survival guides found.',
      survivalEmptyTitle: 'No Survival Pack Installed Yet',
      survivalEmptySubtitle:
          'KASA ships with zero bundled bloat. Download emergency and first-aid guides in your language from Assets.',
      survivalDownloadButton: 'Download from Assets',
      survivalChecklistSteps: 'checklist steps',
      survivalKiwixArchive: 'Official Kiwix Archive',
      survivalArticlesWord: 'articles',
      vaultLockTooltip: 'Lock Vault',
      vaultNewNoteButton: 'New Note',
      vaultSearchHint: 'Search encrypted notes (FTS5)...',
      vaultEmptyNotes:
          'No encrypted notes yet.\nTap "New Note" to create your first entry.',
      vaultSetupPinTitle: 'Set Vault PIN',
      vaultLockedTitle: 'Personal Vault Locked',
      vaultSetupPinSubtitle:
          'Create a 4–8 digit PIN to protect your private notes and AES-256 encrypted files.',
      vaultLockedSubtitle:
          'Enter your PIN or use biometrics to unlock.',
      vaultNewPinHint: 'New PIN (4–8 digits)',
      vaultCreateUnlockButton: 'Create PIN & Unlock',
      vaultUnlockButton: 'Unlock',
      vaultBiometricButton: 'Unlock with Biometrics',
      vaultNewNoteTitle: 'New Encrypted Note',
      vaultTitleLabel: 'Title',
      vaultTagsLabel: 'Tags (comma-separated)',
      vaultContentLabel: 'Content',
      saveAction: 'Save',
      mapsWaypointsTooltip: 'Saved Waypoints',
      mapsDefaultLayer: 'OpenFreeMap Dark (Default)',
      mapsDefaultLayerSub: 'Free global vector map',
      mapsGpsCopied: 'GPS coordinates copied.',
      mapsGpsHint:
          'Tap the GPS button below to get a fix • Long-press to add a waypoint',
      mapsNoWaypoints:
          'No saved waypoints yet. Long-press on the map or tap + to add one.',
      mapsLayersTitle: 'Map Layers & Offline Packs',
      mapsWaypointNameHint: 'Waypoint Name (e.g. Water Source, Rally Point)',
      loadingLiveResources: 'Loading live assets...',
      activeDownloadsTitle: 'Active Downloads',
      noActiveDownloads: 'No active downloads.',
    ),
  };
}
