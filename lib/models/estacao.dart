import 'package:flutter/material.dart';

/// Níveis possíveis de alerta hidrometeorológico.
enum NivelAlerta {
  normal,
  atencao,
  alerta,
  emergencia,
}

/// Extensão simples para obter texto, cor e descrição de risco de cada nível.
extension NivelAlertaInfo on NivelAlerta {
  String get rotulo {
    switch (this) {
      case NivelAlerta.normal:
        return 'NORMAL';
      case NivelAlerta.atencao:
        return 'ATENÇÃO';
      case NivelAlerta.alerta:
        return 'ALERTA';
      case NivelAlerta.emergencia:
        return 'EMERGÊNCIA';
    }
  }

  /// Cores semânticas definidas na identidade visual.
  Color get cor {
    switch (this) {
      case NivelAlerta.normal:
        return const Color(0xFF2E7D32); // Verde
      case NivelAlerta.atencao:
        return const Color(0xFFF9A825); // Amarelo escuro
      case NivelAlerta.alerta:
        return const Color(0xFFEF6C00); // Laranja
      case NivelAlerta.emergencia:
        return const Color(0xFFC62828); // Vermelho
    }
  }

  /// Texto usado no card de potencial risco de alagamento (HM-08).
  String get descricaoRiscoAlagamento {
    switch (this) {
      case NivelAlerta.normal:
        return 'Baixo risco de alagamento. Condições dentro da normalidade.';
      case NivelAlerta.atencao:
        return 'Risco moderado. Possibilidade de acúmulo de água em pontos baixos.';
      case NivelAlerta.alerta:
        return 'Risco alto de alagamentos e elevação rápida de córregos e rios.';
      case NivelAlerta.emergencia:
        return 'Risco muito alto de enchentes e inundações. Acompanhe a Defesa Civil.';
    }
  }
}

/// Ponto individual de medição para montar o gráfico histórico (HM-04).
class MedicaoHistorico {
  final DateTime dataHora;
  final double chuvaMm;
  final double? nivelRioM;
  final double? temperatura;

  MedicaoHistorico({
    required this.dataHora,
    required this.chuvaMm,
    this.nivelRioM,
    this.temperatura,
  });

  /// Lê cada item de `data.historic.items` do JSON da API.
  factory MedicaoHistorico.fromJson(Map<String, dynamic> json) {
    return MedicaoHistorico(
      dataHora: DateTime.tryParse(json['ts']?.toString() ?? '') ?? DateTime.now(),
      chuvaMm: _paraDouble(json['chuva_mm'] ?? json['chuva_total']),
      nivelRioM: json['rio_nivel'] != null ? _paraDouble(json['rio_nivel']) : null,
      temperatura: json['temp_media'] != null ? _paraDouble(json['temp_media']) : null,
    );
  }
}

/// Modelo principal de uma estação hidrometeorológica.
class Estacao {
  // Limiares fixos de chuva acumulada (HM-06)
  static const double limiarAtencao24h = 30.0;
  static const double limiarAtencao48h = 50.0;
  static const double limiarAtencao72h = 60.0;

  static const double limiarAlerta24h = 50.0;
  static const double limiarAlerta48h = 70.0;
  static const double limiarAlerta72h = 90.0;

  static const double limiarEmergencia24h = 80.0;
  static const double limiarEmergencia48h = 100.0;
  static const double limiarEmergencia72h = 120.0;

  final String codigo;
  final String nome;
  final String municipio;
  final String regiao;
  final String bacia;
  final String tipo; // Ex: 'HidroMeteo', 'Fluviométrica', 'Meteorológica'
  final double latitude;
  final double longitude;

  // Dados de chuva acumulada (em milímetros)
  final double mm24;
  final double mm48;
  final double mm72;
  final double mm168; // A API também retorna acumulado de 7 dias (h168)

  // Dados do rio
  final double? nivelRio;
  final double? tendenciaRio;
  final int statusInundacaoApi;

  // Dados meteorológicos extras retornados pela API (HM-03)
  final double? temperatura;
  final double? umidade;
  final double? pressaoAtmosferica;
  final double? ventoVelocidade;

  // Data/hora da última medição recebida
  final DateTime? ultimaAtualizacao;
  final bool emManutencao;

  // Lista de medições para o gráfico (carregada sob demanda na tela de detalhes)
  List<MedicaoHistorico> historico;

  Estacao({
    required this.codigo,
    required this.nome,
    required this.municipio,
    required this.regiao,
    required this.bacia,
    required this.tipo,
    required this.latitude,
    required this.longitude,
    required this.mm24,
    required this.mm48,
    required this.mm72,
    this.mm168 = 0.0,
    this.nivelRio,
    this.tendenciaRio,
    this.statusInundacaoApi = 0,
    this.temperatura,
    this.umidade,
    this.pressaoAtmosferica,
    this.ventoVelocidade,
    this.ultimaAtualizacao,
    this.emManutencao = false,
    this.historico = const [],
  });

