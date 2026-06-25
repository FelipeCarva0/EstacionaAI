import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/auth/session/funcionario_session.dart';
import 'package:estacionaai/features/auth/session/proprietario.session.dart';
import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:estacionaai/features/owner/presentation/state/owner_estacionamentos_store.dart';
import 'package:estacionaai/shared/data/repositories/estacionamento_repository.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';
import 'package:estacionaai/shared/models/vaga.dart';

/// Modelo de um registro de histórico de uso do estacionamento.
class HistoricoRegistro {
  final String placa;
  final String codigoVaga;
  final String data;
  final String horaEntrada;
  final String horaSaida;
  final double valorCobrado;
  final String nomeCliente;
  final String modeloCarro;

  const HistoricoRegistro({
    required this.placa,
    required this.codigoVaga,
    required this.data,
    required this.horaEntrada,
    required this.horaSaida,
    required this.valorCobrado,
    required this.nomeCliente,
    required this.modeloCarro,
  });
}

class OwnerHistoryPage extends StatefulWidget {
  final bool showAppBar;

  const OwnerHistoryPage({super.key, this.showAppBar = false});

  @override
  State<OwnerHistoryPage> createState() => _OwnerHistoryPageState();
}

class _OwnerHistoryPageState extends State<OwnerHistoryPage> {
  final OwnerEstacionamentosStore _store = OwnerEstacionamentosStore.instance;
  final _repo = EstacionamentoRepository.instance;
  final TextEditingController _searchController = TextEditingController();
  int? _selectedEstacionamentoId;
  String _searchQuery = '';
  bool _carregando = true;
  String? _erroCarregamento;

  @override
  void initState() {
    super.initState();
    _carregarDadosFirebase();
  }

  Future<void> _carregarDadosFirebase() async {
    try {
      final cnpj = _cnpjDaSessao();
      if (cnpj == null || cnpj.isEmpty) return;

      final lista = await _repo.loadByCnpjFromFirebase(cnpj);
      _store.setAll(lista);
    } catch (e) {
      if (!mounted) return;
      setState(() => _erroCarregamento = e.toString());
    } finally {
      if (mounted) {
        setState(() => _carregando = false);
      }
    }
  }

  String? _cnpjDaSessao() {
    final session = UserSession.current;
    if (session is ProprietarioSession) return session.cnpj;
    if (session is FuncionarioSession) return session.cnpjContratante;
    return null;
  }

  Estacionamento? _resolveEstacionamentoSelecionado(
      List<Estacionamento> estacionamentos) {
    if (estacionamentos.isEmpty) {
      return null;
    }

    if (_selectedEstacionamentoId == null) {
      return estacionamentos.first;
    }

    for (final estacionamento in estacionamentos) {
      if (estacionamento.id == _selectedEstacionamentoId) {
        return estacionamento;
      }
    }

    return estacionamentos.first;
  }

  List<HistoricoRegistro> _filtrarRegistros(List<HistoricoRegistro> registros) {
    if (_searchQuery.isEmpty) {
      return registros;
    }

    final q = _searchQuery.toLowerCase();
    return registros.where((r) {
      return r.placa.toLowerCase().contains(q) ||
          r.codigoVaga.toLowerCase().contains(q) ||
          r.data.contains(q) ||
          r.nomeCliente.toLowerCase().contains(q);
    }).toList();
  }

