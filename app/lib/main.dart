import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/api_client.dart';
import 'data/catalogo_local.dart';
import 'data/catalogo_repositorio.dart';
import 'data/plantigia_api.dart';
import 'state/auth_controller.dart';
import 'state/eventos.dart';
import 'state/localizacao.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');

  final client = ApiClient();
  final api = PlantigiaApi(client);
  final catalogo = CatalogoRepositorio(api, CatalogoLocal());
  final auth = AuthController(api, client);

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: client),
        Provider<PlantigiaApi>.value(value: api),
        Provider<CatalogoRepositorio>.value(value: catalogo),
        Provider<LocalizacaoService>(create: (_) => LocalizacaoService()),
        ChangeNotifierProvider<Eventos>(create: (_) => Eventos()),
        ChangeNotifierProvider<AuthController>.value(value: auth),
      ],
      child: const PlantigiaApp(),
    ),
  );

  auth.iniciar();
}
