import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificacaoService {
  static final NotificacaoService _instancia = NotificacaoService._interno();
  factory NotificacaoService() => _instancia;
  NotificacaoService._interno();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _inicializado = false;

  /// Inicializa o plugin e solicita permissão no Android 13+.
  Future<void> inicializar() async {
    if (_inicializado) return;

    const configAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const configGeral = InitializationSettings(android: configAndroid);

    await _plugin.initialize(configGeral);

    // Pede permissão de notificação em dispositivos Android 13 (API 33) ou superior
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    _inicializado = true;
  }

  /// Exibe uma notificação de alerta hidrológico com prioridade alta.
  Future<void> exibirAlertaEstacao({
    required String titulo,
    required String corpo,
  }) async {
    if (!_inicializado) {
      await inicializar();
    }

    const detalhesAndroid = AndroidNotificationDetails(
      'canal_alertas_hidro',
      'Alertas Hidrológicos',
      channelDescription:
          'Notificações de atenção, alerta e emergência das estações favoritas.',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const detalhes = NotificationDetails(android: detalhesAndroid);

    // Usa um ID baseado no horário para não sobrescrever alertas diferentes
    final id = DateTime.now().millisecondsSinceEpoch.remainder(100000);

    await _plugin.show(id, titulo, corpo, detalhes);
  }

  /// Dispara uma notificação simulada pelo botão da HomeScreen.
  Future<void> testarNotificacao() async {
    await exibirAlertaEstacao(
      titulo: 'Teste de Alerta — Monitor Hidro RS',
      corpo:
          'As notificações locais estão funcionando. Você será avisado se uma estação favorita entrar em Atenção, Alerta ou Emergência.',
    );
  }
}