  List<HistoricoRegistro> _buildRegistros(Estacionamento estacionamento) {
    final registros = <HistoricoRegistro>[];

    for (final secao in estacionamento.secoes) {
      for (final vaga in secao.vagas) {
        if (!vaga.vagaOcupada) {
          continue;
        }

        final entrada = _parseDataHora(vaga.data, vaga.inicio);
        if (entrada == null) {
          continue;
        }

        final duracao = _buildDuracao(vaga);
        final saida = entrada.add(duracao);
        final valorCobrado =
            ((duracao.inMinutes / 60) * vaga.valorHora).toDouble();
        final carro = vaga.carro;
        final placa = carro?.placa.trim() ?? '';
        final modelo = carro?.modelo.trim() ?? '';

        registros.add(
          HistoricoRegistro(
            placa: placa.isEmpty ? "Sem placa" : placa,
            codigoVaga: vaga.codigoVaga,
            data: _formatarData(entrada),
            horaEntrada: _formatarHora(entrada),
            horaSaida: _formatarHora(saida),
            valorCobrado: valorCobrado,
            nomeCliente: vaga.donoCarro.isEmpty ? 'Cliente não identificado' : vaga.donoCarro,
            modeloCarro: modelo.isEmpty ? 'Modelo não informado' : modelo,
          ),
        );
      }
    }

    registros.sort(
      (a, b) => _parseDataHora(b.data, b.horaEntrada)!
          .compareTo(_parseDataHora(a.data, a.horaEntrada)!),
    );

    return registros;
  }

  Duration _buildDuracao(Vaga vaga) {
    final placa = vaga.carro?.placa ?? '';
    final seed = vaga.codigoVaga.codeUnits.fold<int>(
          0,
          (total, char) => total + char,
        ) +
        placa.codeUnits.fold<int>(
          0,
          (total, char) => total + char,
        );

    final horas = 1 + (seed % 4);
    final minutos = (seed % 4) * 15;
    return Duration(hours: horas, minutes: minutos);
  }

  DateTime? _parseDataHora(String data, String hora) {
    final partesData = data.split('/');
    final partesHora = hora.split(':');

    if (partesData.length != 3 || partesHora.length != 2) {
      return null;
    }

    final dia = int.tryParse(partesData[0]);
    final mes = int.tryParse(partesData[1]);
    final ano = int.tryParse(partesData[2]);
    final horas = int.tryParse(partesHora[0]);
    final minutos = int.tryParse(partesHora[1]);

    if (dia == null ||
        mes == null ||
        ano == null ||
        horas == null ||
        minutos == null) {
      return null;
    }

    return DateTime(ano, mes, dia, horas, minutos);
  }

