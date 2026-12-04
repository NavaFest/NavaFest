import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:navarrafest/main.dart';

void main() {
  testWidgets('Muestra la lista de eventos y marca favoritos', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NavaFestApp(haySesion: false));

    expect(find.text('NavarraFest'), findsOneWidget);
    expect(find.text('Encierro'), findsOneWidget);

    final favoriteButton = find.byIcon(Icons.favorite_border).first;
    await tester.tap(favoriteButton);
    await tester.pump();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });
}
