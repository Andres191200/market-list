import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/list/domain/duplicate_items.dart';
import 'package:market_list/features/list/domain/item.dart';

Item _item(String id, String name, {bool checked = false}) => Item(
  id: id,
  name: name,
  checked: checked,
  uncheckedAt: DateTime(2026, 1, 1),
  checkedAt: checked ? DateTime(2026, 1, 2) : null,
  createdBy: 'u',
);

void main() {
  group('normalizeItemName', () {
    test('trims surrounding spaces and lowercases', () {
      expect(normalizeItemName('  LeChE  '), 'leche');
    });

    test('takes the accents and diaeresis off vowels, in either case', () {
      expect(normalizeItemName('áéíóúü'), 'aeiouu');
      expect(normalizeItemName('ÁÉÍÓÚÜ'), 'aeiouu');
      expect(normalizeItemName(' Café Pingüino '), 'cafe pinguino');
    });

    test('keeps "ñ" as its own letter', () {
      expect(normalizeItemName('Año'), 'año');
      expect(normalizeItemName('AÑO'), 'año');
    });

    test('leaves inner spaces alone', () {
      expect(normalizeItemName('Leche  descremada'), 'leche  descremada');
    });
  });

  group('findDuplicateItem', () {
    final leche = _item('leche', 'Leche');
    final pan = _item('pan', 'Pan');

    for (final name in ['Leche', 'leche', ' Léche ', 'LECHE', 'LÉCHE']) {
      test('"$name" matches "Leche"', () {
        expect(findDuplicateItem(name, [pan, leche]), leche);
      });
    }

    test('a name that is not on the List matches nothing', () {
      expect(findDuplicateItem('Leche descremada', [pan, leche]), isNull);
      expect(findDuplicateItem('Leche', []), isNull);
    });

    test('"año" does not match "ano", nor the other way round', () {
      expect(findDuplicateItem('año', [_item('ano', 'Ano')]), isNull);
      expect(findDuplicateItem('ano', [_item('anio', 'Año')]), isNull);
      expect(findDuplicateItem('AÑO', [_item('anio', 'Año')]), isNotNull);
    });

    test('Checked Items count as duplicates too', () {
      final checked = _item('leche', 'Leche', checked: true);

      expect(findDuplicateItem('leche', [pan, checked]), checked);
    });

    test('the excluded Item does not count, but any other one does', () {
      final otherLeche = _item('leche-2', 'leche');

      expect(
        findDuplicateItem('Leche', [pan, leche], excluding: leche),
        isNull,
      );
      expect(
        findDuplicateItem('Leche', [pan, leche, otherLeche], excluding: leche),
        otherLeche,
      );
    });

    test('the excluded Item is told apart by its ID', () {
      final renamed = _item('leche', 'Leche entera');

      expect(findDuplicateItem('Leche', [leche], excluding: renamed), isNull);
    });
  });
}