  String _formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year.toString();
    return '$dia/$mes/$ano';
  }

  String _formatarHora(DateTime data) {
    final horas = data.hour.toString().padLeft(2, '0');
    final minutos = data.minute.toString().padLeft(2, '0');
    return '$horas:$minutos';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── Resumo de faturamento ───
  Widget _buildResumo(List<HistoricoRegistro> registros) {
    final total = registros.fold<double>(0, (s, r) => s + r.valorCobrado);
    final dataMaisRecente = registros.isEmpty ? null : registros.first.data;
    final totalMaisRecente = dataMaisRecente == null
        ? 0.0
        : registros
            .where((r) => r.data == dataMaisRecente)
            .fold<double>(0, (s, r) => s + r.valorCobrado);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.darkPrimary, AppColors.darkSecondary],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dataMaisRecente == null
                      ? 'Último dia'
                      : 'Último dia ($dataMaisRecente)',
                  style:
                      AppTextStyles.bodySmall.copyWith(color: AppColors.greyLight),
                ),
                const SizedBox(height: 4),
                Text(
                  'R\$ ${totalMaisRecente.toStringAsFixed(2)}',
                  style: AppTextStyles.displaySmall.copyWith(color: AppColors.white),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 48, color: AppColors.grey),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Geral',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.greyLight)),
                const SizedBox(height: 4),
                Text(
                  'R\$ ${total.toStringAsFixed(2)}',
                  style: AppTextStyles.displaySmall.copyWith(color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEstacionamentoSelector(
    List<Estacionamento> estacionamentos,
    Estacionamento estacionamentoSelecionado,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.greyLight.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Escolha o estacionamento',
              style: AppTextStyles.labelMedium,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              isExpanded: true,
              value: estacionamentoSelecionado.id,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.background,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.greyLight),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
              items: estacionamentos
                  .map(
                    (estacionamento) => DropdownMenuItem<int>(
                      value: estacionamento.id,
                      child: Text(
                        estacionamento.nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              selectedItemBuilder: (context) {
                return estacionamentos
                    .map(
                      (estacionamento) => Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          estacionamento.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.darkPrimary),
                        ),
                      ),
                    )
                    .toList();
              },
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _selectedEstacionamentoId = value;
                  _searchQuery = '';
                  _searchController.clear();
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSemEstacionamentos() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_parking_rounded,
              size: 56, color: AppColors.greyLight),
          const SizedBox(height: 12),
          Text(
            'Nenhum estacionamento cadastrado.',
            style: AppTextStyles.bodyLarge.copyWith(color: AppColors.grey),
          ),
        ],
      ),
    );
  }

  // ─── Card de registro ───
  Widget _buildRegistroCard(HistoricoRegistro registro) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.greyLight.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Linha 1: placa + vaga + data
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.darkPrimary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  registro.placa,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.white,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  registro.codigoVaga,
                  style: AppTextStyles.titleSmall.copyWith(color: AppColors.primary),
                ),
              ),
              const Spacer(),
              Text(registro.data, style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 12),

          // Linha 2: cliente e carro
          Row(
            children: [
              const Icon(Icons.person_outline_rounded,
                  size: 16, color: AppColors.darkTertiary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${registro.nomeCliente}  •  ${registro.modeloCarro}',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.darkTertiary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Linha 3: horários e valor
          Row(
            children: [
              const Icon(Icons.access_time_rounded,
                  size: 16, color: AppColors.darkTertiary),
              const SizedBox(width: 6),
              Text(
                '${registro.horaEntrada} → ${registro.horaSaida}',
                style: AppTextStyles.bodyMedium,
              ),
              const Spacer(),
              Text(
                'R\$ ${registro.valorCobrado.toStringAsFixed(2)}',
                style: AppTextStyles.titleLarge.copyWith(color: AppColors.success),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_erroCarregamento != null) {
      return Scaffold(body: Center(child: Text('Erro: $_erroCarregamento')));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text('Histórico'),
              centerTitle: true,
            )
          : null,
      body: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          final estacionamentos = _store.estacionamentos;
          final estacionamentoSelecionado =
              _resolveEstacionamentoSelecionado(estacionamentos);

          if (estacionamentoSelecionado == null) {
            return _buildSemEstacionamentos();
          }

          final todosRegistros = _buildRegistros(estacionamentoSelecionado);
          final registros = _filtrarRegistros(todosRegistros);

          return Column(
            children: [
              _buildResumo(todosRegistros),
              _buildEstacionamentoSelector(
                estacionamentos,
                estacionamentoSelecionado,
              ),

              // Barra de busca
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _searchController,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.search,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.darkPrimary),
                  decoration: InputDecoration(
                    hintText: 'Buscar por placa, vaga, data ou cliente...',
                    hintStyle: AppTextStyles.bodySmall,
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppColors.darkTertiary, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded,
                                color: AppColors.grey, size: 20),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.greyLight),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                ),
              ),

              // Contagem
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${registros.length} registro${registros.length == 1 ? '' : 's'}',
                    style: AppTextStyles.labelMedium,
                  ),
                ),
              ),

              // Lista
              Expanded(
                child: registros.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.history_rounded,
                                size: 56, color: AppColors.greyLight),
                            const SizedBox(height: 12),
                            Text(
                              todosRegistros.isEmpty
                                  ? 'Este estacionamento ainda não possui histórico.'
                                  : 'Nenhum registro encontrado',
                              style: AppTextStyles.bodyLarge
                                  .copyWith(color: AppColors.grey),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: registros.length,
                        itemBuilder: (_, i) => _buildRegistroCard(registros[i]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
