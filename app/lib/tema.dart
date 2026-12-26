import 'package:flutter/material.dart';

/// Cores, fontes e tamanhos do aplicativo (os mesmos do desenho).
class Cor {
  static const fundo = Color(0xFF121014);
  static const superficie = Color(0xFF1D1A20);
  static const elevado = Color(0xFF2A262E);
  static const linha = Color(0xFF3A353F);
  static const texto = Color(0xFFF6F2EF);
  static const apoio = Color(0xFFABA4AE);
  static const passado = Color(0xFF7E7783);
  static const destaque = Color(0xFF3DDC97);
  static const sobre = Color(0xFF0C0A0E);
}

class Txt {
  static const _t = 'Titulo', _c = 'Texto', _f = 'TextoForte';
  static const titulo =
      TextStyle(fontFamily: _t, fontSize: 30, height: 34 / 30, color: Cor.texto);
  static const secao =
      TextStyle(fontFamily: _t, fontSize: 18, height: 24 / 18, color: Cor.texto);
  static const numero =
      TextStyle(fontFamily: _t, fontSize: 44, height: 48 / 44, color: Cor.texto);
  static const corpo =
      TextStyle(fontFamily: _c, fontSize: 15, height: 22 / 15, color: Cor.texto);
  static const botao =
      TextStyle(fontFamily: _f, fontSize: 15, height: 20 / 15, color: Cor.texto);
  static const legenda =
      TextStyle(fontFamily: _c, fontSize: 13, height: 18 / 13, color: Cor.apoio);
}

ThemeData tema() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Texto',
      scaffoldBackgroundColor: Cor.fundo,
      colorScheme: const ColorScheme.dark(
        primary: Cor.destaque,
        onPrimary: Cor.sobre,
        surface: Cor.superficie,
        onSurface: Cor.texto,
        onSurfaceVariant: Cor.apoio,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Cor.superficie, dragHandleColor: Cor.linha),
      snackBarTheme: const SnackBarThemeData(
          backgroundColor: Cor.elevado,
          contentTextStyle: Txt.corpo,
          behavior: SnackBarBehavior.floating),
    );

/// Opção arredondada (cidade, dia da semana).
class Opcao extends StatelessWidget {
  final String texto;
  final bool ativa;
  final VoidCallback aoTocar;
  const Opcao(
      {super.key,
      required this.texto,
      required this.ativa,
      required this.aoTocar});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: ativa,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: ativa ? Cor.destaque : Cor.superficie,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(texto,
                  style: Txt.botao
                      .copyWith(color: ativa ? Cor.sobre : Cor.texto)),
            ),
          ),
        ),
      );
}

class Cartao extends StatelessWidget {
  final Widget child;
  final VoidCallback? aoTocar;
  final double raio;
  const Cartao({super.key, required this.child, this.aoTocar, this.raio = 18});

  @override
  Widget build(BuildContext context) => Material(
        color: Cor.superficie,
        borderRadius: BorderRadius.circular(raio),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: aoTocar,
          child: Padding(padding: const EdgeInsets.all(14), child: child),
        ),
      );
}
