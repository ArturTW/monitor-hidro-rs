import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/estacao.dart';

/// Resultado da busca na API contendo as estações e o horário da consulta (HM-09).
class ResultadoApiEstacoes {
  final List<Estacao> estacoes;
  final DateTime dataConsulta;
  final bool usandoMock;

  ResultadoApiEstacoes({
    required this.estacoes,
    required this.dataConsulta,
    required this.usandoMock,
  });
}

class ApiService {
  /// Mude para `true` se quiser testar offline ou simular cenários de alerta.
  static bool usarDadosMock = false;

  /// Endpoint GraphQL oficial da Rede Hidrometeorológica RS.
  static const String _graphqlUrl =
      'https://redehidrometeorologica.defesacivil.rs.gov.br/graphql';

  /// Query GraphQL 1: Busca todas as estações e suas medições atuais (`tags_data`).
  static const String _queryTagsData = '''
    query Tags_data {
      tags_data(clients: ["casa-militar-defesa-civil-rs"]) {
        qualle_meteorologia {
          codigo
          name {
            prefix
            general
            local
          }
          show
          timestamp
          position {
            bacia
            latitude
            longitude
            regiao
            altitude
            filtros {
              outros {
                crepdec {
                  nome {
                    value
                  }
                  codigo {
                    value
                  }
                }
              }
            }
          }
          data {
            rio {
              rio_alarmes {
                inundacao {
                  ativo {
                    value
                  }
                  status {
                    value
                  }
                }
              }
              rio_nome {
                value
              }
              rio_nivel {
                value
              }
              rio_nivel_tendencia {
                value
              }
              rio_area_drenagem {
                value
              }
              homologacao {
                relacao {
                  valido {
                    value
                  }
                }
              }
            }
            chuva {
              acumulado {
                min005 {
                  value
                }
                h001 {
                  value
                }
                h003 {
                  value
                }
                h006 {
                  value
                }
                h012 {
                  value
                }
                h024 {
                  value
                }
                h048 {
                  value
                }
                h168 {
                  value
                }
              }
              homologacao {
                relacao {
                  valido {
                    value
                  }
                }
              }
            }
            pressaoatmos {
              atual {
                value
              }
              historico {
                diaanterior {
                  media {
                    value
                  }
                }
                diaatual {
                  media {
                    value
                  }
                }
              }
              tendencia {
                value
              }
              homologacao {
                relacao {
                  valido {
                    value
                  }
                }
              }
            }
            senstermica {
              atual {
                value
              }
              historico {
                diaatual {
                  media {
                    value
                  }
                }
                diaanterior {
                  media {
                    value
                  }
                }
              }
              tendencia {
                value
              }
              homologacao {
                relacao {
                  valido {
                    value
                  }
                }
              }
            }
            radiacaosolar {
              atual {
                value
              }
              homologacao {
                relacao {
                  valido {
                    value
                  }
                }
              }
            }
            temperatura {
              atual {
                value
              }
              historico {
                diaanterior {
                  media {
                    value
                  }
                }
                diaatual {
                  media {
                    value
                  }
                  maxima {
                    value
                  }
                  minima {
                    value
                  }
                }
              }
              tendencia {
                value
              }
              homologacao {
                relacao {
                  valido {
                    value
                  }
                }
              }
            }
            umidade {
              atual {
                value
              }
              historico {
                diaanterior {
                  media {
                    value
                  }
                }
                diaatual {
                  media {
                    value
                  }
                }
              }
              tendencia {
                value
              }
              homologacao {
                relacao {
                  valido {
                    value
                  }
                }
              }
            }
            vento {
              direcao {
                value
              }
              velocidade_maxima {
                value
              }
              velocidade_media {
                value
              }
              homologacao {
                relacao {
                  valido {
                    value
                  }
                }
              }
            }
          }
          type
          filter {
            relacao {
              tem_chuva_acumulada
              tem_nivel_do_rio
              tem_pressao_atmosferica
              tem_sensacao_termica
              tem_umidade
              tem_vazao_do_rio
              tem_vento
            }
          }
          resource {
            estacao {
              estado {
                manutencao {
                  value
                }
              }
            }
          }
        }
        proximaAtualizacaoEm
      }
    }
  ''';

