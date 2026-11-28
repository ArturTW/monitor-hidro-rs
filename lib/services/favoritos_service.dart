import 'package:shared_preferences/shared_preferences.dart';

class FavoritosService {
  static const String _chaveFavoritos = 'estacoes_favoritas_codigos';

  /// Retorna a lista de códigos das estações salvas como favoritas.
  Future<List<String>> listarFavoritos() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_chaveFavoritos) ?? [];
  }

  /// Verifica se uma estação específica está nos favoritos.
  Future<bool> ehFavorita(String codigoEstacao) async {
    final lista = await listarFavoritos();
    return lista.contains(codigoEstacao);
  }

  /// Adiciona ou remove uma estação dos favoritos e retorna o novo estado (true = favoritada).
  Future<bool> alternarFavorito(String codigoEstacao) async {
    final prefs = await SharedPreferences.getInstance();
    final lista = prefs.getStringList(_chaveFavoritos) ?? [];

    bool favoritadaAgora;
    if (lista.contains(codigoEstacao)) {
      lista.remove(codigoEstacao);
      favoritadaAgora = false;
    } else {
      lista.add(codigoEstacao);
      favoritadaAgora = true;
    }

    await prefs.setStringList(_chaveFavoritos, lista);
    return favoritadaAgora;
  }
}