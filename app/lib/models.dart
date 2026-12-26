/// Modelos de dados dos horários de ônibus .
library;

class SchedulesData {
  final String dataVersao;
  final String geradoEm;
  final String fonte;
  final List<String> cidades;
  final List<BusLine> linhas;

  SchedulesData({
    required this.dataVersao,
    required this.geradoEm,
    required this.fonte,
    required this.cidades,
    required this.linhas,
  });

  factory SchedulesData.fromJson(Map<String, dynamic> j) {
    return SchedulesData(
      dataVersao: (j['data_versao'] ?? '') as String,
      geradoEm: (j['gerado_em'] ?? '') as String,
      fonte: (j['fonte'] ?? '') as String,
      cidades: ((j['cidades'] ?? ['Todas']) as List).map((e) => e.toString()).toList(),
      linhas: ((j['linhas'] ?? []) as List)
          .map((e) => BusLine.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BusLine {
  final String linha;
  final String nome;
  final String titulo;
  final String cidade;
  final String estado;
  final String pontoA;
  final String pontoB;
  final String sentido;
  final String dias;
  final String empresa;
  final String obs;

  /// horarios[diaTipo] = { 'ida': [...], 'volta': [...] }
  final Map<String, Map<String, List<String>>> horarios;

  /// variantes[diaTipo][sentido][i] = código do trajeto do horário i.
  final Map<String, Map<String, List<String>>> variantes;

  /// legenda[código] = por onde o ônibus passa.
  final Map<String, String> legenda;

  BusLine({
    required this.linha,
    required this.nome,
    required this.titulo,
    required this.cidade,
    required this.estado,
    required this.pontoA,
    required this.pontoB,
    required this.sentido,
    required this.dias,
    required this.empresa,
    required this.obs,
    required this.horarios,
    this.variantes = const {},
    this.legenda = const {},
  });

  factory BusLine.fromJson(Map<String, dynamic> j) {
    return BusLine(
      linha: (j['linha'] ?? '') as String,
      nome: (j['nome'] ?? '') as String,
      titulo: (j['titulo'] ?? '') as String,
      cidade: (j['cidade'] ?? 'Mogi das Cruzes') as String,
      estado: (j['estado'] ?? 'SP') as String,
      pontoA: (j['ponto_a'] ?? '') as String,
      pontoB: (j['ponto_b'] ?? '') as String,
      sentido: (j['sentido'] ?? '') as String,
      dias: (j['dias'] ?? '') as String,
      empresa: (j['empresa'] ?? '') as String,
      obs: (j['obs'] ?? '') as String,
      horarios: _tabela(j['horarios']),
      variantes: _tabela(j['variantes']),
      legenda: ((j['legenda'] ?? {}) as Map)
          .map((k, v) => MapEntry(k.toString(), v.toString())),
    );
  }

  static Map<String, Map<String, List<String>>> _tabela(dynamic bruto) {
    final r = <String, Map<String, List<String>>>{};
    ((bruto ?? {}) as Map).forEach((dia, sentidos) {
      r[dia.toString()] = (sentidos as Map).map((s, lista) => MapEntry(
          s.toString(), (lista as List).map((e) => e.toString()).toList()));
    });
    return r;
  }

  String get chave => '$cidade|$linha';

  bool get circular =>
      pontoB.isEmpty || pontoB.toLowerCase().startsWith('circular');

  /// De onde sai o ônibus no sentido pedido.
  String origem(String sentido) => sentido == 'volta' ? pontoB : pontoA;

  /// "Via ..." do horário, quando o trajeto muda de um para o outro.
  String via(String dia, String sentido, int i) {
    final v = variantes[dia]?[sentido];
    if (v == null || i >= v.length) return '';
    final t = legenda[v[i]] ?? '';
    return t.length > 2 ? t : '';
  }

  bool combina(String busca) {
    final palavras = semAcento(busca).split(' ').where((p) => p.isNotEmpty);
    final alvo =
        semAcento('$linha $nome $pontoA $pontoB ${legenda.values.join(' ')}');
    return palavras.every(alvo.contains);
  }
}

String semAcento(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüç', para = 'aaaaaeeeeiiiiooooouuuuc';
  return s.toLowerCase().split('').map((c) {
    final i = de.indexOf(c);
    return i < 0 ? c : para[i];
  }).join();
}
