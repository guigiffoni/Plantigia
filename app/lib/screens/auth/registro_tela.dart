import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../state/auth_controller.dart';
import '../../widgets/comum.dart';
import 'cabecalho_marca.dart';
import 'login_tela.dart';

final _usernameValido = RegExp(r'^[a-z0-9._-]{3,40}$');

class RegistroTela extends StatefulWidget {
  const RegistroTela({super.key});

  @override
  State<RegistroTela> createState() => _RegistroTelaState();
}

class _RegistroTelaState extends State<RegistroTela> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _usuario = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _ocultar = true;
  bool _enviando = false;
  String? _erro;
  Map<String, String> _errosCampo = const {};

  @override
  void dispose() {
    _nome.dispose();
    _usuario.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    FocusScope.of(context).unfocus();
    setState(() => _errosCampo = const {});
    if (!_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await context.read<AuthController>().registrar(_nome.text, _usuario.text, _senha.text);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.code == 'USERNAME_EM_USO') {
          _errosCampo = {'username': 'Esse usuário já está em uso.'};
        } else if (e.code == 'VALIDACAO' && e.details.isNotEmpty) {
          _errosCampo = e.errosPorCampo;
        } else {
          _erro = e.mensagemAmigavel;
        }
      });
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CabecalhoMarca(
              voltar: true,
              titulo: 'Criar conta',
              subtitulo: 'Monte sua coleção de plantas e acompanhe a rega pelo app.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nome,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: decoracaoCampo('Nome', icone: Icons.badge_rounded, erro: _errosCampo['nome']),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.length < 2 || t.length > 120) return 'O nome deve ter de 2 a 120 caracteres';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _usuario,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newUsername],
                      decoration: decoracaoCampo(
                        'Usuário',
                        icone: Icons.alternate_email_rounded,
                        dica: 'ana.silva',
                        textoAjuda: 'De 3 a 40 caracteres: letras minúsculas, números, ponto, _ e -.',
                        erro: _errosCampo['username'],
                      ),
                      validator: (v) {
                        final t = (v ?? '').trim().toLowerCase();
                        if (!_usernameValido.hasMatch(t)) {
                          return 'Use 3 a 40 caracteres (a-z, 0-9, ponto, _ ou -)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _senha,
                      obscureText: _ocultar,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: decoracaoCampo(
                        'Senha',
                        icone: Icons.lock_rounded,
                        erro: _errosCampo['senha'],
                        textoAjuda: 'Mínimo de 8 caracteres.',
                        sufixo: IconButton(
                          onPressed: () => setState(() => _ocultar = !_ocultar),
                          icon: Icon(
                            _ocultar ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                            color: Cores.textoSec,
                          ),
                        ),
                      ),
                      validator: (v) {
                        final t = v ?? '';
                        if (t.length < 8 || t.length > 72) return 'A senha deve ter de 8 a 72 caracteres';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmacao,
                      obscureText: _ocultar,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _registrar(),
                      decoration: decoracaoCampo('Confirmar senha', icone: Icons.lock_outline_rounded),
                      validator: (v) => v != _senha.text ? 'As senhas não conferem' : null,
                    ),
                    if (_erro != null) ...[
                      const SizedBox(height: 14),
                      CaixaErro(_erro!),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _enviando ? null : _registrar,
                      child: _enviando
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                            )
                          : const Text('Criar conta'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.maybePop(context),
                      child: const Text('Já tenho conta'),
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
}
