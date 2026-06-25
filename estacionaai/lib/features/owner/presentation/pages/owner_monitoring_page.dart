import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/auth/session/funcionario_session.dart';
import 'package:estacionaai/features/auth/session/proprietario.session.dart';
import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:estacionaai/features/owner/presentation/pages/vacancy_details.dart';
import 'package:estacionaai/features/owner/presentation/state/owner_estacionamentos_store.dart';
import 'package:estacionaai/shared/data/repositories/estacionamento_repository.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';
import 'package:estacionaai/shared/models/secao.dart';
import 'package:estacionaai/shared/models/vaga.dart';

class OwnerMonitoringPage extends StatefulWidget {
  const OwnerMonitoringPage({super.key});

  @override
  State<OwnerMonitoringPage> createState() => _OwnerMonitoringPageState();
}

class _OwnerMonitoringPageState extends State<OwnerMonitoringPage>
    with WidgetsBindingObserver {
  final OwnerEstacionamentosStore _store = OwnerEstacionamentosStore.instance;
  final _repo = EstacionamentoRepository.instance;
  int? _selectedEstacionamentoId;
  bool _carregando = true;
  String? _erroCarregamento;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _carregarDadosFirebase();
  }

@override
void dispose() {
  WidgetsBinding.instance.removeObserver(this);
  super.dispose();
}

