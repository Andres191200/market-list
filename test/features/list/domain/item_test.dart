import 'package:flutter_test/flutter_test.dart';
import 'package:market_list/features/list/domain/item.dart';

void main() {
  group('Item.validName', () {
    test('trims the name', () {
      expect(Item.validName('  Leche  '), 'Leche');
    });

    test('rejects a blank name', () {
      expect(Item.validName('   '), isNull);
    });

    test('takes up to 30 characters as the user sees them', () {
      expect(Item.validName('a' * 30), 'a' * 30);
      expect(Item.validName('a' * 31), isNull);
      expect(Item.validName('🥛' * 30), '🥛' * 30);
      expect(Item.validName('🥛' * 31), isNull);
    });

    test('rejects a name over the rules\' 120 UTF-16 code units, even within '
        '30 characters', () {
      const family = '👨‍👩‍👧'; // one character, 8 code units
      expect(Item.validName(family * 15), family * 15);
      expect(Item.validName(family * 16), isNull);
    });
  });

  test('Item.isValidQuantity takes 1 to 99', () {
    expect(Item.isValidQuantity(0), isFalse);
    expect(Item.isValidQuantity(1), isTrue);
    expect(Item.isValidQuantity(99), isTrue);
    expect(Item.isValidQuantity(100), isFalse);
  });
}
