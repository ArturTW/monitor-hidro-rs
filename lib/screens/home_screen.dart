import 'package:flutter/material.dart';
import '../models/estacao.dart';
import '../services/api_service.dart';
import '../services/notificacao_service.dart';
import '../widgets/estacao_card.dart';
import 'detalhes_screen.dart';

class HomeScreen extends StatelessWidget {
  final List<Estacao> estacoes;
  final List<String> codigosFavoritos;
  final DateTime? ultimaAtualizacao;
  final bool carregando;
  final String? mensagemErro;
  final Future<void> Function() onRecarregar;
  final Future<void> Function(String codigo) onAlternarFavorito;
  final VoidCallback onIrParaEstacoes;

  const HomeScreen({
    super.key,
    required this.estacoes,
    required this.codigosFavoritos,
    required this.ultimaAtualizacao,
    required this.carregando,
    required this.mensagemErro,
    required this.onRecarregar,
    required this.onAlternarFavorito,
    required this.onIrParaEstacoes,
  });

  String _formatarDataHora(DateTime? dt) {
    if (dt == null) return '--/--/---- --:--';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final a = dt.year;
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$a às $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final favoritas =
        estacoes.where((e) => codigosFavoritos.contains(e.codigo)).toList();

    // Contadores por nível de alerta entre as estações favoritas
    int qtdNormal = 0, qtdAtencao = 0, qtdAlerta = 0, qtdEmergencia = 0;
    for (final e in favoritas) {
      switch (e.nivelAlerta) {
        case NivelAlerta.normal:
          qtdNormal++;
          break;
        case NivelAlerta.atencao:
          qtdAtencao++;
          break;
        case NivelAlerta.alerta:
          qtdAlerta++;
          break;
        case NivelAlerta.emergencia:
          qtdEmergencia++;
          break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitor Hidro RS'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            tooltip: 'Testar Notificação (HM-07)',
            onPressed: () async {
              await NotificacaoService().testarNotificacao();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notificação de teste enviada!'),
                  ),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar dados',
            onPressed: onRecarregar,
          ),
        ],
      ),
      body: _construirCorpo(
        context,
        favoritas,
        qtdNormal,
        qtdAtencao,
        qtdAlerta,
        qtdEmergencia,
      ),
    );
  }

  Widget _construirCorpo(
    BuildContext context,
    List<Estacao> favoritas,
    int qtdNormal,
    int qtdAtencao,
    int qtdAlerta,
    int qtdEmergencia,
  ) {
    if (carregando) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Buscando dados hidrometeorológicos...'),
          ],
        ),
      );
    }

    if (mensagemErro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 56, color: Colors.grey),
              const SizedBox(height: 12),
              Text(
                mensagemErro!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRecarregar,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRecarregar,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // Barra de última atualização (HM-09) e aviso se estiver em modo Mock
          Container(
            color: Colors.blue.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.update, size: 16, color: Color(0xFF1565C0)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Última atualização: ${_formatarDataHora(ultimaAtualizacao)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                if (ApiService.usarDadosMock)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade200,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'MODO TESTE',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),

          // Resumo visual por status (HM-01)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Resumo das Estações Favoritas',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _cardResumo('Normal', qtdNormal, NivelAlerta.normal.cor),
                _cardResumo('Atenção', qtdAtencao, NivelAlerta.atencao.cor),
                _cardResumo('Alerta', qtdAlerta, NivelAlerta.alerta.cor),
                _cardResumo('Emerg.', qtdEmergencia, NivelAlerta.emergencia.cor),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 6),
            child: Text(
              'Estações Acompanhadas',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),

          // Lista de favoritas ou estado vazio orientando o usuário
          if (favoritas.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.star_outline, size: 48, color: Colors.grey),
                      const SizedBox(height: 10),
                      const Text(
                        'Você ainda não favoritou nenhuma estação.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Toque na estrela de uma estação para acompanhar o risco de enchentes por aqui.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: onIrParaEstacoes,
                        icon: const Icon(Icons.search),
                        label: const Text('Explorar Estações'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ...favoritas.map(
              (estacao) => EstacaoCard(
                estacao: estacao,
                ehFavorita: true,
                onToggleFavorito: () => onAlternarFavorito(estacao.codigo),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetalhesScreen(
                        estacao: estacao,
                        ehFavorita: true,
                        onAlternarFavorito: () =>
                            onAlternarFavorito(estacao.codigo),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _cardResumo(String titulo, int quantidade, Color cor) {
    return Expanded(
      child: Card(
        color: cor.withValues(alpha: 0.12),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: cor),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            children: [
              Text(
                quantidade.toString(),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: cor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                titulo,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: cor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}