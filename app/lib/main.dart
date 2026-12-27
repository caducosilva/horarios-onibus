import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';
import 'donation.dart';
import 'horario.dart';
import 'line_detail.dart';
import 'models.dart';
import 'schedule_repository.dart';
import 'tema.dart';
import 'update_service.dart';

void main() => runApp(const HorariosOnibusApp());

const mogi = 'Mogi das Cruzes';
const saoCarlos = 'São Carlos';

class HorariosOnibusApp extends StatelessWidget {
  /// Dados prontos, usados nos testes.
  final SchedulesData? dados;
  const HorariosOnibusApp({super.key, this.dados});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: AppConfig.appName,
    debugShowCheckedModeBanner: false,
    theme: tema(),
    home: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Cor.fundo,
      ),
      child: Inicio(dados: dados),
    ),
  );
}

class Inicio extends StatefulWidget {
  final SchedulesData? dados;
  const Inicio({super.key, this.dados});
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> with WidgetsBindingObserver {
  final _repo = ScheduleRepository();
  final _busca = TextEditingController();
  SchedulesData? _dados;
  Set<String> _favoritas = {};
  String _cidade = mogi;
  ReleaseInfo? _versaoNova;
  Timer? _relogio;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _relogio = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
    _abrir();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _relogio?.cancel();
    _busca.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  Future<void> _abrir() async {
    if (widget.dados != null) {
      _dados = widget.dados;
      return;
    }
    final dados = await _repo.loadLocal();
    final favoritas = await _repo.favoritas();
    final cidade = await _repo.cidade();
    if (!mounted) return;
    setState(() {
      _dados = dados;
      _favoritas = favoritas;
      _cidade = cidade == saoCarlos ? saoCarlos : mogi;
    });
    // Horário novo entra sozinho, sem perguntar.
    final remoto = await _repo.checkRemote();
    if (remoto != null && remoto.isNewer && remoto.data.linhas.isNotEmpty) {
      await _repo.applyPending(remoto.data);
      if (mounted) setState(() => _dados = remoto.data);
    }
    final versao = await UpdateService().checkAppUpdate();
    if (mounted && versao != null) setState(() => _versaoNova = versao);
  }

  void _trocarCidade(String c) {
    FocusScope.of(context).unfocus();
    setState(() => _cidade = c);
    _repo.salvarCidade(c);
  }

  void _favoritar(BusLine l) {
    setState(() {
      if (!_favoritas.remove(l.chave)) _favoritas.add(l.chave);
    });
    _repo.salvarFavoritas(_favoritas);
  }

  Future<void> _abrirLinha(BusLine l) async {
    FocusScope.of(context).unfocus();
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TelaLinha(
          linha: l,
          favorita: _favoritas.contains(l.chave),
          aoFavoritar: () => _favoritar(l),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
              child: Row(
                children: [
                  const Expanded(child: Text('Ônibus', style: Txt.titulo)),
                  IconButton(
                    tooltip: 'Apoiar com Pix',
                    icon: const Icon(Icons.favorite_border, color: Cor.apoio),
                    onPressed: () => showDonationSheet(context),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final c in const [mogi, saoCarlos]) ...[
                    Opcao(
                      texto: c,
                      ativa: c == _cidade,
                      aoTocar: () => _trocarCidade(c),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: _dados == null
                  ? const Center(
                      child: CircularProgressIndicator(color: Cor.destaque),
                    )
                  : _lista(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lista() {
    final agora = DateTime.now();
    final busca = _busca.text.trim();
    final daCidade = _dados!.linhas.where(
      (l) => l.cidade == _cidade && l.combina(busca),
    );
    // Primeiro as que têm a busca no nome; depois as que só passam por lá.
    final achadas = [
      ...daCidade.where((l) => l.combinaNome(busca)),
      ...daCidade.where((l) => !l.combinaNome(busca)),
    ];
    final minhas = busca.isEmpty
        ? achadas.where((l) => _favoritas.contains(l.chave)).toList()
        : const <BusLine>[];
    final itens = <Widget>[
      TextField(
        controller: _busca,
        style: Txt.corpo,
        cursorColor: Cor.destaque,
        textInputAction: TextInputAction.search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Linha, bairro ou rua',
          hintStyle: Txt.corpo.copyWith(color: Cor.apoio),
          filled: true,
          fillColor: Cor.superficie,
          prefixIcon: const Icon(Icons.search, color: Cor.apoio),
          suffixIcon: busca.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Limpar busca',
                  icon: const Icon(Icons.close, color: Cor.apoio),
                  onPressed: () => setState(_busca.clear),
                ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(25),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      if (_versaoNova != null) _avisoVersao(_versaoNova!),
      if (minhas.isNotEmpty) ...[
        const _Secao('Minhas linhas'),
        for (final l in minhas) _cartao(l, agora),
        const _Secao('Todas as linhas'),
      ] else
        const SizedBox(height: 14),
    ];
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: itens.length + achadas.length + 1,
      itemBuilder: (_, i) {
        if (i < itens.length) return itens[i];
        final k = i - itens.length;
        if (k < achadas.length) return _cartao(achadas[k], agora);
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            achadas.isEmpty
                ? 'Nenhuma linha com "$busca"'
                : 'Horários da ${_cidade == mogi ? 'Prefeitura' : 'SOU'} em '
                      '${_data(_dados!.atualizado[_cidade] ?? _dados!.dataVersao)}',
            textAlign: TextAlign.center,
            style: Txt.legenda,
          ),
        );
      },
    );
  }

  Widget _cartao(BusLine l, DateTime agora) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: CartaoLinha(linha: l, agora: agora, aoTocar: () => _abrirLinha(l)),
  );

  Widget _avisoVersao(ReleaseInfo v) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Cartao(
      aoTocar: () => launchUrl(
        Uri.parse(v.apkUrl ?? v.htmlUrl),
        mode: LaunchMode.externalApplication,
      ),
      child: Row(
        children: [
          const Icon(Icons.download, color: Cor.destaque),
          const SizedBox(width: 12),
          Expanded(child: Text('Baixar a versão ${v.tag}', style: Txt.botao)),
        ],
      ),
    ),
  );

  String _data(String iso) {
    final p = iso.split('T').first.split('-');
    return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : iso;
  }
}

class _Secao extends StatelessWidget {
  final String texto;
  const _Secao(this.texto);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Text(texto, style: Txt.secao),
  );
}

class CartaoLinha extends StatelessWidget {
  final BusLine linha;
  final DateTime agora;
  final VoidCallback aoTocar;
  const CartaoLinha({
    super.key,
    required this.linha,
    required this.agora,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final p = proximo(linha, 'ida', agora);
    final apagado = p?.falta == null;
    final saida = apagado ? linha.pontoA : linha.saida(p!.dia, 'ida', p.indice);
    return Cartao(
      aoTocar: aoTocar,
      child: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 62, minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: Cor.elevado,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              linha.linha,
              textAlign: TextAlign.center,
              style: Txt.botao.copyWith(color: Cor.destaque),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  linha.nome,
                  style: Txt.botao,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  saida,
                  style: Txt.legenda,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (p == null)
            const Text('Hoje não', style: Txt.legenda)
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  p.hora,
                  style: Txt.secao.copyWith(
                    color: apagado ? Cor.apoio : Cor.texto,
                  ),
                ),
                Text(
                  p.quando,
                  style: Txt.legenda.copyWith(
                    color: apagado ? Cor.apoio : Cor.destaque,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
