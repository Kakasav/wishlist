import 'package:flutter_test/flutter_test.dart';
import 'package:tabungan_wishlist/config/env.dart';

void main() {
  test('10.0.2.2 diganti localhost hanya di web', () {
    expect(Env.rapikan('http://10.0.2.2:8080/api', web: true), 'http://localhost:8080/api');
    expect(Env.rapikan('http://10.0.2.2:8080/api', web: false), 'http://10.0.2.2:8080/api');
    expect(Env.rapikan('http://192.168.1.5:8080/api', web: true), 'http://192.168.1.5:8080/api');
  });
}
