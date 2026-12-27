import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasa/core/database/app_database.dart';
import 'package:kasa/features/survival/data/survival_repository.dart';

void main() {
  late AppDatabase db;
  late SurvivalRepository repo;

  setUp(() {
    db = AppDatabase.inMemory();
    repo = SurvivalRepository(db: db);
  });

  tearDown(() async {
    await db.close();
  });

  test('imports JSON survival pack, extracts checklists, and searches via FTS5',
      () async {
    final packJson = jsonEncode({
      'guides': [
        {
          'slug': 'water-boiling',
          'category': 'Su Arıtma',
          'title': 'Suyu Kaynatarak Arıtma',
          'bodyMarkdown':
              'Şüpheli suyu temiz bezden süzüp kaynatın.\n- [ ] Tortuyu süz\n- [ ] En az 1 dakika fokurdat',
        },
        {
          'slug': 'bleeding-control',
          'category': 'İlk Yardım',
          'title': 'Ciddi Kanama Kontrolü',
          'bodyMarkdown':
              'Yaraya doğrudan temiz bezle güçlü baskı uygulayın.\n- [ ] Doğrudan baskı uygula\n- [ ] Turnike gerekirse saati not et',
        },
      ],
    });

    final count = await repo.importPackFromJson(packJson);
    expect(count, 2);

    final all = await repo.getAllGuides();
    expect(all, hasLength(2));

    final waterGuide = all.firstWhere((g) => g.slug == 'water-boiling');
    expect(waterGuide.checklistItems, hasLength(2));
    expect(waterGuide.checklistItems.first, 'Tortuyu süz');

    final searchResults = await repo.searchGuides('turnike');
    expect(searchResults, hasLength(1));
    expect(searchResults.first.slug, 'bleeding-control');

    // Kısmi önek, kelime ortası ve Türkçe aksan-bağımsız aramalar
    expect((await repo.searchGuides('tur')).first.slug, 'bleeding-control');
    expect((await repo.searchGuides('kan')).first.slug, 'bleeding-control');
    expect((await repo.searchGuides('ilk')).first.slug, 'bleeding-control');
    expect((await repo.searchGuides('arit')).first.slug, 'water-boiling');
    expect((await repo.searchGuides('su kay')).first.slug, 'water-boiling');
  });
}
