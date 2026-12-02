import '../core/api_exception.dart';
import 'catalogo_local.dart';
import 'models.dart';
import 'plantigia_api.dart';

class ResultadoPlanta {
  const ResultadoPlanta(this.planta, {this.offline = false});
  final Planta planta;
  final bool offline;
}

/// Catálogo com fallback offline: consulta a API e guarda tudo em SQLite.
class CatalogoRepositorio {
  CatalogoRepositorio(this.api, this.local);

  final PlantigiaApi api;
  final CatalogoLocal local;

  Future<PaginaPlantas> buscar(String termo, {int pagina = 1, int limite = 20}) async {
    try {
      final r = await api.listarPlantas(busca: termo, pagina: pagina, limite: limite);
      try {
        await local.salvarResumos(r.plantas);
      } catch (_) {/* cache é opcional */}
      return r;
    } on ApiException catch (e) {
      if (!e.offline) rethrow;
      final plantas = await local.buscar(termo, limite: limite, offset: (pagina - 1) * limite);
      final total = await local.contar(termo);
      return PaginaPlantas(
        plantas: plantas,
        total: total,
        pagina: pagina,
        limite: limite,
        offline: true,
      );
    }
  }

  Future<ResultadoPlanta> detalhe(int id) async {
    try {
      final planta = await api.obterPlanta(id);
      try {
        await local.salvarCompleta(planta);
      } catch (_) {}
      return ResultadoPlanta(planta);
    } on ApiException catch (e) {
      if (e.naoEncontrado) {
        try {
          await local.remover(id);
        } catch (_) {}
        rethrow;
      }
      if (!e.offline) rethrow;
      final salva = await local.obter(id);
      if (salva == null) rethrow;
      return ResultadoPlanta(salva, offline: true);
    }
  }

  Future<void> guardar(Planta planta) async {
    try {
      await local.salvarCompleta(planta);
    } catch (_) {}
  }

  Future<void> esquecer(int id) async {
    try {
      await local.remover(id);
    } catch (_) {}
  }
}
