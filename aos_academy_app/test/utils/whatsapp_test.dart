import 'package:aos_academy_app/utils/whatsapp.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds a wa.me link with the country code', () {
    expect(whatsappLink('+91 98765 43210'), Uri.parse('https://wa.me/919876543210'));
    expect(whatsappLink('98765 43210'), Uri.parse('https://wa.me/919876543210'));
    expect(whatsappLink(null), isNull);
    expect(whatsappLink(''), isNull);
  });
}
