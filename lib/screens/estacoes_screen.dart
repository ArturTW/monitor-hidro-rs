import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/estacao.dart';
import '../widgets/estacao_card.dart';
import 'detalhes_screen.dart';

class EstacoesScreen extends StatefulWidget {
  final List<Estacao> estacoes;
  final List<String> codigosFavoritos;
  final DateTime? ultimaAtualizacao;
  final bool carregando;
  final String? mensagemErro;
  final Future<void> Function() onRecarregar;
  final Future<void> Function(String codigo) onAlternarFavorito;

  const EstacoesScreen({
    super.key,
    required this.estacoes,
    required this.codigosFavoritos,
    required this.ultimaAtualizacao,
    required this.carregando,
    required this.mensagemErro,
    required this.onRecarregar,
    required this.onAlternarFavorito,
  });

  @override
  State<EstacoesScreen> createState() => _EstacoesScreenState();
}

class _EstacoesScreenState extends State<EstacoesScreen> {
  bool _exibirMapa = false;
  String _textoBusca = '';
  String _regiaoSelecionada = 'Todas';
  String _tipoSelecionado = 'Todos';

  @override
  Widget build(BuildContext context) {
    // Monta dinamicamente as regiões disponíveis a partir das estações carregadas
    final regioes = <String>{'Todas', ...widget.estacoes.map((e) => e.regiao)}.toList();
    final tipos = ['Todos', 'Hidrometeorológica', 'Fluviométrica', 'Meteorológica'];

    // Aplica busca e filtros (HM-05)
    final estacoesFiltradas = widget.estacoes.where((e) {
      final termo = _textoBusca.toLowerCase().trim();
      final bateBusca = termo.isEmpty ||
          e.nome.toLowerCase().contains(termo) ||
          e.municipio.toLowerCase().contains(termo);

      final bateRegiao =
          _regiaoSelecionada == 'Todas' || e.regiao == _regiaoSelecionada;

      final bateTipo = _tipoSelecionado == 'Todos' || e.tipo == _tipoSelecionado;

      return bateBusca && bateRegiao && bateTipo;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estações de Monitoramento'),
        actions: [
          // Botão para alternar entre Lista e Mapa (HM-02)
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => setState(() => _exibirMapa = !_exibirMapa),
            icon: Icon(_exibirMapa ? Icons.list : Icons.map),
            label: Text(_exibirMapa ? 'Lista' : 'Mapa'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Campo de busca e dropdowns de filtro (HM-05)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar por estação ou município...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                isDense: true,
              ),
              onChanged: (valor) => setState(() => _textoBusca = valor),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: regioes.contains(_regiaoSelecionada)
                        ? _regiaoSelecionada
                        : 'Todas',
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Região',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: regioes
                        .map((r) => DropdownMenuItem(
                              value: r,
                              child: Text(r, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _regiaoSelecionada = val);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _tipoSelecionado,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tipo',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: tipos
                        .map((t) => DropdownMenuItem(
                              value: t,
                              child: Text(t, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _tipoSelecionado = val);
                    },
                  ),
                ),
              ],
            ),
          ),

          // Conteúdo principal: Loading, Erro, Mapa ou Lista
          Expanded(
            child: _construirConteudo(estacoesFiltradas),
          ),
        ],
      ),
    );
  }

  Widget _construirConteudo(List<Estacao> estacoesFiltradas) {
    if (widget.carregando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.mensagemErro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(widget.mensagemErro!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: widget.onRecarregar,
                child: const Text('Recarregar'),
              ),
            ],
          ),
        ),
      );
    }

    if (estacoesFiltradas.isEmpty) {
      return const Center(
        child: Text('Nenhuma estação encontrada com os filtros selecionados.'),
      );
    }

    if (_exibirMapa) {
      return _construirMapa(estacoesFiltradas);
    }

    return RefreshIndicator(
      onRefresh: widget.onRecarregar,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 4, bottom: 20),
        itemCount: estacoesFiltradas.length,
        itemBuilder: (context, index) {
          final estacao = estacoesFiltradas[index];
          final ehFav = widget.codigosFavoritos.contains(estacao.codigo);

          return EstacaoCard(
            estacao: estacao,
            ehFavorita: ehFav,
            onToggleFavorito: () => widget.onAlternarFavorito(estacao.codigo),
            onTap: () => _abrirDetalhes(estacao, ehFav),
          );
        },
      ),
    );
  }

  /// Mapa interativo com OpenStreetMap e pinos coloridos conforme o alerta (HM-02).
  Widget _construirMapa(List<Estacao> estacoesFiltradas) {
    // Centraliza no Rio Grande do Sul
    const centroRS = LatLng(-29.75, -52.0);

    return FlutterMap(
      options: const MapOptions(
        initialCenter: centroRS,
        initialZoom: 7.2,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'br.edu.faculdade.monitor_hidro_rs',
        ),
        MarkerLayer(
          markers: estacoesFiltradas.map((estacao) {
            final cor = estacao.nivelAlerta.cor;
            final ehFav = widget.codigosFavoritos.contains(estacao.codigo);

            return Marker(
              point: LatLng(estacao.latitude, estacao.longitude),
              width: 44,
              height: 44,
              child: GestureDetector(
                onTap: () => _abrirDetalhes(estacao, ehFav),
                child: Container(
                  decoration: BoxDecoration(
                    color: cor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 4),
                    ],
                  ),
                  child: const Icon(
                    Icons.water_drop,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  void _abrirDetalhes(Estacao estacao, bool ehFav) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetalhesScreen(
          estacao: estacao,
          ehFavorita: ehFav,
          onAlternarFavorito: () => widget.onAlternarFavorito(estacao.codigo),
        ),
      ),
    );
  }
}