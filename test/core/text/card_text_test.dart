import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/core/text/card_text.dart';

void main() {
  test('closes up empty lines and keeps every word', () {
    const source = ' وعيسى. \n\n يا علي، مَن كان\n \n';
    expect(cardText(source), 'وعيسى.\nيا علي، مَن كان');
    expect(
      cardText(source).split(RegExp(r'\s+')),
      source.trim().split(RegExp(r'\s+')),
    );
  });
}
