// lib/features/client/presentation/pages/reservations_page.dart

import 'package:estacionaai/shared/data/database/db.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';
import 'package:estacionaai/shared/models/estadia.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/client/application/client_session.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:estacionaai/shared/data/repositories/estacionamento_repository.dart';
import 'package:estacionaai/shared/models/vaga.dart';

class ReservationsPage extends StatefulWidget {
  const ReservationsPage({super.key});

  @override
  State<ReservationsPage> createState() => _ReservationsPageState();
}

class _ReservationsPageState extends State<ReservationsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final BancoSQLite _banco;

  List<String> _placasCarros = [];
  List<Estadia> _todasFuturas = [];
  List<Estadia> _todasPassadas = [];
  List<Estadia> _futurasFiltradas = [];
  List<Estadia> _passadasFiltradas = [];

  String? _placaSelecionada;
  bool _loading = true;
  String? _erro;

  bool get _temMultiploCarros => _placasCarros.length > 1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _banco = BancoSQLite();
    ClientSession.profileNotifier.addListener(_onSessionChanged);
    _carregarDados();
  }

  @override
  void dispose() {
    ClientSession.profileNotifier.removeListener(_onSessionChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onSessionChanged() => _carregarDados();

  // ──────────────────────────────────────────
  // Carregamento
  // ──────────────────────────────────────────

  Future<void> _carregarDados() async {
    final carros = ClientSession.profileNotifier.value?.carros ?? [];
    final placas = carros.map((c) => c.placa).toList();

    if (placas.isEmpty) {
      if (mounted) {
        setState(() {
          _placasCarros = [];
          _todasFuturas = [];
          _todasPassadas = [];
          _futurasFiltradas = [];
          _passadasFiltradas = [];
          _loading = false;
          _erro = null;
        });
      }
      return;
    }

    if (mounted) setState(() => _loading = true);

    try {
      await _banco.open();

      await _sincronizarVagas();
    
      await _sincronizarEstadiasSeNecessario(placas);
   

      final futuras = <Estadia>[];
      final passadas = <Estadia>[];

      for (final placa in placas) {
        futuras.addAll(await Estadia.buscarFuturas(_banco, placa));
        passadas.addAll(await Estadia.buscarPassadas(_banco, placa));
      }

      futuras.sort((a, b) => a.dataEntrada.compareTo(b.dataEntrada));
      passadas.sort((a, b) => b.dataEntrada.compareTo(a.dataEntrada));

      if (mounted) {
        setState(() {
          _placasCarros = placas;
          _todasFuturas = futuras;
          _todasPassadas = passadas;
          _loading = false;
          _erro = null;
        });
        _aplicarFiltro();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = 'Erro ao carregar reservas: $e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _sincronizarEstadiasSeNecessario(List<String> placas) async {
  await _sincronizarVagas();

  for (final placa in placas) {
    final local = await _banco.db.rawQuery(
      'SELECT id FROM estadia WHERE placaCarro = ? LIMIT 1',
      [placa],
    );
    if (local.isNotEmpty) continue;

    final remotas = await SyncFirebase().getEstadiasbyPlaca(placa);
    for (final e in remotas) {
      await _banco.db.insert(
        'estadia',
        {
          'id': e['id']?.toString() ?? '',
          'placaCarro': e['placaCarro']?.toString() ?? placa,
          'idVaga': int.tryParse(e['idVaga']?.toString() ?? ''),
          'valor': (e['valor'] as num?)?.toDouble() ?? 0.0,
          'formaPagamento': e['formaPagamento']?.toString(),
          'horarioEntrada': e['horarioEntrada']?.toString() ?? '00:00',
          'horarioSaida': e['horarioSaida']?.toString(),
          'dataEntrada': e['dataEntrada']?.toString() ?? '',
          'dataSaida': e['dataSaida']?.toString(),
          'clienteCadastrado':
              (e['clienteCadastrado'] == true || e['clienteCadastrado'] == 1)
                  ? 1
                  : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }
}

Future<void> _sincronizarVagas() async {
  final localVagas = await _banco.db.rawQuery('SELECT id FROM vaga LIMIT 1');
  if (localVagas.isNotEmpty) return;

  final estacionamentos = await SyncFirebase().getAllEstacionamentos();
  for (final e in estacionamentos) {
    await _banco.db.insert(
      'estacionamento',
      {
        'id': int.tryParse(e['id']?.toString() ?? '') ?? 0,
        'nome': e['nome']?.toString() ?? '',
        'cep': e['cep']?.toString() ?? '',
        'longitude': (e['longitude'] as num?)?.toDouble() ?? 0.0,
        'latitude': (e['latitude'] as num?)?.toDouble() ?? 0.0,
        'rua': e['rua']?.toString() ?? '',
        'bairro': e['bairro']?.toString() ?? '',
        'cidade': e['cidade']?.toString() ?? '',
        'numero': e['numero']?.toString() ?? '',
        'cnpjProprietario': e['cnpjProprietario']?.toString() ?? '',
        'preco': (e['preco'] as num?)?.toDouble() ?? 0.0,
        'nomeDono': e['nomeDono']?.toString() ?? '',
        'logoEstacionamento': e['logoEstacionamento']?.toString() ?? '',
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  final secoes = await FirebaseFirestore.instance.collection('secoes').get();
  for (final doc in secoes.docs) {
    final s = doc.data();
    await _banco.db.insert(
      'secao',
      {
        'id': int.tryParse(doc.id) ?? 0,
        'nome': s['nome']?.toString() ?? '',
        'qtdVagas': (s['qtdVagas'] as num?)?.toInt() ?? 0,
        'vagasOcupadas': (s['vagasOcupadas'] as num?)?.toInt() ?? 0,
        'idEstacionamento':
            int.tryParse(s['idEstacionamento']?.toString() ?? '') ?? 0,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  final vagas = await FirebaseFirestore.instance.collection('vagas').get();
  for (final doc in vagas.docs) {
    final v = doc.data();
    await _banco.db.insert(
      'vaga',
      {
        'id': int.tryParse(doc.id) ?? 0,
        'codigoVaga': v['codigoVaga']?.toString() ?? '',
        'vagaOcupada':
            (v['vagaOcupada'] == true || v['vagaOcupada'] == 1) ? 1 : 0,
        'vagaPreferencial':
            (v['vagaPreferencial'] == true || v['vagaPreferencial'] == 1)
                ? 1
                : 0,
        'idSecao': int.tryParse(v['idSecao']?.toString() ?? ''),
        'data': v['data']?.toString() ?? '',
        'inicio': v['inicio']?.toString() ?? '',
        'donoCarro': v['donoCarro']?.toString() ?? '',
        'temCadastro':
            (v['temCadastro'] == true || v['temCadastro'] == 1) ? 1 : 0,
        'valorHora': (v['valorHora'] as num?)?.toDouble() ?? 5.0,
        'placaCarro': v['placaCarro']?.toString(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }
}

  // ──────────────────────────────────────────
  // Filtro e ações
  // ──────────────────────────────────────────

  void _aplicarFiltro() {
    setState(() {
      if (_placaSelecionada == null) {
        _futurasFiltradas = List.of(_todasFuturas);
        _passadasFiltradas = List.of(_todasPassadas);
      } else {
        _futurasFiltradas = _todasFuturas
            .where((e) => e.placaCarro == _placaSelecionada)
            .toList();
        _passadasFiltradas = _todasPassadas
            .where((e) => e.placaCarro == _placaSelecionada)
            .toList();
      }
    });
  }

  Future<void> _cancelarReserva(Estadia estadia) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancelar reserva'),
        content: const Text('Tem certeza que deseja cancelar esta reserva?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Cancelar reserva'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    try {
      await estadia.deletar(_banco);
      await _carregarDados();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao cancelar: $e')),
        );
      }
    }
  }

  Future<void> _finalizarEstadia(Estadia estadia) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Finalizar estadia'),
        content: const Text('Deseja finalizar esta estadia agora?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Finalizar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    try {
      final saida = DateTime.now();

      // Calcula valor final automaticamente: (duração em horas) * preco do estacionamento
      double? valorFinal;
      if (estadia.idEstacionamento != null) {
        final rows = await _banco.db.rawQuery('SELECT preco FROM estacionamento WHERE id = ?', [estadia.idEstacionamento]);
        if (rows.isNotEmpty) {
          final preco = (rows.first['preco'] as num?)?.toDouble() ?? 0.0;
          final minutos = saida.difference(estadia.horarioEntrada).inMinutes;
          final horas = minutos / 60.0;
          valorFinal = double.parse((horas * preco).toStringAsFixed(2));
        }
      }

      await estadia.registrarSaida(_banco, saida: saida, valorFinal: valorFinal);

      // Se a estadia tiver uma vaga associada, libera a vaga
      if (estadia.idVaga != null) {
        final rows = await _banco.db.rawQuery('SELECT * FROM vaga WHERE id = ?', [estadia.idVaga]);
        if (rows.isNotEmpty) {
          final row = rows.first;
          final idVaga = (row['id'] as int?) ?? (row['idVaga'] as int?) ?? 0;
          final codigo = row['codigoVaga']?.toString() ?? '';
          final valorHora = (row['valorHora'] as num?)?.toDouble() ?? 5.0;
          final idSecao = (row['idSecao'] as int?) ?? 0;

          final vaga = Vaga(
            idVaga: idVaga,
            vagaOcupada: false,
            carro: null,
            codigoVaga: codigo,
            data: '',
            idEstadiaAtiva: null,
            inicio: '',
            donoCarro: '',
            vagaPreferencial: (row['vagaPreferencial'] == 1),
            temCadastro: false,
            valorHora: valorHora,
            idSecao: idSecao,
          );

          await EstacionamentoRepository.instance.updateVaga(vaga);
        }
      }

      await _carregarDados();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao finalizar: $e')));
      }
    }
  }

  Future<void> _cancelarFatura(Estadia estadia) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancelar fatura'),
        content: Text('Deseja cancelar a fatura desta estadia? Esta ação define o valor para R\$0,00.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Cancelar fatura'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    try {
      await estadia.cancelarFatura(_banco);
      await _carregarDados();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao cancelar fatura: $e')));
      }
    }
  }

  // ──────────────────────────────────────────
  // Widgets auxiliares
  // ──────────────────────────────────────────

  Widget _buildFiltroPlacas() {
    final placas = ['Todos', ..._placasCarros];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: placas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final placa = placas[i];
          final isTodos = placa == 'Todos';
          final isSelected =
              isTodos ? _placaSelecionada == null : _placaSelecionada == placa;

          return GestureDetector(
            onTap: () {
              setState(() => _placaSelecionada = isTodos ? null : placa);
              _aplicarFiltro();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.greyLight.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  if (!isTodos) ...[
                    Icon(Icons.directions_car_rounded,
                        size: 14,
                        color: isSelected ? AppColors.white : AppColors.grey),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    placa,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isSelected ? AppColors.white : AppColors.grey,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ──────────────────────────────────────────
  // Build
  // ──────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final semLogin = !_loading &&
        _erro == null &&
        ClientSession.profileNotifier.value == null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Minhas Reservas',
                          style: AppTextStyles.headlineMedium.copyWith(
                            color: AppColors.darkPrimary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_placasCarros.length} '
                          '${_placasCarros.length == 1 ? 'veículo' : 'veículos'} '
                          'cadastrado${_placasCarros.length == 1 ? '' : 's'}',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.grey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _loading ? null : _carregarDados,
                    icon: const Icon(Icons.refresh_rounded,
                        color: AppColors.primary),
                    tooltip: 'Atualizar reservas',
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.receipt_long_rounded,
                        color: AppColors.primary, size: 24),
                  ),
                ],
              ),
            ),
          ),

          if (semLogin)
            const Expanded(child: _SemLoginView())
          else ...[
            if (_temMultiploCarros && !_loading && _erro == null) ...[
              _buildFiltroPlacas(),
              const SizedBox(height: 12),
            ],

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.greyLight.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: AppColors.white,
                  unselectedLabelColor: AppColors.grey,
                  labelStyle: AppTextStyles.bodyMedium
                      .copyWith(fontWeight: FontWeight.w700),
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(
                      child: _TabLabelWithBadge(
                          label: 'Futuras',
                          count: _futurasFiltradas.length),
                    ),
                    Tab(
                      child: _TabLabelWithBadge(
                          label: 'Histórico',
                          count: _passadasFiltradas.length),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _erro != null
                      ? _ErroView(mensagem: _erro!, onRetry: _carregarDados)
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _ListaEstadias(
                              estadias: _futurasFiltradas,
                              isFutura: true,
                              showPlaca: _placaSelecionada == null &&
                                  _temMultiploCarros,
                              onCancelar: _cancelarReserva,
                              onFinalizar: _finalizarEstadia,
                              emptyMessage: 'Nenhuma reserva futura',
                            ),
                            _ListaEstadias(
                              estadias: _passadasFiltradas,
                              isFutura: false,
                              showPlaca: _placaSelecionada == null &&
                                  _temMultiploCarros,
                              onCancelar: null,
                              onFinalizar: null,
                              onCancelarFatura: _cancelarFatura,
                              emptyMessage: 'Nenhuma estadia anterior',
                            ),
                          ],
                        ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
class _SemLoginView extends StatelessWidget {
  const _SemLoginView();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_person_rounded,
                size: 64, color: AppColors.greyLight),
            const SizedBox(height: 16),
            Text(
              'Faça login para ver suas reservas',
              style:
                  AppTextStyles.bodyMedium.copyWith(color: AppColors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
class _ErroView extends StatelessWidget {
  final String mensagem;
  final VoidCallback onRetry;
  const _ErroView({required this.mensagem, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded,
                size: 48, color: AppColors.greyLight),
            const SizedBox(height: 16),
            Text(mensagem,
                style:
                    AppTextStyles.bodyMedium.copyWith(color: AppColors.error),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
class _TabLabelWithBadge extends StatelessWidget {
  final String label;
  final int count;
  const _TabLabelWithBadge({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        if (count > 0) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 10, fontWeight: FontWeight.w800)),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
class _ListaEstadias extends StatelessWidget {
  final List<Estadia> estadias;
  final bool isFutura;
  final bool showPlaca;
  final Future<void> Function(Estadia)? onCancelar;
  final Future<void> Function(Estadia)? onFinalizar;
  final Future<void> Function(Estadia)? onCancelarFatura;
  final String emptyMessage;

  const _ListaEstadias({
    required this.estadias,
    required this.isFutura,
    required this.showPlaca,
    required this.onCancelar,
    this.onFinalizar,
    this.onCancelarFatura,
    required this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (estadias.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isFutura
                  ? Icons.event_available_rounded
                  : Icons.history_rounded,
              size: 56,
              color: AppColors.greyLight,
            ),
            const SizedBox(height: 16),
            Text(emptyMessage,
                style:
                    AppTextStyles.bodyMedium.copyWith(color: AppColors.grey)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        itemCount: estadias.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, i) => _CartaoEstadia(
          estadia: estadias[i],
          isFutura: isFutura,
          showPlaca: showPlaca,
          onCancelar: onCancelar != null ? () => onCancelar!(estadias[i]) : null,
          onFinalizar: onFinalizar != null ? () { onFinalizar!(estadias[i]); } : null,
          onCancelarFatura: onCancelarFatura != null ? () => onCancelarFatura!(estadias[i]) : null,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
class _CartaoEstadia extends StatelessWidget {
  final Estadia estadia;
  final bool isFutura;
  final bool showPlaca;
  final VoidCallback? onCancelar;
  final VoidCallback? onFinalizar;
  final VoidCallback? onCancelarFatura;

  const _CartaoEstadia({
    required this.estadia,
    required this.isFutura,
    required this.showPlaca,
    this.onCancelar,
    this.onFinalizar,
    this.onCancelarFatura,
  });

  Future<String?> _fetchEstacionamentoNome(int? idEstacionamento) async {
    if (idEstacionamento == null) return null;
    final banco = BancoSQLite();
    await banco.open();
    final rows = await banco.db.rawQuery('SELECT nome FROM estacionamento WHERE id = ?', [idEstacionamento]);
    if (rows.isEmpty) return null;
    return rows.first['nome']?.toString();
  }

  // Fallback: se o idEstacionamento da estadia for nulo, tentar resolver via vaga->secao->estacionamento
  Future<String?> _fetchEstacionamentoNomePorVaga(int? idVaga, int? idEstacionamento) async {
    final nomeDireto = await _fetchEstacionamentoNome(idEstacionamento);
    if (nomeDireto != null && nomeDireto.isNotEmpty) return nomeDireto;

    if (idVaga == null) return null;
    final banco = BancoSQLite();
    await banco.open();

    // Tenta obter idSecao da vaga
    final vagaRows = await banco.db.rawQuery('SELECT idSecao FROM vaga WHERE id = ? LIMIT 1', [idVaga]);
    if (vagaRows.isEmpty) return null;
    final idSecao = vagaRows.first['idSecao'] as int?;
    if (idSecao == null) return null;

    final secaoRows = await banco.db.rawQuery('SELECT idEstacionamento FROM secao WHERE id = ? LIMIT 1', [idSecao]);
    if (secaoRows.isEmpty) return null;
    final idEst = secaoRows.first['idEstacionamento'] as int?;
    if (idEst == null) return null;

    final rows = await banco.db.rawQuery('SELECT nome FROM estacionamento WHERE id = ? LIMIT 1', [idEst]);
    if (rows.isEmpty) return null;
    return rows.first['nome']?.toString();
  }

  String _formatarData(DateTime dt) => DateFormat('dd/MM/yyyy').format(dt);
  String _formatarHora(DateTime dt) => DateFormat('HH:mm').format(dt);

  String _labelStatus() {
    if (estadia.horarioSaida == null) return 'Em andamento';
    return isFutura ? 'Confirmada' : 'Concluída';
  }

  Color _corStatus() {
    if (estadia.horarioSaida == null) return Colors.orange;
    return isFutura ? AppColors.primary : AppColors.grey;
  }

  String _labelPagamento(String? forma) {
    switch (forma) {
      case 'cartao':   return 'Cartão';
      case 'pix':      return 'Pix';
      case 'dinheiro': return 'Dinheiro';
      default:         return 'Não informado';
    }
  }

  IconData _iconePagamento(String? forma) {
    switch (forma) {
      case 'cartao':   return Icons.credit_card_rounded;
      case 'pix':      return Icons.qr_code_rounded;
      case 'dinheiro': return Icons.attach_money_rounded;
      default:         return Icons.payment_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _corStatus();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.local_parking_rounded,
                      color: AppColors.primary, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  // ✅ idVaga é String: "A1", "B3", etc.
                                  'Vaga ${estadia.idVaga.isNotEmpty ? estadia.idVaga : '—'}',
                                  style: AppTextStyles.titleMedium
                                      .copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                // mostra nome do estacionamento (se disponível)
                                FutureBuilder<String?>(
                                  future: _fetchEstacionamentoNomePorVaga(estadia.idVaga, estadia.idEstacionamento),
                                  builder: (context, snap) {
                                    if (!snap.hasData || snap.data == null || snap.data!.isEmpty) {
                                      return const SizedBox.shrink();
                                    }
                                    return Text(
                                      snap.data!,
                                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey),
                                    );
                                  },
                                ),
                              ],
                            ),
                            if (showPlaca)
                              Row(children: [
                                const Icon(Icons.directions_car_rounded,
                                    size: 13, color: AppColors.grey),
                                const SizedBox(width: 4),
                                Text(estadia.placaCarro,
                                    style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.grey,
                                        fontWeight: FontWeight.w600)),
                              ])
                            else
                              Text(estadia.placaCarro,
                                  style: AppTextStyles.bodySmall
                                      .copyWith(color: AppColors.grey)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(_labelStatus(),
                            style: AppTextStyles.bodySmall.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 10)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: AppColors.greyLight.withValues(alpha: 0.3)),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: _InfoChip(
                    icon: Icons.calendar_month_rounded,
                    label: 'Data',
                    value: _formatarData(estadia.dataEntrada),
                  ),
                ),
                Expanded(
                  child: _InfoChip(
                    icon: Icons.access_time_rounded,
                    label: 'Entrada',
                    value: _formatarHora(estadia.horarioEntrada),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: _InfoChip(
                    icon: Icons.logout_rounded,
                    label: 'Saída',
                    value: estadia.horarioSaida != null
                        ? _formatarHora(estadia.horarioSaida!)
                        : '—',
                  ),
                ),
                Expanded(
                  child: _InfoChip(
                    icon: _iconePagamento(estadia.formaPagamento),
                    label: 'Pagamento',
                    value: _labelPagamento(estadia.formaPagamento),
                  ),
                ),
              ],
            ),
          ),

          if (estadia.valor > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.grey)),
                  Text(
                    'R\$ ${estadia.valor.toStringAsFixed(2).replaceAll('.', ',')}',
                    style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.darkPrimary,
                        fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),

          // Se a estadia ainda não teve saída registrada, permite finalizar
          if (estadia.horarioSaida == null && onFinalizar != null)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              decoration: BoxDecoration(
                color: AppColors.greyLight.withValues(alpha: 0.15),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onFinalizar,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text('Finalizar Estadia',
                      style: AppTextStyles.button.copyWith(color: AppColors.primary)),
                ),
              ),
            )
          // Se já foi concluída (histórico) permite cancelar a fatura
          else if (!isFutura && onCancelarFatura != null && estadia.valor > 0)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              decoration: BoxDecoration(
                color: AppColors.greyLight.withValues(alpha: 0.15),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onCancelarFatura,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.error),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text('Cancelar Fatura',
                      style: AppTextStyles.button.copyWith(color: AppColors.error)),
                ),
              ),
            )
          else if (isFutura && onCancelar != null)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              decoration: BoxDecoration(
                color: AppColors.greyLight.withValues(alpha: 0.15),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onCancelar,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.error),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text('Cancelar Reserva',
                      style:
                          AppTextStyles.button.copyWith(color: AppColors.error)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.grey)),
              Text(value,
                  style: AppTextStyles.titleSmall
                      .copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }
}