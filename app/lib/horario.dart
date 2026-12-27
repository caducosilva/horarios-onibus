import 'models.dart';

/// Regras de calendário e de próximo ônibus. Nada aqui depende da tela.
const nomesDosDias = {
  'util': 'Dia útil',
  'sabado': 'Sábado',
  'domingo': 'Domingo',
  'feriado': 'Natal e Ano-Novo',
};

DateTime _pascoa(int a) {
  final b = a % 19, c = a ~/ 100, d = a % 100;
  final e = c ~/ 4, f = c % 4, g = (c + 8) ~/ 25;
  final h = (c - g + 1) ~/ 3, i = (19 * b + c - e - h + 15) % 30;
  final k = d ~/ 4, l = d % 4;
  final m = (32 + 2 * f + 2 * k - i - l) % 7;
  final n = (b + 11 * i + 22 * m) ~/ 451;
  final mes = (i + m - 7 * n + 114) ~/ 31;
  return DateTime(a, mes, (i + m - 7 * n + 114) % 31 + 1);
}

/// Feriados nacionais e o estadual de São Paulo (9 de julho).
bool feriado(DateTime dia) {
  const fixos = {101, 421, 501, 709, 907, 1012, 1102, 1115, 1120, 1225};
  if (fixos.contains(dia.month * 100 + dia.day)) return true;
  final p = _pascoa(dia.year);
  final d = DateTime.utc(
    dia.year,
    dia.month,
    dia.day,
  ).difference(DateTime.utc(p.year, p.month, p.day)).inDays;
  return d == -2 || d == 60; // Sexta-feira Santa e Corpus Christi
}

String tipoDoDia(DateTime dia) {
  if (dia.weekday == DateTime.sunday || feriado(dia)) return 'domingo';
  if (dia.weekday == DateTime.saturday) return 'sabado';
  return 'util';
}

/// Tabela da linha naquele dia; algumas têm uma só para Natal e Ano-Novo.
String tabelaDoDia(BusLine l, DateTime dia) {
  final data =
      '${dia.year}-${'${dia.month}'.padLeft(2, '0')}-'
      '${'${dia.day}'.padLeft(2, '0')}';
  return l.datasFeriado.contains(data) ? 'feriado' : tipoDoDia(dia);
}

/// O dia de operação vai até as 3h: 00:40 de sábado ainda é a tabela de sexta.
DateTime diaDeOperacao(DateTime agora) =>
    agora.hour < 3 ? DateTime(agora.year, agora.month, agora.day - 1) : agora;

/// Minutos desde o início do dia de operação; depois da meia-noite passa de 24h.
int minutosOperacao(String hhmm) {
  final p = hhmm.split(':');
  final h = int.parse(p[0]), m = int.parse(p[1]);
  return (h < 3 ? h + 24 : h) * 60 + m;
}

class Proximo {
  final String hora;
  final int indice;

  /// Minutos que faltam; nulo quando o próximo é só no dia seguinte.
  final int? falta;

  /// Tabela em que a saída está: 'util', 'sabado', 'domingo' ou 'feriado'.
  final String dia;
  const Proximo(this.hora, this.indice, this.falta, this.dia);

  String get quando {
    final f = falta;
    if (f == null) return 'amanhã';
    if (f == 0) return 'agora';
    if (f < 60) return 'em $f min';
    final m = f % 60;
    return m == 0 ? 'em ${f ~/ 60} h' : 'em ${f ~/ 60} h $m';
  }
}

/// Próxima saída no sentido pedido. Acabaram as de hoje: primeira de amanhã,
/// se a linha rodar amanhã.
Proximo? proximo(BusLine l, String sentido, DateTime agora) {
  final dia = diaDeOperacao(agora);
  final min =
      (agora.hour < 3 ? agora.hour + 24 : agora.hour) * 60 + agora.minute;
  final tipo = tabelaDoDia(l, dia);
  final hoje = l.horarios[tipo]?[sentido] ?? const <String>[];
  for (var i = 0; i < hoje.length; i++) {
    final m = minutosOperacao(hoje[i]);
    if (m >= min) return Proximo(hoje[i], i, m - min, tipo);
  }
  final seguinte = tabelaDoDia(l, DateTime(dia.year, dia.month, dia.day + 1));
  final amanha = l.horarios[seguinte]?[sentido] ?? const <String>[];
  if (amanha.isEmpty) return null;
  // De madrugada a primeira saída já é a desta manhã, não a de "amanhã".
  return agora.hour < 3
      ? Proximo(
          amanha.first,
          0,
          minutosOperacao(amanha.first) + 1440 - min,
          seguinte,
        )
      : Proximo(amanha.first, -1, null, tipo);
}