  /// Calcula o nível de alerta pela regra de chuva acumulada.
  /// Verifica sempre do maior nível para o menor.
  NivelAlerta calcularNivelAlerta() {
    if (mm24 >= limiarEmergencia24h ||
        mm48 >= limiarEmergencia48h ||
        mm72 >= limiarEmergencia72h) {
      return NivelAlerta.emergencia;
    }

    if (mm24 >= limiarAlerta24h ||
        mm48 >= limiarAlerta48h ||
        mm72 >= limiarAlerta72h) {
      return NivelAlerta.alerta;
    }

    if (mm24 >= limiarAtencao24h ||
        mm48 >= limiarAtencao48h ||
        mm72 >= limiarAtencao72h) {
      return NivelAlerta.atencao;
    }

    return NivelAlerta.normal;
  }

  NivelAlerta get nivelAlerta => calcularNivelAlerta();

  /// Indica se os dados estão atrasados (mais de 3 horas sem atualização) para o HM-09.
  bool get dadosAtrasados {
    if (ultimaAtualizacao == null) return true;
    final diferenca = DateTime.now().difference(ultimaAtualizacao!);
    return diferenca.inHours >= 3;
  }

  /// Lê cada objeto de `data.tags_data.qualle_meteorologia` do JSON da API.
  factory Estacao.fromApiJson(Map<String, dynamic> json) {
    final nameObj = json['name'] as Map<String, dynamic>? ?? {};
    final positionObj = json['position'] as Map<String, dynamic>? ?? {};
    final dataObj = json['data'] as Map<String, dynamic>? ?? {};
    final filterRelacao = (json['filter']?['relacao'] as Map<String, dynamic>?) ?? {};

    final rioObj = dataObj['rio'] as Map<String, dynamic>? ?? {};
    final chuvaAcumulado = (dataObj['chuva']?['acumulado'] as Map<String, dynamic>?) ?? {};
    final tempObj = dataObj['temperatura'] as Map<String, dynamic>? ?? {};
    final umidObj = dataObj['umidade'] as Map<String, dynamic>? ?? {};
    final pressaoObj = dataObj['pressaoatmos'] as Map<String, dynamic>? ?? {};
    final ventoObj = dataObj['vento'] as Map<String, dynamic>? ?? {};

    // Monta o nome combinando general (município) e local (se existir)
    final general = (nameObj['general'] ?? 'Sem nome').toString().trim();
    final local = (nameObj['local'] ?? '').toString().trim();
    final nomeCompleto = local.isNotEmpty ? '$general - $local' : general;

    // Define um tipo amigável para os filtros (HM-05)
    final temRio = filterRelacao['tem_nivel_do_rio'] == true;
    final temChuva = filterRelacao['tem_chuva_acumulada'] == true;
    String tipoFormatado = (json['type'] ?? 'HidroMeteo').toString();
    if (temRio && temChuva) {
      tipoFormatado = 'Hidrometeorológica';
    } else if (temRio) {
      tipoFormatado = 'Fluviométrica';
    } else if (temChuva) {
      tipoFormatado = 'Meteorológica';
    }

    // Nota: na amostra da API vêm h024, h048 e h168. Se h072 não vier, assume 0.0.
    final mm24 = _extrairValor(chuvaAcumulado['h024']);
    final mm48 = _extrairValor(chuvaAcumulado['h048']);
    final mm72 = _extrairValor(chuvaAcumulado['h072']);
    final mm168 = _extrairValor(chuvaAcumulado['h168']);

    return Estacao(
      codigo: (json['codigo'] ?? '').toString(),
      nome: nomeCompleto,
      municipio: general,
      regiao: (positionObj['regiao'] ?? 'Rio Grande do Sul').toString(),
      bacia: (positionObj['bacia'] ?? 'Não informada').toString(),
      tipo: tipoFormatado,
      latitude: _paraDouble(positionObj['latitude']),
      longitude: _paraDouble(positionObj['longitude']),
      mm24: mm24,
      mm48: mm48,
      mm72: mm72,
      mm168: mm168,
      nivelRio: rioObj['rio_nivel'] != null ? _extrairValor(rioObj['rio_nivel']) : null,
      tendenciaRio: rioObj['rio_nivel_tendencia'] != null
          ? _extrairValor(rioObj['rio_nivel_tendencia'])
          : null,
      statusInundacaoApi:
          _extrairValor(rioObj['rio_alarmes']?['inundacao']?['status']).toInt(),
      temperatura: tempObj['atual'] != null ? _extrairValor(tempObj['atual']) : null,
      umidade: umidObj['atual'] != null ? _extrairValor(umidObj['atual']) : null,
      pressaoAtmosferica:
          pressaoObj['atual'] != null ? _extrairValor(pressaoObj['atual']) : null,
      ventoVelocidade: ventoObj['velocidade_media'] != null
          ? _extrairValor(ventoObj['velocidade_media'])
          : null,
      ultimaAtualizacao: DateTime.tryParse((json['timestamp'] ?? '').toString()),
      emManutencao: json['resource']?['estacao']?['estado']?['manutencao']?['value'] == true,
    );
  }
}

/// Extrai o campo `.value` dos objetos aninhados da API da Defesa Civil RS.
double _extrairValor(dynamic campo) {
  if (campo == null) return 0.0;
  if (campo is Map<String, dynamic>) {
    return _paraDouble(campo['value']);
  }
  return _paraDouble(campo);
}

double _paraDouble(dynamic valor) {
  if (valor == null) return 0.0;
  if (valor is num) return valor.toDouble();
  return double.tryParse(valor.toString().replaceAll(',', '.')) ?? 0.0;
}