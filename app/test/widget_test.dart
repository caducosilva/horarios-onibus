import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horarios_onibus/horario.dart';
import 'package:horarios_onibus/main.dart';
import 'package:horarios_onibus/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

SchedulesData dados() => SchedulesData.fromJson(
    jsonDecode(File('assets/schedules.json').readAsStringSync())
        as Map<String, dynamic>);

Future<void> fontes() async {
  for (final e in {
    'Titulo': 'titulo',
    'Texto': 'texto',
    'TextoForte': 'texto_forte'
  }.entries) {
    final bytes = File('assets/fontes/${e.value}.ttf').readAsBytesSync();
    await (FontLoader(e.key)..addFont(Future.value(ByteData.sublistView(bytes))))
        .load();
  }
}

void main() {
  setUpAll(fontes);
  final d = dados();
  final c002 = d.linhas.firstWhere((l) => l.linha == 'C002A');

  test('dia de operação e feriados', () {
    expect(tipoDoDia(DateTime(2026, 12, 24)), 'util');
    expect(tipoDoDia(DateTime(2026, 12, 25)), 'domingo');
    expect(tipoDoDia(DateTime(2026, 12, 26)), 'sabado');
    expect(tipoDoDia(DateTime(2026, 4, 3)), 'domingo'); // Sexta-feira Santa
    expect(tipoDoDia(DateTime(2026, 6, 4)), 'domingo'); // Corpus Christi
  });

  test('próximo ônibus, madrugada e dia seguinte', () {
    final manha = proximo(c002, 'ida', DateTime(2026, 12, 22, 10, 17))!;
    expect([manha.hora, manha.quando], ['10:25', 'em 8 min']);
    final madrugada = proximo(c002, 'ida', DateTime(2026, 12, 23, 0, 10))!;
    expect([madrugada.hora, madrugada.falta], ['00:40', 30]);
    final sabado = proximo(c002, 'ida', DateTime(2026, 12, 26, 22, 30))!;
    expect([sabado.hora, sabado.quando], ['04:30', 'amanhã']);
    final antesDoPrimeiro = proximo(c002, 'ida', DateTime(2026, 12, 27, 2, 30))!;
    expect([antesDoPrimeiro.hora, antesDoPrimeiro.quando, antesDoPrimeiro.dia],
        ['04:30', 'em 2 h', 'domingo']);
  });

  test('todos os horários são válidos e estão em ordem', () {
    for (final l in d.linhas) {
      l.horarios.forEach((dia, sentidos) => sentidos.forEach((s, h) {
            final m = h.map(minutosOperacao).toList();
            expect(m, [...m]..sort(), reason: '${l.linha} $dia $s');
          }));
    }
  });

  test('busca sem acento e por palavras', () {
    expect(c002.combina('circular saude'), isTrue);
    expect(c002.combina('c002'), isTrue);
    expect(c002.combina('sabauna'), isFalse);
  });

  for (final escala in [1.0, 1.6]) {
    testWidgets('telas sem estouro com fonte x$escala', (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = escala;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(HorariosOnibusApp(dados: d));
      await t.pump();
      expect(find.text('Ônibus'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'quatinga tomoki');
      await t.pump();
      await t.tap(find.textContaining('Quatinga -').first);
      await t.pumpAndSettle();
      expect(find.text('Linha C192'), findsOneWidget);
      await t.tap(find.byIcon(Icons.star_border));
      await t.pump();
      expect(find.byIcon(Icons.star), findsOneWidget);
      await t.ensureVisible(find.text('Inverter'));
      await t.tap(find.text('Inverter'));
      await t.pump();
      expect(find.text('Saindo de Quatinga'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }
}
