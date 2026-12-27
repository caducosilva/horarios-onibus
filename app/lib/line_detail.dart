import 'dart:async';

import 'package:flutter/material.dart';

import 'horario.dart';
import 'models.dart';
import 'tema.dart';

class TelaLinha extends StatefulWidget {
  final BusLine linha;
  final bool favorita;
  final VoidCallback aoFavoritar;
  const TelaLinha({
    super.key,
    required this.linha,
    required this.favorita,
    required this.aoFavoritar,
  });

  @override
  State<TelaLinha> createState() => _TelaLinhaState();
}

class _TelaLinhaState extends State<TelaLinha> {
  late bool _favorita = widget.favorita;
  late String _dia;
  String _sentido = 'ida';

  /// Horário tocado na tabela, para ver o caminho dele.
  int? _tocado;
  Timer? _relogio;

  @override
  void initState() {
    super.initState();
    final dias = widget.linha.horarios.keys;
    final agora = DateTime.now();
    final hoje =
        proximo(widget.linha, _sentido, agora)?.dia ??
        tabelaDoDia(widget.linha, diaDeOperacao(agora));
    _dia = dias.contains(hoje) ? hoje : dias.first;
    _relogio = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _relogio?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.linha;
    final agora = DateTime.now();
    final horas = l.horarios[_dia]?[_sentido] ?? const <String>[];
    final p = proximo(l, _sentido, agora);
    final hoje = p?.dia ?? tabelaDoDia(l, diaDeOperacao(agora));
    final marcado = _dia == hoje && p?.falta != null ? p!.indice : -1;
    final acabou = _dia == hoje && p?.falta == null;
    final temVolta = l.horarios.values.any(
      (d) => (d['volta'] ?? const []).isNotEmpty,
    );
    final origem = l.origem(_sentido);
    final proximoSai = p == null || p.indice < 0
        ? origem
        : l.saida(p.dia, _sentido, p.indice);
    final caminho = p == null || p.indice < 0
        ? null
        : l.trajeto(p.dia, _sentido, p.indice);
    final depois = marcado < 0
        ? const <String>[]
        : horas.skip(marcado + 1).take(3).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            4,
            16,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Row(
              children: [
                Transform.translate(
                  offset: const Offset(-12, 0),
                  child: IconButton(
                    tooltip: 'Voltar',
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Cor.texto,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: _favorita
                      ? 'Tirar de Minhas linhas'
                      : 'Guardar em Minhas linhas',
                  icon: Icon(
                    _favorita ? Icons.star : Icons.star_border,
                    color: _favorita ? Cor.destaque : Cor.apoio,
                  ),
                  onPressed: () {
                    widget.aoFavoritar();
                    setState(() => _favorita = !_favorita);
                  },
                ),
              ],
            ),
            Text(
              'Linha ${l.linha}',
              style: Txt.legenda.copyWith(color: Cor.destaque),
            ),
            Text(l.nome, style: Txt.titulo),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final d in nomesDosDias.keys)
                  if (l.horarios.containsKey(d))
                    Opcao(
                      texto: nomesDosDias[d]!,
                      ativa: d == _dia,
                      aoTocar: () => setState(() {
                        _dia = d;
                        _tocado = null;
                      }),
                    ),
              ],
            ),
            const SizedBox(height: 8),
            if (p != null)
              Cartao(
                raio: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Próximo saindo de $proximoSai', style: Txt.legenda),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      children: [
                        Text(p.hora, style: Txt.numero),
                        Text(
                          p.quando,
                          style: Txt.secao.copyWith(color: Cor.destaque),
                        ),
                      ],
                    ),
                    if (caminho != null && _resumo(caminho).isNotEmpty)
                      Text(_resumo(caminho), style: Txt.legenda),
                    if (depois.isNotEmpty)
                      Text('Depois: ${depois.join(', ')}', style: Txt.legenda),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: Text('Saindo de $origem', style: Txt.secao)),
                if (temVolta && !l.circular)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _sentido = _sentido == 'ida' ? 'volta' : 'ida';
                      _tocado = null;
                    }),
                    icon: const Icon(Icons.swap_vert, size: 20),
                    label: const Text('Inverter'),
                    style: TextButton.styleFrom(
                      foregroundColor: Cor.destaque,
                      textStyle: Txt.botao,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (horas.isEmpty)
              const Text('Não sai deste ponto neste dia.', style: Txt.corpo)
            else
              _grade(horas, acabou ? horas.length : marcado),
            ..._legendas(horas),
            ..._caminho(horas, marcado),
          ],
        ),
      ),
    );
  }

  Widget _grade(List<String> horas, int marcado) {
    final escala = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (_, c) {
        final colunas = (c.maxWidth / (80 * escala)).floor().clamp(2, 10);
        final largura = ((c.maxWidth - 8 * (colunas - 1)) / colunas)
            .floorToDouble();
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < horas.length; i++)
              GestureDetector(
                onTap: () => setState(() => _tocado = i),
                child: Container(
                  width: largura,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: i == marcado
                        ? Cor.destaque
                        : i == _tocado
                        ? Cor.linha
                        : Cor.superficie,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text.rich(
                    TextSpan(
                      text: horas[i],
                      children: [
                        if (_codigo(i).isNotEmpty)
                          TextSpan(
                            text: ' ${_codigo(i)}',
                            style: Txt.legenda.copyWith(
                              color: i == marcado ? Cor.sobre : Cor.apoio,
                            ),
                          ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: Txt.botao.copyWith(
                      color: i == marcado
                          ? Cor.sobre
                          : i < marcado
                          ? Cor.passado
                          : Cor.texto,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  String _codigo(int i) => widget.linha.letra(_dia, _sentido, i);

  /// "Até X, via Y" do ônibus que vem aí.
  String _resumo(Trajeto t) => [
    if (t.vai.isNotEmpty && t.vai != t.sai) 'Até ${t.vai}',
    if (t.via.isNotEmpty) t.vai.isEmpty ? 'Via ${t.via}' : 'via ${t.via}',
  ].join(', ');

  /// Bairros e ruas do horário tocado ou, sem toque, do próximo ônibus.
  List<Widget> _caminho(List<String> horas, int marcado) {
    if (horas.isEmpty) return const [];
    final i = _tocado ?? (marcado < 0 ? 0 : marcado);
    final t = widget.linha.trajeto(_dia, _sentido, i);
    if (t == null || t.ruas.isEmpty) return const [];
    return [
      const SizedBox(height: 22),
      const Text('Por onde passa', style: Txt.secao),
      const SizedBox(height: 4),
      Text(
        'Ônibus das ${horas[i]}. Toque em outro horário para ver o dele.',
        style: Txt.legenda,
      ),
      const SizedBox(height: 10),
      Cartao(
        raio: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (t.sai.isNotEmpty) ...[
              Text(
                t.sai == t.vai
                    ? 'Circular de ${t.sai}'
                    : '${t.sai} até ${t.vai}',
                style: Txt.botao,
              ),
              const SizedBox(height: 12),
            ],
            if (t.bairros.isNotEmpty) ...[
              const Text('Bairros', style: Txt.legenda),
              const SizedBox(height: 2),
              Text(t.bairros.join(', '), style: Txt.corpo),
              const SizedBox(height: 12),
            ],
            const Text('Ruas, na ordem', style: Txt.legenda),
            const SizedBox(height: 2),
            Text(t.ruas.join(', '), style: Txt.corpo),
          ],
        ),
      ),
    ];
  }

  List<Widget> _legendas(List<String> horas) {
    final usados = {
      for (var i = 0; i < horas.length; i++)
        if (_codigo(i).isNotEmpty) _codigo(i),
    }.toList()..sort();
    return [
      if (usados.isNotEmpty) const SizedBox(height: 16),
      for (final c in usados)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '$c: ${widget.linha.explica(_sentido, c)}',
            style: Txt.legenda,
          ),
        ),
    ];
  }
}
