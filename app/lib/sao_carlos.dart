import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'config.dart';
import 'tema.dart';

/// São Carlos: portal oficial da concessionária SOU, aberto dentro do app.
class SaoCarlos extends StatefulWidget {
  const SaoCarlos({super.key});
  @override
  State<SaoCarlos> createState() => _SaoCarlosState();
}

class _SaoCarlosState extends State<SaoCarlos> {
  late final WebViewController _web;
  bool _carregando = true, _falhou = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _carregando = false);
        },
        onWebResourceError: (e) {
          if ((e.isForMainFrame ?? false) && mounted) {
            setState(() {
              _falhou = true;
              _carregando = false;
            });
          }
        },
        onNavigationRequest: (r) {
          final u = Uri.parse(r.url);
          if (!r.isMainFrame || u.host.endsWith('bus2.info')) {
            return NavigationDecision.navigate;
          }
          launchUrl(u, mode: LaunchMode.externalApplication);
          return NavigationDecision.prevent;
        },
      ));
    _abrir();
  }

  void _abrir() {
    _falhou = false;
    _carregando = true;
    _web.loadRequest(Uri.parse(AppConfig.saoCarlosUrl));
  }

  @override
  Widget build(BuildContext context) {
    if (_falhou) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off, size: 44, color: Cor.apoio),
          const SizedBox(height: 12),
          const Text('Sem internet', style: Txt.secao),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: () => setState(_abrir),
              child: const Text('Tentar de novo')),
        ]),
      );
    }
    return Stack(children: [
      // Composição híbrida: no modo padrão a imagem do portal pode congelar.
      WebViewWidget.fromPlatformCreationParams(
        params: AndroidWebViewWidgetCreationParams(
          controller: _web.platform,
          displayWithHybridComposition: true,
          gestureRecognizers: {
            Factory<OneSequenceGestureRecognizer>(
                () => EagerGestureRecognizer())
          },
        ),
      ),
      if (_carregando)
        const Center(child: CircularProgressIndicator(color: Cor.destaque)),
    ]);
  }
}
