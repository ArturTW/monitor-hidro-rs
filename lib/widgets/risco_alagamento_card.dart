import 'package:flutter/material.dart';
import '../models/estacao.dart';

class RiscoAlagamentoCard extends StatelessWidget {
  final Estacao estacao;

  const RiscoAlagamentoCard({super.key, required this.estacao});

  @override
  Widget build(BuildContext context) {
    final nivel = estacao.nivelAlerta;

    return Card(
      color: nivel.cor.withValues(alpha: 0.12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: nivel.cor, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: nivel.cor, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Potencial Risco de Alagamento: ${nivel.rotulo}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: nivel.cor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    nivel.descricaoRiscoAlagamento,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}