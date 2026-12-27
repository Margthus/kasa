import 'package:material_ui/material_ui.dart';

/// KASA'nın desteklediği 6 arayüz dili (en yaygın 5 global dil + Türkçe).
/// `iso639_3` alanı Kiwix OPDS v2 katalog API'si (`lang=tur,eng,...`) ile birebir eşleşir.
enum KasaLanguage {
  tr(
    code: 'tr',
    iso639_3: 'tur',
    nativeName: 'Türkçe',
    shortCode: 'TR',
    isRtl: false,
  ),
  en(
    code: 'en',
    iso639_3: 'eng',
    nativeName: 'English',
    shortCode: 'EN',
    isRtl: false,
  ),
  es(
    code: 'es',
    iso639_3: 'spa',
    nativeName: 'Español',
    shortCode: 'ES',
    isRtl: false,
  ),
  fr(
    code: 'fr',
    iso639_3: 'fra',
    nativeName: 'Français',
    shortCode: 'FR',
    isRtl: false,
  ),
  ar(
    code: 'ar',
    iso639_3: 'ara',
    nativeName: 'العربية',
    shortCode: 'AR',
    isRtl: true,
  ),
  zh(
    code: 'zh',
    iso639_3: 'zho',
    nativeName: '中文',
    shortCode: 'ZH',
    isRtl: false,
  );

  const KasaLanguage({
    required this.code,
    required this.iso639_3,
    required this.nativeName,
    required this.shortCode,
    required this.isRtl,
  });

  final String code;
  final String iso639_3;
  final String nativeName;
  final String shortCode;
  final bool isRtl;

  Locale get locale => Locale(code);
  TextDirection get textDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;

