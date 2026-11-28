import 'package:flutter/material.dart';
import 'models/estacao.dart';
import 'services/api_service.dart';
import 'services/favoritos_service.dart';
import 'services/notificacao_service.dart';
import 'screens/home_screen.dart';
import 'screens/estacoes_screen.dart';
import 'screens/sobre_screen.dart';

void main() async {
  // Garante que os plugins nativos (SharedPreferences e Notificações) estejam prontos
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa as notificações locais (será criado na Parte 4)
  await NotificacaoService().inicializar();

  runApp(const MonitorHidroApp());
}

class MonitorHidroApp extends StatelessWidget {
  const MonitorHidroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monitor Hidro RS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0), // Azul institucional
          primary: const Color(0xFF1565C0),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1565C0),
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: const TelaPrincipal(),
    );
  }
}

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  final ApiService _apiService = ApiService();
  final FavoritosService _favoritosService = FavoritosService();
  final NotificacaoService _notificacaoService = NotificacaoService();

  int _indiceAbaAtual = 0;

  // Estados compartilhados entre a Home e a tela de Estações
  List<Estacao> _todasEstacoes = [];
  List<String> _codigosFavoritos = [];
  DateTime? _ultimaAtualizacaoApi;
  bool _carregando = true;
  String? _mensagemErro;

  @override
  void initState() {
    super.initState();
    _carregarDadosIniciais();
  }

  /// Carrega os favoritos salvos no celular e busca as estações na API.
  Future<void> _carregarDadosIniciais() async {
    setState(() {
      _carregando = true;
      _mensagemErro = null;
    });

    try {
      final favoritosSalvos = await _favoritosService.listarFavoritos();
      final resultadoApi = await _apiService.buscarEstacoes();

      setState(() {
        _codigosFavoritos = favoritosSalvos;
        _todasEstacoes = resultadoApi.estacoes;
        _ultimaAtualizacaoApi = resultadoApi.dataConsulta;
        _carregando = false;
      });

      // Verifica se alguma estação favorita está em Atenção, Alerta ou Emergência (HM-07)
      _verificarAlertasNasFavoritas();
    } catch (e) {
      setState(() {
        _mensagemErro = e.toString().replaceFirst('Exception: ', '');
        _carregando = false;
      });
    }
  }

  /// Dispara notificação local se houver estação favorita fora do nível Normal.
  Future<void> _verificarAlertasNasFavoritas() async {
    final favoritasEmAlerta = _todasEstacoes.where((estacao) {
      final ehFavorita = _codigosFavoritos.contains(estacao.codigo);
      return ehFavorita && estacao.nivelAlerta != NivelAlerta.normal;
    }).toList();

    if (favoritasEmAlerta.isNotEmpty) {
      final primeira = favoritasEmAlerta.first;
      await _notificacaoService.exibirAlertaEstacao(
        titulo: 'Alerta em ${primeira.nome} (${primeira.nivelAlerta.rotulo})',
        corpo:
            'Chuva 24h: ${primeira.mm24.toStringAsFixed(1)} mm. ${primeira.nivelAlerta.descricaoRiscoAlagamento}',
      );
    }
  }

  /// Marca ou desmarca uma estação como favorita e atualiza a tela.
  Future<void> _alternarFavorito(String codigoEstacao) async {
    await _favoritosService.alternarFavorito(codigoEstacao);
    final listaAtualizada = await _favoritosService.listarFavoritos();

    setState(() {
      _codigosFavoritos = listaAtualizada;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> telas = [
      HomeScreen(
        estacoes: _todasEstacoes,
        codigosFavoritos: _codigosFavoritos,
        ultimaAtualizacao: _ultimaAtualizacaoApi,
        carregando: _carregando,
        mensagemErro: _mensagemErro,
        onRecarregar: _carregarDadosIniciais,
        onAlternarFavorito: _alternarFavorito,
        onIrParaEstacoes: () => setState(() => _indiceAbaAtual = 1),
      ),
      EstacoesScreen(
        estacoes: _todasEstacoes,
        codigosFavoritos: _codigosFavoritos,
        ultimaAtualizacao: _ultimaAtualizacaoApi,
        carregando: _carregando,
        mensagemErro: _mensagemErro,
        onRecarregar: _carregarDadosIniciais,
        onAlternarFavorito: _alternarFavorito,
      ),
      const SobreScreen(),
    ];

    return Scaffold(
      body: telas[_indiceAbaAtual],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceAbaAtual,
        onDestinationSelected: (novoIndice) {
          setState(() {
            _indiceAbaAtual = novoIndice;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            selectedIcon: Icon(Icons.water_drop),
            label: 'Estações',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline),
            selectedIcon: Icon(Icons.info),
            label: 'Sobre',
          ),
        ],
      ),
    );
  }
}