  /// Query GraphQL 2: Busca o histórico horário de uma estação (`historic`).
  static const String _queryHistoric = '''
    query Historic(\$stationCode: String!, \$startDate: String!, \$endDate: String!, \$interval: QueryInterval) {
      historic(
        system: Qualle_Hidrometeorologia
        client: "casa-militar-defesa-civil-rs"
        stationCode: \$stationCode
        startDate: \$startDate
        endDate: \$endDate
        interval: \$interval
        opts: { ordenacao: ASC }
      )
    }
  ''';

  /// Executa um POST GraphQL genérico e retorna o mapa `data`.
  Future _executarGraphql({
    required String query,
    Map<String, dynamic>? variables,
  }) async {
    final response = await http
        .post(
          Uri.parse(_graphqlUrl),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'query': query,
            if (variables != null) 'variables': variables,
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception(
        'O servidor GraphQL respondeu com status ${response.statusCode}.',
      );
    }

    final Map<String, dynamic> corpo = jsonDecode(response.body);

    // O GraphQL pode retornar status 200 mas incluir uma lista de `errors`
    if (corpo['errors'] != null && (corpo['errors'] as List).isNotEmpty) {
      final primeiroErro = corpo['errors'][0]['message'] ?? 'Erro na query GraphQL';
      throw Exception(primeiroErro.toString());
    }

    return (corpo['data'] as Map<String, dynamic>?) ?? {};
  }

  /// Busca a lista de estações atuais via GraphQL (`tags_data`).
  Future<ResultadoApiEstacoes> buscarEstacoes() async {
    if (usarDadosMock) {
      await Future.delayed(const Duration(milliseconds: 600));
      return ResultadoApiEstacoes(
        estacoes: _gerarEstacoesMock(),
        dataConsulta: DateTime.now(),
        usandoMock: true,
      );
    }

    try {
      final data = await _executarGraphql(query: _queryTagsData);

      final listaBruta = data['tags_data']?['qualle_meteorologia'];

      if (listaBruta is! List || listaBruta.isEmpty) {
        throw Exception('Nenhuma estação retornada pela API no momento.');
      }

      final estacoes = listaBruta
          .where((item) => item['show']?.toString() != 'false')
          .map((item) => Estacao.fromApiJson(item as Map<String, dynamic>))
          .where((e) => e.latitude != 0.0 && e.longitude != 0.0)
          .toList();

      return ResultadoApiEstacoes(
        estacoes: estacoes,
        dataConsulta: DateTime.now(),
        usandoMock: false,
      );
    } on SocketException {
      throw Exception('Sem conexão com a internet. Verifique seu Wi-Fi ou dados móveis.');
    } on TimeoutException {
      throw Exception('A API demorou muito para responder. Tente novamente em instantes.');
    } catch (e) {
      throw Exception('Não foi possível carregar os dados das estações: $e');
    }
  }

