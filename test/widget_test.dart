import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:locadora_bicicletas/main.dart';

void main() {
  testWidgets('lista, cadastra, edita e exclui', (tester) async {
    final dados = <Map<String, dynamic>>[
      {'id': 1, 'modelo': 'Caloi', 'categoria': 'Urbana', 'diaria': '12.50'},
    ];
    final chamadas = <String>[];
    final client = MockClient((req) async {
      chamadas.add('${req.method} ${req.url.path}');
      if (req.method == 'POST') {
        dados.add({'id': 2, ...jsonDecode(req.body) as Map<String, dynamic>});
      } else if (req.method == 'PUT') {
        dados[0] = {'id': 1, ...jsonDecode(req.body) as Map<String, dynamic>};
      } else if (req.method == 'DELETE') {
        dados.removeAt(0);
      }
      return http.Response(jsonEncode(dados), 200);
    });

    await tester.pumpWidget(MyApp(api: BicicletaApi(client)));
    await tester.pumpAndSettle();
    expect(find.text('Caloi'), findsOneWidget);

    await tester.tap(find.byTooltip('Cadastrar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Sense');
    await tester.enterText(find.byType(TextFormField).at(1), 'MTB');
    await tester.enterText(find.byType(TextFormField).at(2), '20,5');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Sense'), findsOneWidget);

    await tester.tap(find.byTooltip('Editar').first);
    await tester.pumpAndSettle();
    expect(find.text('Caloi'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Oggi');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Oggi'), findsOneWidget);

    await tester.tap(find.byTooltip('Excluir').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Oggi'), findsNothing);

    expect(
      chamadas,
      containsAllInOrder([
        'GET /bicicletas',
        'POST /bicicletas',
        'PUT /bicicletas/1',
        'DELETE /bicicletas/1',
      ]),
    );
  });
}
