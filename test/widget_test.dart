import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuin/main.dart';

void main() {
  testWidgets('Logo wallet SAKUIN versi final tampil', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: WalletMark())),
    ));
    expect(find.byType(WalletMark), findsOneWidget);
    expect(find.byIcon(Icons.account_balance_wallet_rounded), findsOneWidget);
  });

  test('Rupiah menampilkan titik ribuan dan tanda negatif', () {
    activeMoneyFormat = 'prefix';
    expect(money(1000000), 'Rp1.000.000');
    expect(money(-5000), '-Rp5.000');
  });
}
