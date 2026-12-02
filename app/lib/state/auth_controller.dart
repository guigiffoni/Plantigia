import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/navegacao.dart';
import '../data/models.dart';
import '../data/plantigia_api.dart';

enum EstadoAuth { carregando, deslogado, logado }

class AuthController extends ChangeNotifier {
  AuthController(this.api, this.client) {
    client.onSessaoExpirada = _sessaoExpirou;
  }

  final PlantigiaApi api;
  final ApiClient client;

  EstadoAuth estado = EstadoAuth.carregando;
  Usuario? usuario;

  /// Mostra o aviso "sua sessão expirou" na tela de login.
  bool sessaoExpirou = false;

  Future<void> iniciar() async {
    final token = await client.lerToken();
    if (token == null) {
      _definir(EstadoAuth.deslogado);
      return;
    }
    final salvo = await client.lerUsuario();
    if (salvo != null) usuario = Usuario.fromJson(salvo);
    try {
      usuario = await api.me();
      await client.salvarUsuario(usuario!.toJson());
      _definir(EstadoAuth.logado);
    } on ApiException catch (e) {
      if (e.sessaoInvalida) {
        await client.limparSessao();
        usuario = null;
        _definir(EstadoAuth.deslogado);
      } else {
        // Sem rede: segue logado com os dados guardados (catálogo funciona offline).
        _definir(usuario != null ? EstadoAuth.logado : EstadoAuth.deslogado);
      }
    }
  }

  Future<void> entrar(String username, String senha) async {
    final sessao = await api.login(username: username.trim().toLowerCase(), senha: senha);
    await _abrirSessao(sessao);
  }

  Future<void> registrar(String nome, String username, String senha) async {
    final sessao = await api.registrar(
      nome: nome.trim(),
      username: username.trim().toLowerCase(),
      senha: senha,
    );
    await _abrirSessao(sessao);
  }

  Future<void> atualizarNome(String nome) async {
    usuario = await api.atualizarNome(nome.trim());
    await client.salvarUsuario(usuario!.toJson());
    notifyListeners();
  }

  Future<void> sair() async {
    try {
      await api.logout();
    } catch (_) {/* encerra localmente mesmo sem rede */}
    await client.limparSessao();
    usuario = null;
    sessaoExpirou = false;
    _definir(EstadoAuth.deslogado);
    voltarParaRaiz();
  }

  Future<void> _abrirSessao(Sessao sessao) async {
    await client.salvarToken(sessao.token);
    await client.salvarUsuario(sessao.usuario.toJson());
    usuario = sessao.usuario;
    sessaoExpirou = false;
    _definir(EstadoAuth.logado);
    voltarParaRaiz();
  }

  void _sessaoExpirou() {
    if (estado != EstadoAuth.logado) return;
    usuario = null;
    sessaoExpirou = true;
    _definir(EstadoAuth.deslogado);
    voltarParaRaiz();
  }

  void _definir(EstadoAuth novo) {
    estado = novo;
    notifyListeners();
  }
}