  static KasaLanguage? fromIso639_3(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final lang in KasaLanguage.values) {
      if (lang.iso639_3 == normalized || lang.code == normalized) {
        return lang;
      }
    }
    return null;
  }

  static KasaLanguage? fromCode(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final lang in KasaLanguage.values) {
      if (lang.code == normalized) {
        return lang;
      }
    }
    return null;
  }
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
      languageSection: 'Dil / Language',
      systemInfoSection: 'Sistem Bilgisi',
      dbEncryptionTitle: 'Veritabanı Şifreleme',
      searchEngineTitle: 'Arama Motoru',
      themeDarkLabel: 'Koyu • Rust Turuncusu',
      themeOledLabel: 'Acil Durum • OLED Siyah',
      themeLightLabel: 'Açık',
      marketTitle: 'Paket Marketi',
      offlineStorageTitle: 'Çevrimdışı Depolama',
      installedPackagesSummary: 'kurulu paket • Tüm içerikler isteğe bağlı indirilir',
      searchPackagesHint: 'Model, Wikipedia, harita veya rehber ara...',
      allCategories: 'Tümü',
      allLanguages: 'Tüm Diller',
      globalLanguage: 'Global',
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
      languageSection: 'Language',
      systemInfoSection: 'System Info',
      dbEncryptionTitle: 'Database Encryption',
      searchEngineTitle: 'Search Engine',
      themeDarkLabel: 'Dark • Rust Orange',
      themeOledLabel: 'Emergency • OLED Black',
      themeLightLabel: 'Light',
      marketTitle: 'Package Market',
      offlineStorageTitle: 'Offline Storage',
      installedPackagesSummary: 'installed packages • All data is downloaded on demand',
      searchPackagesHint: 'Search models, Wikipedia, maps, or guides...',
      allCategories: 'All',
      allLanguages: 'All Languages',
      globalLanguage: 'Global',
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
    KasaLanguage.es: AppStrings._(
      offlineReadyTitle: 'Núcleo Sin Conexión Listo',
      offlineReadySubtitle: 'SQLCipher + FTS5 activo • 6 sistemas principales',
      settingsTitle: 'Ajustes',
      appearanceSection: 'Apariencia y Batería',
      languageSection: 'Idioma',
      systemInfoSection: 'Información del Sistema',
      dbEncryptionTitle: 'Cifrado de Base de Datos',
      searchEngineTitle: 'Motor de Búsqueda',
      themeDarkLabel: 'Oscuro • Naranja Rust',
      themeOledLabel: 'Emergencia • OLED Negro',
      themeLightLabel: 'Claro',
      marketTitle: 'Mercado de Paquetes',
      offlineStorageTitle: 'Almacenamiento Offline',
      installedPackagesSummary: 'paquetes instalados • Descarga bajo demanda',
      searchPackagesHint: 'Buscar modelos, Wikipedia, mapas o guías...',
      allCategories: 'Todos',
      allLanguages: 'Todos los idiomas',
      globalLanguage: 'Global',
      catAiModels: 'Modelos IA',
      catKnowledge: 'Conocimiento',
      catMaps: 'Mapas',
      catSurvival: 'Supervivencia',
      noPackagesFound: 'No se encontraron paquetes con estos filtros.',
      downloadLabel: 'Descargar',
      pauseLabel: 'Pausar',
      resumeLabel: 'Reanudar',
      cancelLabel: 'Cancelar',
      deleteLabel: 'Eliminar',
      retryLabel: 'Reintentar',
      installedLabel: 'Instalado',
      verifyingSha256: 'Verificando integridad SHA-256...',
      deleteDialogTitle: 'Eliminar Paquete',
      cancelAction: 'Cancelar',
      subAi: 'Asistente GGUF sin conexión',
      subKnowledge: 'Archivo Kiwix / ZIM y PDF',
      subMaps: 'Mapas vectoriales y GPS',
      subSurvival: 'Guías de emergencia',
      subVault: 'Notas y archivos cifrados',
      subMarket: 'Mercado y almacenamiento',
    ),
    KasaLanguage.fr: AppStrings._(
      offlineReadyTitle: 'Noyau Hors-Ligne Prêt',
      offlineReadySubtitle: 'SQLCipher + FTS5 actif • 6 systèmes principaux',
      settingsTitle: 'Paramètres',
      appearanceSection: 'Apparence et Batterie',
      languageSection: 'Langue',
      systemInfoSection: 'Informations Système',
      dbEncryptionTitle: 'Chiffrement Base de Données',
      searchEngineTitle: 'Moteur de Recherche',
      themeDarkLabel: 'Sombre • Orange Rust',
      themeOledLabel: 'Urgence • Noir OLED',
      themeLightLabel: 'Clair',
      marketTitle: 'Marché des Paquets',
      offlineStorageTitle: 'Stockage Hors-Ligne',
      installedPackagesSummary: 'paquets installés • Téléchargement à la demande',
      searchPackagesHint: 'Rechercher modèles, Wikipédia, cartes ou guides...',
      allCategories: 'Tout',
      allLanguages: 'Toutes les langues',
      globalLanguage: 'Global',
      catAiModels: 'Modèles IA',
      catKnowledge: 'Savoir',
      catMaps: 'Cartes',
      catSurvival: 'Survie',
      noPackagesFound: 'Aucun paquet ne correspond aux filtres.',
      downloadLabel: 'Télécharger',
      pauseLabel: 'Pause',
      resumeLabel: 'Reprendre',
      cancelLabel: 'Annuler',
      deleteLabel: 'Supprimer',
      retryLabel: 'Réessayer',
      installedLabel: 'Installé',
      verifyingSha256: 'Vérification SHA-256 en cours...',
      deleteDialogTitle: 'Supprimer le Paquet',
      cancelAction: 'Annuler',
      subAi: 'Assistant GGUF hors-ligne',
      subKnowledge: 'Archives Kiwix / ZIM & PDF',
      subMaps: 'Cartes vectorielles & GPS',
      subSurvival: 'Guides d’urgence',
      subVault: 'Notes et fichiers chiffrés',
      subMarket: 'Marché et stockage',
    ),
    KasaLanguage.ar: AppStrings._(
      offlineReadyTitle: 'النواة غير المتصلة جاهزة',
      offlineReadySubtitle: 'SQLCipher + FTS5 نشط • 6 أنظمة أساسية متصلة',
      settingsTitle: 'الإعدادات',
      appearanceSection: 'المظهر ووضع البطارية',
      languageSection: 'اللغة',
      systemInfoSection: 'معلومات النظام',
      dbEncryptionTitle: 'تشفير قاعدة البيانات',
      searchEngineTitle: 'محرك البحث',
      themeDarkLabel: 'داكن • برتقالي Rust',
      themeOledLabel: 'طوارئ • أسود OLED',
      themeLightLabel: 'فاتح',
      marketTitle: 'متجر الحزم',
      offlineStorageTitle: 'التخزين المحلي',
      installedPackagesSummary: 'حزم مثبتة • يتم تنزيل جميع البيانات حسب الطلب',
      searchPackagesHint: 'ابحث عن نماذج أو ويكيبيديا أو خرائط...',
      allCategories: 'الكل',
      allLanguages: 'كل اللغات',
      globalLanguage: 'عالمي',
      catAiModels: 'نماذج الذكاء',
      catKnowledge: 'المعرفة',
      catMaps: 'الخرائط',
      catSurvival: 'النجاة',
      noPackagesFound: 'لا توجد حزم مطابقة للبحث.',
      downloadLabel: 'تنزيل',
      pauseLabel: 'إيقاف مؤقت',
      resumeLabel: 'استئناف',
      cancelLabel: 'إلغاء',
      deleteLabel: 'حذف',
      retryLabel: 'إعادة المحاولة',
      installedLabel: 'مثبّت',
      verifyingSha256: 'جارٍ التحقق من SHA-256...',
      deleteDialogTitle: 'حذف الحزمة',
      cancelAction: 'إلغاء',
      subAi: 'مساعد GGUF بدون إنترنت',
      subKnowledge: 'أرشيف Kiwix / ZIM و PDF',
      subMaps: 'خرائط متجهة و GPS',
      subSurvival: 'أدلة الطوارئ والنجاة',
      subVault: 'ملاحظات وملفات مشفرة',
      subMarket: 'متجر الحزم والتخزين',
    ),
    KasaLanguage.zh: AppStrings._(
      offlineReadyTitle: '离线核心已就绪',
      offlineReadySubtitle: 'SQLCipher + FTS5 已启用 • 6 大核心系统已连接',
      settingsTitle: '设置',
      appearanceSection: '外观与省电模式',
      languageSection: '语言',
      systemInfoSection: '系统信息',
      dbEncryptionTitle: '数据库加密',
      searchEngineTitle: '搜索引擎',
      themeDarkLabel: '深色 • Rust 橙',
      themeOledLabel: '应急 • OLED 纯黑',
      themeLightLabel: '浅色',
      marketTitle: '离线资源市场',
      offlineStorageTitle: '离线存储空间',
      installedPackagesSummary: '个已安装包 • 所有数据按需下载',
      searchPackagesHint: '搜索模型、维基百科、地图或指南...',
      allCategories: '全部',
      allLanguages: '所有语言',
      globalLanguage: '全球通用',
      catAiModels: 'AI 模型',
      catKnowledge: '知识库',
      catMaps: '离线地图',
      catSurvival: '应急生存',
      noPackagesFound: '未找到符合条件的离线包。',
      downloadLabel: '下载',
      pauseLabel: '暂停',
      resumeLabel: '继续',
      cancelLabel: '取消',
      deleteLabel: '删除',
      retryLabel: '重试',
      installedLabel: '已安装',
      verifyingSha256: '正在校验 SHA-256...',
      deleteDialogTitle: '删除离线包',
      cancelAction: '取消',
      subAi: '离线 GGUF 智能助手',
      subKnowledge: 'Kiwix / ZIM 与 PDF 档案',
      subMaps: '矢量地图与 GPS',
      subSurvival: '应急与生存指南',
      subVault: '加密笔记与文件',
      subMarket: '资源市场与存储管理',
    ),
  };
}
