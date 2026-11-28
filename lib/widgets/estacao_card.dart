import 'package:flutter/material.dart';
import '../models/estacao.dart';

class EstacaoCard extends StatelessWidget {
  final Estacao estacao;
  final bool ehFavorita;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorito;

  const EstacaoCard({
    super.key,
    required this.estacao,
    required this.ehFavorita,
    required this.onTap,
    required this.onToggleFavorito,
  });

  @override
  Widget build(BuildContext context) {
    final nivel = estacao.nivelAlerta;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Linha superior: Nome da estação + Selo de status + Botão favorito
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          estacao.nome,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${estacao.municipio} • ${estacao.tipo}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: nivel.cor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: nivel.cor),
                    ),
                    child: Text(
                      nivel.rotulo,
                      style: TextStyle(
                        color: nivel.cor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      ehFavorita ? Icons.star : Icons.star_border,
                      color: ehFavorita ? Colors.amber.shade700 : Colors.grey,
                    ),
                    tooltip: ehFavorita ? 'Remover dos favoritos' : 'Favoritar estação',
                    onPressed: onToggleFavorito,
                  ),
                ],
              ),
              const Divider(height: 16),

              // Linha inferior: Dados rápidos de chuva e nível do rio
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _infoRapida(
                    Icons.water_drop,
                    'Chuva 24h',
                    '${estacao.mm24.toStringAsFixed(1)} mm',
                  ),
                  _infoRapida(
                    Icons.waves,
                    'Nível do Rio',
                    estacao.nivelRio != null
                        ? '${estacao.nivelRio!.toStringAsFixed(2)} m'
                        : 'Não se aplica',
                  ),
                  if (estacao.dadosAtrasados)
                    const Tooltip(
                      message: 'Dados sem atualização há mais de 3 horas',
                      child: Row(
                        children: [
                          Icon(Icons.schedule, size: 16, color: Colors.orange),
                          SizedBox(width: 4),
                          Text(
                            'Atrasado',
                            style: TextStyle(fontSize: 12, color: Colors.orange),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRapida(IconData icone, String titulo, String valor) {
    return Row(
      children: [
        Icon(icone, size: 18, color: const Color(0xFF1565C0)),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            Text(valor, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ],
    );
  }
}