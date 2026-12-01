import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/estacao.dart';
import '../services/api_service.dart';
import '../widgets/risco_alagamento_card.dart';

class DetalhesScreen extends StatefulWidget {
  final Estacao estacao;
  final bool ehFavorita;
  final Future<void> Function() onAlternarFavorito;

  const DetalhesScreen({
    super.key,
    required this.estacao,
    required this.ehFavorita,
    required this.onAlternarFavorito,
  });

  @override
  State<DetalhesScreen> createState() => _DetalhesScreenState();
}

class _DetalhesScreenState extends State<DetalhesScreen> {
  final ApiService _apiService = ApiService();

  late bool _favoritaAtual;
  int _periodoHoras = 24; // Filtro de período para o gráfico (24h, 48h, 72h)
  bool _mostrarNivelRioNoGrafico = false;
  bool _carregandoHistorico = true;
  List<MedicaoHistorico> _historico = [];

  @override
  void initState() {
    super.initState();
    _favoritaAtual = widget.ehFavorita;
    _carregarHistorico();
  }

  Future<void> _carregarHistorico() async {
    setState(() => _carregandoHistorico = true);
    final dados = await _apiService.buscarHistoricoEstacao(
      widget.estacao.codigo,
      horas: _periodoHoras,
    );
    if (mounted) {
      setState(() {
        _historico = dados;
        _carregandoHistorico = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.estacao;

    return Scaffold(
      appBar: AppBar(
        title: Text(e.nome),
        actions: [
          IconButton(
            icon: Icon(_favoritaAtual ? Icons.star : Icons.star_border),
            onPressed: () async {
              await widget.onAlternarFavorito();
              setState(() => _favoritaAtual = !_favoritaAtual);
            },
          ),
        ],
      ),
      body: ListView(
        
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).padding.bottom,
        ),
        children: [
          // Cabeçalho da estação
          Text(
            '${e.municipio} • Bacia: ${e.bacia}',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
          ),
          const SizedBox(height: 12),

          // Card de Potencial Risco de Alagamento
          RiscoAlagamentoCard(estacao: e),
          const SizedBox(height: 16),

          // Nível do Rio e Chuva Acumulada
          const Text(
            'Medições Hidrológicas',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.1,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              _itemMetrica(
                'Nível do Rio',
                e.nivelRio != null ? '${e.nivelRio!.toStringAsFixed(2)} m' : 'N/D',
                Icons.waves,
              ),
              _itemMetrica(
                'Chuva 24h',
                '${e.mm24.toStringAsFixed(1)} mm',
                Icons.water_drop,
              ),
              _itemMetrica(
                'Chuva 48h',
                '${e.mm48.toStringAsFixed(1)} mm',
                Icons.water_drop_outlined,
              ),
              _itemMetrica(
                'Chuva 72h',
                '${e.mm72.toStringAsFixed(1)} mm',
                Icons.umbrella,
              ),
            ],
          ),

          // Dados Meteorológicos Extras retornados pela API
          const SizedBox(height: 16),
          const Text(
            'Condições Meteorológicas',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _miniDado(
                    'Temp.',
                    e.temperatura != null ? '${e.temperatura!.toStringAsFixed(1)} °C' : '-',
                  ),
                  _miniDado(
                    'Umidade',
                    e.umidade != null ? '${e.umidade!.toStringAsFixed(0)}%' : '-',
                  ),
                  _miniDado(
                    'Pressão',
                    e.pressaoAtmosferica != null
                        ? '${e.pressaoAtmosferica!.toStringAsFixed(0)} hPa'
                        : '-',
                  ),
                  _miniDado(
                    'Vento',
                    e.ventoVelocidade != null
                        ? '${e.ventoVelocidade!.toStringAsFixed(1)} m/s'
                        : '-',
                  ),
                ],
              ),
            ),
          ),

          // Gráfico Histórico com filtro de período
          const SizedBox(height: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Histórico de Medições',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 24, label: Text('24h')),
                    ButtonSegment(value: 48, label: Text('48h')),
                    ButtonSegment(value: 72, label: Text('72h')),
                  ],
                  selected: {_periodoHoras},
                  onSelectionChanged: (novo) {
                    setState(() {
                      _periodoHoras = novo.first;
                    });
                    _carregarHistorico();
                  },
                ),
              ),
            ],
          ),
          
          if (e.nivelRio != null)
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Chuva (mm)'),
                  selected: !_mostrarNivelRioNoGrafico,
                  onSelected: (_) =>
                      setState(() => _mostrarNivelRioNoGrafico = false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Nível do Rio (m)'),
                  selected: _mostrarNivelRioNoGrafico,
                  onSelected: (_) =>
                      setState(() => _mostrarNivelRioNoGrafico = true),
                ),
              ],
            ),
          const SizedBox(height: 8),
          _construirGrafico(),

          // Tabela de Limiares de Alerta
          const SizedBox(height: 20),
          const Text(
            'Limiares de Chuva Acumulada',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Table(
                border: TableBorder.all(color: Colors.grey.shade300),
                children: [
                  _linhaTabela('Nível', '24h', '48h', '72h', cabecalho: true),
                  _linhaTabela(
                    'Atenção',
                    '≥ ${Estacao.limiarAtencao24h.toInt()} mm',
                    '≥ ${Estacao.limiarAtencao48h.toInt()} mm',
                    '≥ ${Estacao.limiarAtencao72h.toInt()} mm',
                    cor: NivelAlerta.atencao.cor,
                  ),
                  _linhaTabela(
                    'Alerta',
                    '≥ ${Estacao.limiarAlerta24h.toInt()} mm',
                    '≥ ${Estacao.limiarAlerta48h.toInt()} mm',
                    '≥ ${Estacao.limiarAlerta72h.toInt()} mm',
                    cor: NivelAlerta.alerta.cor,
                  ),
                  _linhaTabela(
                    'Emergência',
                    '≥ ${Estacao.limiarEmergencia24h.toInt()} mm',
                    '≥ ${Estacao.limiarEmergencia48h.toInt()} mm',
                    '≥ ${Estacao.limiarEmergencia72h.toInt()} mm',
                    cor: NivelAlerta.emergencia.cor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirGrafico() {
    if (_carregandoHistorico) {
      return const SizedBox(
        height: 220,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_historico.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Sem histórico disponível para esta estação nas últimas $_periodoHoras horas.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final unidade = _mostrarNivelRioNoGrafico ? 'm' : 'mm';
    final spots = <FlSpot>[];

    for (int i = 0; i < _historico.length; i++) {
      final item = _historico[i];
      final valor = _mostrarNivelRioNoGrafico
          ? (item.nivelRioM ?? 0.0)
          : item.chuvaMm;
      spots.add(FlSpot(i.toDouble(), valor));
    }

    final double intervaloX = _historico.length <= 5
        ? 1
        : (_historico.length / 4).ceilToDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _mostrarNivelRioNoGrafico ? 'Nível do Rio' : 'Precipitação',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1565C0).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Unidade: $unidade',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1565C0),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 230,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.shade300,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.shade400),
                      left: BorderSide(color: Colors.grey.shade400),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final idx = spot.x.toInt();
                          if (idx < 0 || idx >= _historico.length) return null;
                          final dt = _historico[idx].dataHora;
                          final dataStr =
                              '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} '
                              '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                          final valorStr = _mostrarNivelRioNoGrafico
                              ? '${spot.y.toStringAsFixed(2)} m'
                              : '${spot.y.toStringAsFixed(1)} mm';
                          return LineTooltipItem(
                            '$dataStr\n$valorStr',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 46, // Mais folga para números + casas decimais
                        getTitlesWidget: (value, meta) {
                          if (value == meta.min || value == meta.max) {
                            return const SizedBox.shrink();
                          }
                          final texto = _mostrarNivelRioNoGrafico
                              ? value.toStringAsFixed(1)
                              : value.toStringAsFixed(0);
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              texto,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 38, // Espaço suficiente para 2 linhas
                        interval: intervaloX,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= _historico.length) {
                            return const SizedBox.shrink();
                          }
                          // Evita encavalar o penúltimo label com o último
                          if (idx != _historico.length - 1 &&
                              (_historico.length - 1 - idx) < (intervaloX * 0.6)) {
                            return const SizedBox.shrink();
                          }
                          final dt = _historico[idx].dataHora;
                          final label =
                              '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}\n'
                              '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                height: 1.2,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: const Color(0xFF1565C0),
                      barWidth: 2.5,
                      // Só mostra bolinhas se houver poucos pontos para não poluir
                      dotData: FlDotData(show: _historico.length <= 24),
                      belowBarData: BarAreaData(
                        show: true,
                        color: const Color(0xFF1565C0).withValues(alpha: 0.15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemMetrica(String titulo, String valor, IconData icone) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(icone, color: const Color(0xFF1565C0)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  Text(
                    valor,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniDado(String label, String valor) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(valor, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  TableRow _linhaTabela(
    String col1,
    String col2,
    String col3,
    String col4, {
    bool cabecalho = false,
    Color? cor,
  }) {
    final estilo = TextStyle(
      fontWeight: cabecalho || cor != null ? FontWeight.bold : FontWeight.normal,
      color: cor,
      fontSize: 13,
    );

    return TableRow(
      decoration: cabecalho ? BoxDecoration(color: Colors.grey.shade200) : null,
      children: [col1, col2, col3, col4]
          .map(
            (texto) => Padding(
              padding: const EdgeInsets.all(8),
              child: Text(texto, style: estilo, textAlign: TextAlign.center),
            ),
          )
          .toList(),
    );
  }
}