@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  if (state == AppLifecycleState.resumed) {
    _carregarDadosFirebase();
  }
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

  int qtdVagasOcupadas(List<Secao> secoes) {
    int total = 0;
    for (final secao in secoes) {
      total += secao.vagas.isEmpty
          ? secao.vagasOcupadas
          : secao.vagas.where((vaga) => vaga.vagaOcupada).length;
    }
    return total;
  }

  int capacidadeTotal(List<Secao> secoes) {
    int total = 0;
    for (final secao in secoes) {
      total += secao.qtdVagas;
    }
    return total;
  }

  Estacionamento? _resolveEstacionamentoSelecionado(
    List<Estacionamento> estacionamentos,
  ) {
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

  Future<void> _showControleAcessoDialog() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: AppColors.white,
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          title: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.lock_open_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Controle de acesso',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: AppColors.darkPrimary,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Escolha uma ação para liberar ou bloquear o acesso ao estacionamento.',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey),
              ),
              const SizedBox(height: 18),
            ],
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Liberar'),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Acesso liberado')),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.block, size: 18),
                    label: const Text('Bloquear'),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Acesso bloqueado')),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _showBuscarVeiculoDialog() {
    final TextEditingController searchController = TextEditingController();
    List<Vaga> filteredVagas = [];

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            final estacionamentoSelecionado = _resolveEstacionamentoSelecionado(
              _store.estacionamentos,
            );
            if (estacionamentoSelecionado == null) return const SizedBox();

            final allVagas = estacionamentoSelecionado.secoes
                .expand((secao) => secao.vagas)
                .where((vaga) => vaga.vagaOcupada)
                .toList();

            void updateFilteredVagas(String query) {
              if (query.isEmpty) {
                filteredVagas = [];
              } else {
                filteredVagas = allVagas
                    .where(
                      (vaga) =>
                          vaga.donoCarro.toLowerCase().contains(
                            query.toLowerCase(),
                          ) ||
                          (vaga.carro?.placa.toLowerCase() ?? '').contains(
                            query.toLowerCase(),
                          ),
                    )
                    .toList();
              }
              setState(() {});
            }

            return AlertDialog(
              title: const Text('Buscar veículo'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: searchController,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.search,
                      textCapitalization: TextCapitalization.characters,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        hintText: 'Digite nome do proprietário ou placa...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: updateFilteredVagas,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 200, // Fixed height for the list
                      child:
                          filteredVagas.isEmpty &&
                              searchController.text.isNotEmpty
                          ? const Center(
                              child: Text('Nenhum veículo encontrado.'),
                            )
                          : ListView.builder(
                              itemCount: filteredVagas.length,
                              itemBuilder: (context, index) {
                                final vaga = filteredVagas[index];
                                final placa = vaga.carro?.placa.trim() ?? '';
                                return ListTile(
                                  leading: Icon(
                                    Icons.directions_car,
                                    color: AppColors.primary,
                                  ),
                                  title: Text(
                                    placa.isEmpty ? 'Sem placa' : placa,
                                  ),
                                  subtitle: Text(vaga.donoCarro),
                                  onTap: () {
                                    Navigator.pop(dialogContext);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            VacancyDetailsPage(vaga: vaga),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Fechar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHeroSection(
    List<Estacionamento> estacionamentos,
    Estacionamento estacionamentoSelecionado,
    int vagasOcupadas,
    int vagasDisponiveis,
    int capacidade,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.darkPrimary, AppColors.darkSecondary],
          ),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Início',
              style: AppTextStyles.labelLarge.copyWith(
                color: AppColors.greyLight,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              estacionamentoSelecionado.nome,
              style: AppTextStyles.displaySmall.copyWith(
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Veja a ocupação das vagas e acesse ações rápidas do estacionamento.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.greyLight,
              ),
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<int>(
              isExpanded: true,
              value: estacionamentoSelecionado.id,
              iconEnabledColor: AppColors.primary,
              dropdownColor: AppColors.white,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.darkPrimary,
              ),
              decoration: InputDecoration(
                labelStyle: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.grey,
                ),
                filled: true,
                fillColor: AppColors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.primary),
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
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.darkPrimary,
                          ),
                        ),
                      ),
                    )
                    .toList();
              },
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _selectedEstacionamentoId = value;
                });
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    icon: Icons.local_parking_rounded,
                    label: 'Ocupadas',
                    value: vagasOcupadas.toString(),
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Livres',
                    value: vagasDisponiveis.toString(),
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    icon: Icons.grid_view_rounded,
                    label: 'Capacidade',
                    value: capacidade.toString(),
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _buildQuickAction(
                  icon: Icons.lock_open_rounded,
                  label: 'Controle de acesso',
                  onTap: _showControleAcessoDialog,
                ),
                _buildQuickAction(
                  icon: Icons.search_rounded,
                  label: 'Buscar veículo',
                  onTap: _showBuscarVeiculoDialog,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: AppTextStyles.headlineMedium.copyWith(
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.greyLight),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.white.withOpacity(0.12)),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: AppTextStyles.labelLarge.copyWith(color: AppColors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSemEstacionamentos() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.local_parking_rounded,
              size: 56,
              color: AppColors.greyLight,
            ),
            const SizedBox(height: 12),
            Text(
              'Nenhum estacionamento disponível para monitoramento.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyLarge.copyWith(color: AppColors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSemSecoes(Estacionamento estacionamento) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.greyLight.withValues(alpha: 0.4)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.grid_view_rounded,
              size: 56,
              color: AppColors.greyLight,
            ),
            const SizedBox(height: 12),
            Text(
              '${estacionamento.nome} ainda não possui seções cadastradas.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyLarge.copyWith(color: AppColors.grey),
            ),
          ],
        ),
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
      body: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          final estacionamentos = _store.estacionamentos;
          final estacionamentoSelecionado = _resolveEstacionamentoSelecionado(
            estacionamentos,
          );

          if (estacionamentoSelecionado == null) {
            return _buildSemEstacionamentos();
          }

          final secoes = estacionamentoSelecionado.secoes;
          final vagasOcupadas = qtdVagasOcupadas(secoes);
          final capacidade = capacidadeTotal(secoes);
          final vagasDisponiveis = capacidade - vagasOcupadas;

          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _buildHeroSection(
                estacionamentos,
                estacionamentoSelecionado,
                vagasOcupadas,
                vagasDisponiveis,
                capacidade,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Text(
                  'Mapa das seções',
                  style: AppTextStyles.headlineSmall,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Toque em uma vaga para abrir os detalhes do veículo.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.grey,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              if (secoes.isEmpty)
                _buildSemSecoes(estacionamentoSelecionado)
              else
                ...secoes.map(_buildSecaoGrid),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSecaoGrid(Secao secao) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Seção ${secao.nome}',
                    style: AppTextStyles.titleMedium
                        .copyWith(color: AppColors.primary),
                  ),
                ),
                const Spacer(),
                Text('${secao.qtdVagas} vagas', style: AppTextStyles.bodySmall),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final largura = constraints.maxWidth;
                final crossAxisCount = largura < 340
                    ? 5
                    : largura < 470
                    ? 6
                    : 8;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: secao.qtdVagas,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (context, index) {
                    Vaga? vaga;
                    if (index < secao.vagas.length) {
                      vaga = secao.vagas[index];
                    }

                    final ocupada = vaga?.vagaOcupada ?? false;

                    return GestureDetector(
                      onTap: () {
                        if (vaga != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => VacancyDetailsPage(vaga: vaga!),
                            ),
                          );
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: ocupada ? AppColors.error : AppColors.success,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.black.withValues(alpha: 0.08),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            vaga?.codigoVaga ?? '${secao.nome}${index + 1}',
                            style: AppTextStyles.labelLarge
                                .copyWith(color: AppColors.white),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