  /// Busca o histórico de medições de uma estação via GraphQL (`historic`).
  Future<List<MedicaoHistorico>> buscarHistoricoEstacao(
    String codigoEstacao, {
    int horas = 24,
  }) async {
    if (usarDadosMock) {
      await Future.delayed(const Duration(milliseconds: 400));
      return _gerarHistoricoMock(codigoEstacao, horas: horas);
    }

    try {
      final agora = DateTime.now().toUtc();
      final inicio = agora.subtract(Duration(hours: horas));

      final data = await _executarGraphql(
        query: _queryHistoric,
        variables: {
          'codigo': codigoEstacao,
          'start': inicio.toIso8601String(),
          'end': agora.toIso8601String(),
        },
      );

      final items = data['historic']?['items'];

      if (items is List) {
        return items
            .map((item) => MedicaoHistorico.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      // Se o histórico falhar, retorna lista vazia para a tela exibir aviso amigável
      return [];
    }
  }

  /// Dados fictícios realistas inspirados na estrutura da API do RS (Plano B).
  List<Estacao> _gerarEstacoesMock() {
    final agora = DateTime.now();

    return [
      Estacao(
        codigo: 'DCRS-00001',
        nome: 'Igrejinha',
        municipio: 'Igrejinha',
        regiao: 'Metropolitana de Porto Alegre',
        bacia: 'RS - Sinos',
        tipo: 'Hidrometeorológica',
        latitude: -29.5743,
        longitude: -50.7961,
        mm24: 12.4,
        mm48: 18.0,
        mm72: 25.0,
        mm168: 50.0,
        nivelRio: 27.21,
        tendenciaRio: 0.0,
        temperatura: 23.7,
        umidade: 55.8,
        pressaoAtmosferica: 1014.1,
        ventoVelocidade: 0.9,
        ultimaAtualizacao: agora.subtract(const Duration(minutes: 15)),
      ),
      Estacao(
        codigo: 'DCRS-00002',
        nome: 'Nova Hartz',
        municipio: 'Nova Hartz',
        regiao: 'Metropolitana de Porto Alegre',
        bacia: 'RS - Sinos',
        tipo: 'Hidrometeorológica',
        latitude: -29.5934,
        longitude: -50.9030,
        mm24: 34.5,
        mm48: 42.0,
        mm72: 49.2,
        mm168: 65.0,
        nivelRio: 20.62,
        tendenciaRio: 0.12,
        temperatura: 22.1,
        umidade: 78.4,
        pressaoAtmosferica: 1012.5,
        ventoVelocidade: 2.3,
        ultimaAtualizacao: agora.subtract(const Duration(minutes: 20)),
      ),
      Estacao(
        codigo: 'DCRS-00003',
        nome: 'Santa Cruz do Sul - Rio Pardinho',
        municipio: 'Santa Cruz do Sul',
        regiao: 'Vales',
        bacia: 'RS - Pardo',
        tipo: 'Fluviométrica',
        latitude: -29.7175,
        longitude: -52.4258,
        mm24: 56.0,
        mm48: 74.2,
        mm72: 85.0,
        mm168: 110.0,
        nivelRio: 6.45,
        tendenciaRio: 0.35,
        temperatura: 20.4,
        umidade: 88.0,
        pressaoAtmosferica: 1008.9,
        ventoVelocidade: 4.1,
        ultimaAtualizacao: agora.subtract(const Duration(minutes: 10)),
      ),
      Estacao(
        codigo: 'DCRS-00004',
        nome: 'Lajeado - Rio Taquari',
        municipio: 'Lajeado',
        regiao: 'Vales',
        bacia: 'RS - Taquari-Antas',
        tipo: 'Hidrometeorológica',
        latitude: -29.4669,
        longitude: -51.9614,
        mm24: 88.6,
        mm48: 112.0,
        mm72: 135.4,
        mm168: 160.0,
        nivelRio: 18.90,
        tendenciaRio: 0.85,
        temperatura: 19.2,
        umidade: 94.5,
        pressaoAtmosferica: 1004.2,
        ventoVelocidade: 6.8,
        ultimaAtualizacao: agora.subtract(const Duration(minutes: 5)),
      ),
      Estacao(
        codigo: 'DCRS-00005',
        nome: 'Caxias do Sul - Centro',
        municipio: 'Caxias do Sul',
        regiao: 'Serra',
        bacia: 'RS - Caí',
        tipo: 'Meteorológica',
        latitude: -29.1678,
        longitude: -51.1794,
        mm24: 8.0,
        mm48: 14.5,
        mm72: 20.0,
        mm168: 32.0,
        nivelRio: null,
        temperatura: 17.8,
        umidade: 69.0,
        pressaoAtmosferica: 1016.0,
        ventoVelocidade: 3.2,
        ultimaAtualizacao: agora.subtract(const Duration(hours: 4)),
      ),
    ];
  }

  /// Gera pontos horários fictícios para o gráfico quando `usarDadosMock = true`.
  List<MedicaoHistorico> _gerarHistoricoMock(String codigo, {int horas = 24}) {
    final agora = DateTime.now();
    final totalPontos = horas <= 24 ? 8 : (horas <= 48 ? 12 : 16);
    final intervaloHoras = (horas / totalPontos).ceil();

    double fator = 1.0;
    if (codigo == 'DCRS-00002') fator = 3.0;
    if (codigo == 'DCRS-00003') fator = 5.5;
    if (codigo == 'DCRS-00004') fator = 9.0;

    return List.generate(totalPontos, (index) {
      final horasAtras = (totalPontos - 1 - index) * intervaloHoras;
      final data = agora.subtract(Duration(hours: horasAtras));
      final chuva = ((index % 4) + 1) * 1.4 * fator;
      final rio = 15.0 + (index * 0.18 * fator);

      return MedicaoHistorico(
        dataHora: data,
        chuvaMm: double.parse(chuva.toStringAsFixed(1)),
        nivelRioM: double.parse(rio.toStringAsFixed(2)),
        temperatura: 21.5 - (index * 0.2),
      );
    });
  }
}