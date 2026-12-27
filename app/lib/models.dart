/// Modelos de dados dos horários de ônibus .
library;

class SchedulesData {
  final String dataVersao;
  final String geradoEm;
  final String fonte;
  final List<String> cidades;
  final List<BusLine> linhas;

  /// Dia em que os horários de cada cidade foram conferidos na fonte.
  final Map<String, String> atualizado;

  SchedulesData({
    required this.dataVersao,
    required this.geradoEm,
    required this.fonte,
    required this.cidades,
    required this.linhas,
    this.atualizado = const {},
  });

  factory SchedulesData.fromJson(Map<String, dynamic> j) {
    return SchedulesData(
      dataVersao: (j['data_versao'] ?? '') as String,
      geradoEm: (j['gerado_em'] ?? '') as String,
      fonte: (j['fonte'] ?? '') as String,
      cidades: ((j['cidades'] ?? ['Todas']) as List)
          .map((e) => e.toString())
          .toList(),
      linhas: ((j['linhas'] ?? []) as List)
          .map((e) => BusLine.fromJson(e as Map<String, dynamic>))
          .toList(),
      atualizado: ((j['atualizado'] ?? {}) as Map).map(
        (k, v) => MapEntry(k.toString(), v.toString()),
      ),
    );
  }
}

/// Caminho de um ônibus: de onde sai, até onde vai e por onde passa.
class Trajeto {
  final String sai, vai, via, passa;
  final List<String> bairros, ruas;

  Trajeto.fromJson(Map<String, dynamic> j)
    : sai = (j['sai'] ?? '') as String,
      vai = (j['vai'] ?? '') as String,
      via = (j['via'] ?? '') as String,
      passa = (j['passa'] ?? '') as String,
      bairros = _textos(j['bairros']),
      ruas = _textos(j['ruas']);

  static List<String> _textos(dynamic l) =>
      ((l ?? const []) as List).map((e) => e.toString()).toList();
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

  /// trajetos[sentido][código]; o código vazio é o trajeto mais comum.
  final Map<String, Map<String, Trajeto>> trajetos;

  /// Datas (AAAA-MM-DD) com a tabela própria 'feriado'.
  final List<String> datasFeriado;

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
    this.trajetos = const {},
    this.datasFeriado = const [],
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
      legenda: ((j['legenda'] ?? {}) as Map).map(
        (k, v) => MapEntry(k.toString(), v.toString()),
      ),
      trajetos: ((j['trajetos'] ?? {}) as Map).map(
        (s, t) => MapEntry(
          s.toString(),
          (t as Map).map(
            (c, x) => MapEntry(
              c.toString(),
              Trajeto.fromJson(x as Map<String, dynamic>),
            ),
          ),
        ),
      ),
      datasFeriado: Trajeto._textos(j['datas_feriado']),
    );
  }

  static Map<String, Map<String, List<String>>> _tabela(dynamic bruto) {
    final r = <String, Map<String, List<String>>>{};
    ((bruto ?? {}) as Map).forEach((dia, sentidos) {
      r[dia.toString()] = (sentidos as Map).map(
        (s, lista) => MapEntry(
          s.toString(),
          (lista as List).map((e) => e.toString()).toList(),
        ),
      );
    });
    return r;
  }

  String get chave => '$cidade|$linha';

  bool get circular =>
      pontoB.isEmpty || pontoB.toLowerCase().startsWith('circular');

  /// De onde sai o ônibus no sentido pedido.
  String origem(String sentido) => sentido == 'volta' ? pontoB : pontoA;

  String _codigo(String dia, String sentido, int i) {
    final v = variantes[dia]?[sentido];
    return v == null || i < 0 || i >= v.length ? '' : v[i];
  }

  Trajeto? trajeto(String dia, String sentido, int i) =>
      trajetos[sentido]?[_codigo(dia, sentido, i)];

  /// De onde sai aquele horário: alguns partem do meio do caminho.
  String saida(String dia, String sentido, int i) {
    final t = trajeto(dia, sentido, i);
    return t == null || t.sai.isEmpty ? origem(sentido) : t.sai;
  }

  /// Letra do horário na tabela, quando ele foge do trajeto mais comum.
  String letra(String dia, String sentido, int i) {
    final c = _codigo(dia, sentido, i);
    return c.isEmpty || explica(sentido, c).isEmpty ? '' : c;
  }

  /// O que muda no trajeto daquela letra, em uma frase.
  String explica(String sentido, String codigo) {
    final t = trajetos[sentido]?[codigo];
    if (t == null || t.sai.isEmpty) {
      final l = legenda[codigo] ?? '';
      return l.length > 2 && l != 'Regular' ? 'via $l' : '';
    }
    final comum = trajetos[sentido]?[''];
    final partes = [
      if (t.sai != comum?.sai) 'sai de ${t.sai}',
      if (t.vai != comum?.vai) 'vai até ${t.vai}',
      if (t.via.isNotEmpty) 'via ${t.via}',
      if (t.passa.isNotEmpty) 'passa por ${t.passa}',
    ];
    return partes.isEmpty ? 'trajeto diferente' : partes.join(', ');
  }

  late final String _principal = semAcento('$linha $nome $pontoA $pontoB');
  late final String _tudo = semAcento(
    [
      _principal,
      ...legenda.values,
      for (final s in trajetos.values)
        for (final t in s.values) ...[
          t.sai,
          t.vai,
          t.via,
          ...t.bairros,
          ...t.ruas,
        ],
    ].join(' '),
  );

  static bool _tem(String alvo, String busca) =>
      semAcento(busca).split(' ').every(alvo.contains);

  bool combina(String busca) => _tem(_tudo, busca);

  /// A busca está no número, no nome ou nos pontos, não só no caminho.
  bool combinaNome(String busca) => _tem(_principal, busca);
}

String semAcento(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüç', para = 'aaaaaeeeeiiiiooooouuuuc';
  // Aracy e Araci, Jockey e Jockei: y e i valem o mesmo na busca.
  return s.toLowerCase().split('').map((c) {
    final i = de.indexOf(c);
    return i < 0 ? (c == 'y' ? 'i' : c) : para[i];
  }).join();
}
