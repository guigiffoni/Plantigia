import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../state/auth_controller.dart';
import '../../widgets/comum.dart';
import 'cabecalho_marca.dart';
import 'registro_tela.dart';

class LoginTela extends StatefulWidget {
  const LoginTela({super.key});

  @override
  State<LoginTela> createState() => _LoginTelaState();
}

class _LoginTelaState extends State<LoginTela> {
  final _form = GlobalKey<FormState>();
  final _usuario = TextEditingController();
  final _senha = TextEditingController();
  bool _ocultar = true;
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _usuario.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await context.read<AuthController>().entrar(_usuario.text, _senha.text);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.code == 'CREDENCIAIS_INVALIDAS'
            ? 'Usuário ou senha incorretos.'
            : e.mensagemAmigavel;
      });
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expirou = context.watch<AuthController>().sessaoExpirou;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CabecalhoMarca(
              titulo: 'Bem-vindo de volta',
              subtitulo: 'Cuide das suas plantas com clima, sensores e identificação por foto.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (expirou) ...[
                      const BannerOffline(texto: 'Sua sessão expirou. Entre novamente.'),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _usuario,
                      autofillHints: const [AutofillHints.username],
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: decoracaoCampo('Usuário', icone: Icons.person_rounded, dica: 'ana.silva'),
                      validator: (v) => (v == null || v.trim().length < 3) ? 'Informe seu usuário' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _senha,
                      obscureText: _ocultar,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _entrar(),
                      decoration: decoracaoCampo(
                        'Senha',
                        icone: Icons.lock_rounded,
                        sufixo: IconButton(
                          tooltip: _ocultar ? 'Mostrar senha' : 'Ocultar senha',
                          onPressed: () => setState(() => _ocultar = !_ocultar),
                          icon: Icon(
                            _ocultar ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                            color: Cores.textoSec,
                          ),
                        ),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Informe sua senha' : null,
                    ),
                    if (_erro != null) ...[
                      const SizedBox(height: 14),
                      CaixaErro(_erro!),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _enviando ? null : _entrar,
                      child: _enviando
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                            )
                          : const Text('Entrar'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _enviando
                          ? null
                          : () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const RegistroTela()),
                              ),
                      child: const Text('Criar conta'),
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

class CaixaErro extends StatelessWidget {
  const CaixaErro(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Cores.erroSuave,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Cores.erro, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: const TextStyle(color: Cores.erro))),
        ],
      ),
    );
  }
}
