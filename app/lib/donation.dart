import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'pix.dart';
import 'tema.dart';

/// Abre a folha de doação Pix (QR + chave + copia e cola), tudo gerado local.
Future<void> showDonationSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _DonationSheet(),
  );
}

class _DonationSheet extends StatelessWidget {
  const _DonationSheet();

  void _copy(BuildContext c, String text, String msg) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final code = Pix.copiaECola();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Apoie o aplicativo',
              style: Txt.secao,
            ),
            const SizedBox(height: 8),
            const Text(
              'App gratuito, sem propaganda e sem coletar dados. Se ele te ajuda '
              'no dia a dia, um Pix de qualquer valor ajuda a manter o projeto.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: code,
                version: QrVersions.auto,
                size: 200,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Aponte a câmera do seu banco para o QR',
              style: TextStyle(fontSize: 12, color: Cor.apoio),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () => _copy(context, Pix.chave, 'Chave Pix copiada'),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Cor.elevado,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Chave Pix (aleatória)',
                              style: TextStyle(
                                  fontSize: 12, color: Cor.apoio)),
                          SizedBox(height: 2),
                          Text(Pix.chave,
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const Icon(Icons.copy, size: 20, color: Cor.destaque),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () =>
                    _copy(context, code, 'Código Pix copiado'),
                icon: const Icon(Icons.copy),
                label: const Text('Copiar Pix copia e cola'),
                style:
                    FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
