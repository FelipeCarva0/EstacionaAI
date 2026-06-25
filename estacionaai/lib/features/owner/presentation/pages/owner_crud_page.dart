import 'package:estacionaai/features/auth/session/proprietario.session.dart';
import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/owner/presentation/state/owner_estacionamentos_store.dart';
import 'package:estacionaai/shared/models/carro.dart';
import 'package:estacionaai/features/auth/application/business_session.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';
import 'package:estacionaai/shared/models/funcionario.dart';
import 'package:estacionaai/shared/models/secao.dart';
import 'package:estacionaai/shared/models/vaga.dart';
import 'package:estacionaai/shared/data/repositories/estacionamento_repository.dart';
import 'package:estacionaai/shared/data/repositories/funcionario_repository.dart';
import 'package:estacionaai/shared/presentation/widgets/bottom_nav_bar.dart';
import 'package:estacionaai/features/auth/session/funcionario_session.dart';

class OwnerCrudPage extends StatefulWidget {
  final bool canEdit;

  const OwnerCrudPage({super.key, this.canEdit = true});

  @override
  State<OwnerCrudPage> createState() => _OwnerCrudPageState();
}

class _OwnerCrudPageState extends State<OwnerCrudPage> {
  final OwnerEstacionamentosStore _store = OwnerEstacionamentosStore.instance;
  final _repo = EstacionamentoRepository.instance;

  bool _carregando = true;
  String? _erroCarregamento;
  bool _creating = false;

  final _nomeController = TextEditingController();
  final _donoController = TextEditingController();
  final _logoController = TextEditingController();
  final _precoController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  final _secoesController = TextEditingController();
  final List<TextEditingController> _vagasPorSecaoControllers = [];
  final Map<int, List<Funcionario>> _funcionariosPorEstacionamento = {};

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _donoController.dispose();
    _logoController.dispose();
    _precoController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _secoesController.dispose();
    for (var c in _vagasPorSecaoControllers) {
      c.dispose();
    }
    super.dispose();
  }

  // ── CARREGAMENTO ─────────────────────────────────────────────────────────────

  Future<void> _carregarDados() async {
    try {
      final session = UserSession.current;
      if (session == null || session is! ProprietarioSession) {
        setState(() => _carregando = false);
        return;
      }
      final lista = await _repo.loadByCnpjFromFirebase(session.cnpj);
      _store.setAll(lista);
    } catch (e) {
      setState(() => _erroCarregamento = e.toString());
    } finally {
      setState(() => _carregando = false);
    }
  }

  // ── CONTROLLERS ──────────────────────────────────────────────────────────────

  void _clearControllers() {
    _nomeController.clear();
    _donoController.clear();
    _logoController.clear();
    _precoController.clear();
    _latController.clear();
    _lngController.clear();
    _secoesController.clear();
    for (var c in _vagasPorSecaoControllers) {
      c.dispose();
    }
    _vagasPorSecaoControllers.clear();
  }

  void _fillControllers(Estacionamento estacionamento) {
    _nomeController.text = estacionamento.nome;
    _donoController.text = estacionamento.nomeDono;
    _logoController.text = estacionamento.logoEstacionamento;
    _precoController.text = estacionamento.preco.toStringAsFixed(2);
    _latController.text = estacionamento.latitude.toString();
    _lngController.text = estacionamento.longitude.toString();
    _secoesController.text = estacionamento.secoes.length.toString();

    for (var c in _vagasPorSecaoControllers) {
      c.dispose();
    }
    _vagasPorSecaoControllers.clear();

    for (var secao in estacionamento.secoes) {
      _vagasPorSecaoControllers.add(
        TextEditingController(text: secao.qtdVagas.toString()),
      );
    }
  }

  void _updateVagasControllers(String value, StateSetter setState) {
    final count = int.tryParse(value) ?? 0;
    setState(() {
      if (count > _vagasPorSecaoControllers.length) {
        for (int i = _vagasPorSecaoControllers.length; i < count; i++) {
          _vagasPorSecaoControllers.add(TextEditingController(text: '20'));
        }
      } else if (count < _vagasPorSecaoControllers.length) {
        for (int i = _vagasPorSecaoControllers.length - 1; i >= count; i--) {
          _vagasPorSecaoControllers[i].dispose();
          _vagasPorSecaoControllers.removeAt(i);
        }
      }
    });
  }

  Estacionamento _buildFromControllers({int? id, List<Secao>? secoesAtuais}) {
    final numSecoes = int.tryParse(_secoesController.text) ?? 0;
    final preco = double.tryParse(_precoController.text) ?? 5.0;
    final List<Secao> novasSecoes = [];

    for (int i = 0; i < numSecoes; i++) {
      final qtdVagas = i < _vagasPorSecaoControllers.length
          ? int.tryParse(_vagasPorSecaoControllers[i].text) ?? 20
          : 20;

      if (secoesAtuais != null && i < secoesAtuais.length) {
        final exist = secoesAtuais[i];
        exist.qtdVagas = qtdVagas;

        while (exist.vagas.length < qtdVagas) {
          final j = exist.vagas.length;
          exist.vagas.add(
            Vaga(
              idVaga: 0,
              vagaOcupada: false,
              carro: null,
              codigoVaga: '${exist.nome}${j + 1}',
              data: '',
              inicio: '',
              donoCarro: '',
              valorHora: preco,
            ),
          );
        }
        if (exist.vagas.length > qtdVagas) {
          exist.vagas.removeRange(qtdVagas, exist.vagas.length);
        }
        novasSecoes.add(exist);
      } else {
        final letra = String.fromCharCode(65 + i);
        final vagas = List.generate(
          qtdVagas,
          (j) => Vaga(
            idVaga: 0,
            vagaOcupada: false,
            carro: null,
            codigoVaga: '$letra${j + 1}',
            data: '',
            inicio: '',
            donoCarro: '',
            valorHora: preco,
          ),
        );
        novasSecoes.add(Secao(0, letra, qtdVagas, 0, id ?? 0, vagas: vagas));
      }
    }

    return Estacionamento(
      id: id,
      nome: _nomeController.text.trim(),
      nomeDono: _donoController.text.trim(),
      logoEstacionamento: _logoController.text.trim().isEmpty
          ? 'https://cdn-icons-png.flaticon.com/512/684/684908.png'
          : _logoController.text.trim(),
      preco: preco,
      latitude: double.tryParse(_latController.text) ?? 0.0,
      longitude: double.tryParse(_lngController.text) ?? 0.0,
      secoes: novasSecoes,
    );
  }

  // ── CRUD ─────────────────────────────────────────────────────────────────────

  Future<void> _addEstacionamento() async {
    if (_creating) return;
    _creating = true;
    try {
      _clearControllers();
      final confirmed = await _showFormDialog(title: 'Novo estacionamento');
      if (confirmed != true || _nomeController.text.trim().isEmpty) return;

      final session = UserSession.current as ProprietarioSession;
      final novo = await _repo.insert(_buildFromControllers(), session.cnpj);
      _store.add(novo);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Estacionamento criado com sucesso!')),
        );
      }
    } finally {
      _creating = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _editEstacionamento(int index) async {
    final estacionamentoAtual = _store.estacionamentos[index];
    _fillControllers(estacionamentoAtual);

    final confirmed = await _showFormDialog(
      title: 'Editar estacionamento',
      secoesAtuais: estacionamentoAtual.secoes,
      estacionamento: estacionamentoAtual,
    );
    if (confirmed != true || _nomeController.text.trim().isEmpty) return;

    final updated = _buildFromControllers(
      id: estacionamentoAtual.id,
      secoesAtuais: estacionamentoAtual.secoes,
    );
    await _repo.update(updated);
    _store.update(index, updated);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Estacionamento atualizado!')),
      );
    }
  }

  Future<void> _editOnlySections(int index) async {
    final estacionamentoAtual = _store.estacionamentos[index];
    _fillControllers(estacionamentoAtual);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text('Gerenciar seções', style: AppTextStyles.headlineSmall),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estacionamento: ${estacionamentoAtual.nome}',
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: 16),
                _buildField(
                  _secoesController,
                  'Número de seções',
                  Icons.grid_view_rounded,
                  keyboardType: TextInputType.number,
                  autocorrect: false,
                  onChanged: (value) =>
                      _updateVagasControllers(value, setState),
                ),
                if (_vagasPorSecaoControllers.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: List.generate(
                      _vagasPorSecaoControllers.length,
                      (i) => _buildSectionCounter(i, setState),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Cancelar',
                style: AppTextStyles.button.copyWith(color: AppColors.grey),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text('Salvar', style: AppTextStyles.button),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final updated = _buildFromControllers(
        id: estacionamentoAtual.id,
        secoesAtuais: estacionamentoAtual.secoes,
      );
      await _repo.update(updated);
      _store.update(index, updated);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seções configuradas com sucesso!')),
        );
      }
    }
  }

  Future<void> _deleteEstacionamento(int index) async {
    final estacionamento = _store.estacionamentos[index];
    final confirmed = await _showDeleteDialog(estacionamento.nome);
    if (confirmed != true) return;

    await _repo.delete(estacionamento.id);
    _store.removeAt(index);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${estacionamento.nome}" foi excluído.')),
      );
    }
  }

  // ── DIALOGS ──────────────────────────────────────────────────────────────────

  Future<bool?> _showFormDialog({
    required String title,
    List<Secao>? secoesAtuais,
    Estacionamento? estacionamento,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(title, style: AppTextStyles.headlineSmall),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildField(
                  _nomeController,
                  'Nome do estacionamento',
                  Icons.local_parking_rounded,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                _buildField(
                  _donoController,
                  'Nome do dono',
                  Icons.person_outline_rounded,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                _buildField(
                  _logoController,
                  'URL do logo (opcional)',
                  Icons.image_outlined,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                ),
                const SizedBox(height: 12),
                _buildField(
                  _precoController,
                  'Preço (R\$)',
                  Icons.attach_money_rounded,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  autocorrect: false,
                ),
                const SizedBox(height: 12),
                _buildField(
                  _secoesController,
                  'Número de seções',
                  Icons.grid_view_rounded,
                  keyboardType: TextInputType.number,
                  autocorrect: false,
                  onChanged: (value) =>
                      _updateVagasControllers(value, setState),
                ),
                const SizedBox(height: 12),
                _buildField(
                  _latController,
                  'Latitude',
                  Icons.location_on_outlined,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  autocorrect: false,
                ),
                const SizedBox(height: 12),
                _buildField(
                  _lngController,
                  'Longitude',
                  Icons.location_on_outlined,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  autocorrect: false,
                ),
                if (secoesAtuais != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _showVagasDialog(secoesAtuais),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.directions_car_outlined,
                            size: 18,
                          ),
                          label: const Text('Gerenciar vagas'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: estacionamento == null
                              ? null
                              : () => _showFuncionariosDialog(estacionamento),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryLight,
                            foregroundColor: AppColors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.person_outline, size: 18),
                          label: const Text('Gerenciar funcionários'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Cancelar',
                style: AppTextStyles.button.copyWith(color: AppColors.grey),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text('Salvar', style: AppTextStyles.button),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showDeleteDialog(String nome) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Excluir estacionamento',
          style: AppTextStyles.headlineSmall,
        ),
        content: Text(
          'Tem certeza que deseja excluir "$nome"?',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancelar',
              style: AppTextStyles.button.copyWith(color: AppColors.grey),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text('Excluir', style: AppTextStyles.button),
          ),
        ],
      ),
    );
  }

  Future<void> _showVagasDialog(
    List<Secao> secoesAtuais, {
    Future<void> Function(Vaga vaga)? onVagaSaved,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text('Gerenciar vagas', style: AppTextStyles.headlineSmall),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: secoesAtuais.map((secao) {
                  return ExpansionTile(
                    collapsedIconColor: AppColors.darkPrimary,
                    iconColor: AppColors.primary,
                    title: Text(
                      'Seção ${secao.nome} - ${secao.qtdVagas} vagas',
                      style: AppTextStyles.bodyMedium,
                    ),
                    children: secao.vagas.map((vaga) {
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          vaga.vagaPreferencial
                              ? Icons.accessible
                              : Icons.event_seat,
                          color: vaga.vagaPreferencial
                              ? AppColors.primary
                              : AppColors.darkPrimary,
                        ),
                        title: Text(
                          vaga.codigoVaga,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          vaga.vagaOcupada
                              ? '${_displayPlaca(vaga.carro)} · ${_displayModelo(vaga.carro)}'
                              : 'Vaga livre',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.grey,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit_rounded, size: 20),
                          color: AppColors.primary,
                          onPressed: () async {
                            final saved = await _showEditVagaDialog(vaga);

                            if (saved) {
                              if (onVagaSaved != null) {
                                await onVagaSaved(vaga);
                              }
                              if (ctx.mounted) setDialogState(() {});
                            }
                          },
                        ),
                      );
                    }).toList(),
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Fechar',
                style: AppTextStyles.button.copyWith(color: AppColors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showFuncionariosDialog(Estacionamento estacionamento) async {
    final funcionarios = _funcionariosPorEstacionamento.putIfAbsent(
      estacionamento.id,
      () => [],
    );

    if (funcionarios.isEmpty) {
      final loaded = await FuncionarioRepository.instance
          .getByEstacionamento(estacionamento.id);
      funcionarios.addAll(loaded);
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            'Gerenciar funcionários',
            style: AppTextStyles.headlineSmall,
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (funcionarios.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        'Nenhum funcionário cadastrado ainda.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.grey,
                        ),
                      ),
                    ),
                  ...funcionarios.asMap().entries.map((entry) {
                    final i = entry.key;
                    final func = entry.value;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.greyLight.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  func.nome,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  func.email,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.grey,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'CPF: ${func.cpf}',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_rounded),
                                color: AppColors.primary,
                                onPressed: () async {
                                  final updated =
                                      await _showFuncionarioFormDialog(
                                    estacionamento: estacionamento,
                                    funcionario: func,
                                  );
                                  if (updated != null) {
                                    await FuncionarioRepository.instance
                                        .update(updated);
                                    setState(() => funcionarios[i] = updated);
                                  }
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                    Icons.delete_outline_rounded),
                                color: AppColors.error,
                                onPressed: () async {
                                  await FuncionarioRepository.instance
                                      .delete(func.cpf);
                                  setState(() => funcionarios.removeAt(i));
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () async {
                      final novo = await _showFuncionarioFormDialog(
                        estacionamento: estacionamento,
                      );
                      if (novo != null) {
                        try {
                          await FuncionarioRepository.instance.insert(novo);
                          if (!mounted) return;
                          Navigator.of(context).pop();
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            BottomNavBar.navKey.currentState?.setOwnerIndex(2);
                          });
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'Erro ao cadastrar funcionário: $e')),
                            );
                          }
                        }
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Adicionar funcionário'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Fechar',
                style: AppTextStyles.button.copyWith(color: AppColors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<Funcionario?> _showFuncionarioFormDialog({
    required Estacionamento estacionamento,
    Funcionario? funcionario,
  }) async {
    final cpfController =
        TextEditingController(text: funcionario?.cpf ?? '');
    final nomeController =
        TextEditingController(text: funcionario?.nome ?? '');
    final emailController =
        TextEditingController(text: funcionario?.email ?? '');
    final telefoneController =
        TextEditingController(text: funcionario?.telefone ?? '');
    final senhaController =
        TextEditingController(text: funcionario?.senha ?? '');

    final result = await showDialog<Funcionario?>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          funcionario == null ? 'Novo funcionário' : 'Editar funcionário',
          style: AppTextStyles.headlineSmall,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildField(cpfController, 'CPF', Icons.badge_outlined,
                  keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              _buildField(
                  nomeController, 'Nome', Icons.person_outline_rounded,
                  textCapitalization: TextCapitalization.words),
              const SizedBox(height: 12),
              _buildField(emailController, 'E-mail', Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress, autocorrect: false),
              const SizedBox(height: 12),
              _buildField(
                  telefoneController, 'Telefone', Icons.phone_outlined,
                  keyboardType: TextInputType.phone, autocorrect: false),
              const SizedBox(height: 12),
              _buildField(senhaController, 'Senha', Icons.lock_outline,
                  autocorrect: false),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: Text('Cancelar',
                style: AppTextStyles.button.copyWith(color: AppColors.grey)),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(
                ctx,
                Funcionario(
                  cpf: cpfController.text.trim(),
                  nome: nomeController.text.trim(),
                  email: emailController.text.trim(),
                  cnpjContratante: BusinessSession.cnpj(
                      BusinessSession.profileNotifier.value!),
                  idEstacionamento: estacionamento.id,
                  senha: senhaController.text,
                  telefone: telefoneController.text.trim(),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: Text('Salvar', style: AppTextStyles.button),
          ),
        ],
      ),
    );

    // ✅ Dispose seguro: dialog já fechou antes de chegar aqui
    cpfController.dispose();
    nomeController.dispose();
    emailController.dispose();
    telefoneController.dispose();
    senhaController.dispose();

    return result;
  }

  // ── EDITAR VAGA ──────────────────────────────────────────────────────────────
  //
  // MUDANÇAS em relação à versão anterior:
  //   1. A assinatura agora retorna Future<bool> em vez de receber um callback
  //      onSaved. Isso elimina completamente a necessidade de chamar setState
  //      de dentro do dialog filho, evitando o crash _dependents.isEmpty.
  //
  //   2. Os controllers são criados aqui e disposados logo após o showDialog
  //      retornar (sem finally), garantindo que o dialog esteja 100% fechado
  //      antes do dispose.
  //
  //   3. O chamador (_showVagasDialog) é responsável por chamar onVagaSaved e
  //      setDialogState via addPostFrameCallback, já com os controllers
  //      descartados.

  Future<bool> _showEditVagaDialog(Vaga vaga) async {
    // Controllers criados localmente para este dialog
    final placaController =
        TextEditingController(text: vaga.carro?.placa ?? '');
    final donoController = TextEditingController(text: vaga.donoCarro);
    final modeloController =
        TextEditingController(text: vaga.carro?.modelo ?? '');
    final dataController = TextEditingController(text: vaga.data);
    final inicioController = TextEditingController(text: vaga.inicio);
    final valorController =
        TextEditingController(text: vaga.valorHora.toStringAsFixed(2));

    bool preferencial = vaga.vagaPreferencial;
    bool ocupado = vaga.vagaOcupada;
    bool cadastro = vaga.temCadastro;

    final saved = await showDialog<bool>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (context, setVagaState) => AlertDialog(
              backgroundColor: AppColors.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                'Detalhes da vaga ${vaga.codigoVaga}',
                style: AppTextStyles.headlineSmall,
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile.adaptive(
                      value: preferencial,
                      activeColor: AppColors.primary,
                      title: Text('Preferencial',
                          style: AppTextStyles.bodyMedium),
                      subtitle: Text(
                        'Marca esta vaga como preferencial.',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.grey),
                      ),
                      onChanged: (v) =>
                          setVagaState(() => preferencial = v),
                    ),
                    SwitchListTile.adaptive(
                      value: ocupado,
                      activeColor: AppColors.primary,
                      title: Text('Vaga ocupada',
                          style: AppTextStyles.bodyMedium),
                      subtitle: Text(
                        'Se marcada, permite preencher dados do veículo.',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.grey),
                      ),
                      onChanged: (v) => setVagaState(() => ocupado = v),
                    ),
                    if (ocupado) ...[
                      const SizedBox(height: 8),
                      _buildField(
                        placaController,
                        'Placa',
                        Icons.confirmation_number_outlined,
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        donoController,
                        'Nome do proprietário',
                        Icons.person_outline_rounded,
                        keyboardType: TextInputType.name,
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        modeloController,
                        'Modelo do carro',
                        Icons.directions_car_outlined,
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildField(
                              dataController,
                              'Data',
                              Icons.calendar_today_outlined,
                              keyboardType: TextInputType.datetime,
                              autocorrect: false,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildField(
                              inicioController,
                              'Início',
                              Icons.access_time_outlined,
                              keyboardType: TextInputType.datetime,
                              autocorrect: false,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        valorController,
                        'Valor por hora',
                        Icons.attach_money_rounded,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        autocorrect: false,
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile.adaptive(
                        value: cadastro,
                        activeColor: AppColors.primary,
                        title: Text('Tem cadastro',
                            style: AppTextStyles.bodyMedium),
                        subtitle: Text(
                          'Indica se o dono está cadastrado no sistema.',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.grey),
                        ),
                        onChanged: (v) =>
                            setVagaState(() => cadastro = v),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Cancelar',
                      style: AppTextStyles.button
                          .copyWith(color: AppColors.grey)),
                ),
                FilledButton(
                  onPressed: () {
                    // Aplica as mudanças no objeto vaga antes de fechar
                    final carroAtual = vaga.carro;
                    vaga.vagaPreferencial = preferencial;
                    vaga.vagaOcupada = ocupado;

                    if (ocupado) {
                      vaga.temCadastro = cadastro;
                      vaga.carro = Carro(
                        placa: placaController.text.trim().toUpperCase(),
                        modelo: modeloController.text.trim(),
                        ano: carroAtual?.ano ?? DateTime.now().year,
                        cor: carroAtual?.cor ?? '',
                        emailCliente: carroAtual?.emailCliente ?? '',
                      );
                      vaga.donoCarro = donoController.text.trim();
                      vaga.data = dataController.text.trim();
                      vaga.inicio = inicioController.text.trim();
                      vaga.valorHora = double.tryParse(
                              valorController.text.replaceAll(',', '.')) ??
                          vaga.valorHora;
                    } else {
                      vaga.temCadastro = false;
                      vaga.carro = null;
                      vaga.donoCarro = '';
                      vaga.data = '';
                      vaga.inicio = '';
                    }

                    // ✅ Fecha o dialog ANTES de qualquer setState externo
                    Navigator.pop(ctx, true);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Salvar', style: AppTextStyles.button),
                ),
              ],
            ),
          ),
        ) ??
        false;

    // ✅ Dispose APÓS o dialog fechar completamente (sem finally)
    //    Neste ponto o showDialog já retornou, então os controllers
    //    não estão mais sendo usados por nenhum widget na árvore.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      placaController.dispose();
      donoController.dispose();
      modeloController.dispose();
      dataController.dispose();
      inicioController.dispose();
      valorController.dispose();
    });

    return saved;
  }

  // ── WIDGETS ──────────────────────────────────────────────────────────────────

  String _displayPlaca(Carro? carro) {
    final p = carro?.placa.trim() ?? '';
    return p.isEmpty ? 'Sem placa' : p;
  }

  String _displayModelo(Carro? carro) {
    final m = carro?.modelo.trim() ?? '';
    return m.isEmpty ? 'Sem modelo' : m;
  }

  Widget _buildSectionCounter(int index, StateSetter setState) {
    final letra = String.fromCharCode(65 + index);
    final controller = _vagasPorSecaoControllers[index];
    int currentValue = int.tryParse(controller.text) ?? 20;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.greyLight.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              letra,
              style: AppTextStyles.labelLarge.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () {
                  if (currentValue > 0) {
                    setState(
                        () => controller.text = (currentValue - 1).toString());
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.remove_rounded,
                      size: 18, color: AppColors.darkPrimary),
                ),
              ),
              SizedBox(
                width: 42,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyLarge
                      .copyWith(fontWeight: FontWeight.w600),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              InkWell(
                onTap: () => setState(
                    () => controller.text = (currentValue + 1).toString()),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.add_rounded,
                      size: 18, color: AppColors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool autocorrect = true,
    void Function(String)? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      autocorrect: autocorrect,
      onChanged: onChanged,
      style:
          AppTextStyles.bodyMedium.copyWith(color: AppColors.darkPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTextStyles.bodySmall,
        prefixIcon: Icon(icon, color: AppColors.darkTertiary, size: 20),
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
    );
  }

  Widget _buildHeader(List<Estacionamento> estacionamentos) {
    final totalSecoes = estacionamentos.fold<int>(
        0, (t, e) => t + e.secoes.length);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.darkPrimary,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Estacionamentos',
            style:
                AppTextStyles.displaySmall.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Gerencie os dados principais de cada unidade do owner em um só lugar.',
            style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.white.withValues(alpha: 0.88)),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildSummaryChip(
                icon: Icons.local_parking_rounded,
                label: '${estacionamentos.length} cadastrados',
              ),
              _buildSummaryChip(
                icon: Icons.grid_view_rounded,
                label: '$totalSecoes seções',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryChip(
      {required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.white, size: 18),
          const SizedBox(width: 8),
          Text(label,
              style:
                  AppTextStyles.labelLarge.copyWith(color: AppColors.white)),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    Color? color,
    VoidCallback? onTap,
  }) {
    final chipColor = color ?? AppColors.darkPrimary;
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: chipColor),
          const SizedBox(width: 6),
          Text(label,
              style: AppTextStyles.labelMedium.copyWith(color: chipColor)),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.edit_rounded,
                size: 14, color: chipColor.withValues(alpha: 0.7)),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: content,
        ),
      );
    }
    return content;
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border:
            Border.all(color: AppColors.greyLight.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          const Icon(Icons.local_parking_rounded,
              size: 64, color: AppColors.greyLight),
          const SizedBox(height: 16),
          Text('Nenhum estacionamento cadastrado',
              style:
                  AppTextStyles.bodyLarge.copyWith(color: AppColors.grey)),
          const SizedBox(height: 8),
          Text(
            'Comece criando sua primeira unidade para organizar as informações do owner.',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: widget.canEdit ? _addEstacionamento : null,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Criar agora'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(
                  horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEstacionamentoCard(
      int index, Estacionamento estacionamento) {
    final profile = BusinessSession.profileNotifier.value;
    final tipoAcesso = BusinessSession.tipoAcesso(profile!);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.network(
                  estacionamento.logoEstacionamento,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 72,
                    height: 72,
                    color: AppColors.greyLight.withValues(alpha: 0.35),
                    child: const Icon(Icons.local_parking_rounded,
                        color: AppColors.darkPrimary),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(estacionamento.nome,
                        style: AppTextStyles.headlineSmall),
                    const SizedBox(height: 4),
                    Text('Responsável: ${estacionamento.nomeDono}',
                        style: AppTextStyles.bodySmall),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildInfoChip(
                          icon: Icons.attach_money_rounded,
                          label:
                              'R\$ ${estacionamento.preco.toStringAsFixed(2)}/h',
                          color: AppColors.primary,
                        ),
                        if (tipoAcesso == 'Proprietário')
                          _buildInfoChip(
                            icon: Icons.grid_view_rounded,
                            label:
                                '${estacionamento.secoes.length} seções',
                            onTap: () => _editOnlySections(index),
                          ),
                        if (tipoAcesso == 'Funcionário')
                          _buildInfoChip(
                            icon: Icons.grid_view_rounded,
                            label:
                                '${estacionamento.secoes.length} seções',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: AppColors.darkTertiary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Lat ${estacionamento.latitude.toStringAsFixed(4)}  •  Lng ${estacionamento.longitude.toStringAsFixed(4)}',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.darkTertiary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (tipoAcesso == 'Proprietário')
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _editEstacionamento(index),
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('Editar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              if (tipoAcesso == 'Funcionário')
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showVagasDialog(
                      _store.estacionamentos[index].secoes,
                      onVagaSaved: (vaga) async {
                        await _repo.updateVaga(vaga);
                        final cnpj = (UserSession.current as FuncionarioSession).cnpjContratante;
                        final lista = await _repo.loadByCnpjFromFirebase(cnpj);
                        final novoIndex = lista.indexWhere(
                          (e) => e.id == _store.estacionamentos[index].id,
                        );
                        if (novoIndex != -1) {
                          _store.update(index, lista[novoIndex]);
                        }
                      },
                    ),//Correção
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('Editar Vagas'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              if (tipoAcesso == 'Proprietário')
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _deleteEstacionamento(index),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Excluir'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ── BUILD ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    if (_erroCarregamento != null) {
      return Scaffold(
          body: Center(child: Text('Erro: $_erroCarregamento')));
    }

    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final estacionamentos = _store.estacionamentos;

        final perfilAtual = BusinessSession.profileNotifier.value;
        final bool isFuncionario = perfilAtual != null &&
            BusinessSession.tipoAcesso(perfilAtual) ==
                BusinessSession.funcionario;

        return Scaffold(
          backgroundColor: AppColors.background,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
          floatingActionButton: widget.canEdit
              ? FloatingActionButton.extended(
                  onPressed: _creating ? null : _addEstacionamento,
                  backgroundColor:
                      _creating ? AppColors.grey : AppColors.primary,
                  icon:
                      const Icon(Icons.add_rounded, color: AppColors.white),
                  label: Text('Novo estacionamento',
                      style: AppTextStyles.button),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            children: [
              if (isFuncionario)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color:
                            AppColors.primary.withValues(alpha: 0.18)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline_rounded,
                          color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Aviso: seu usuário é um funcionário e não possui autorização para modificar cadastros.',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              _buildHeader(estacionamentos),
              const SizedBox(height: 18),
              Text('Sua lista', style: AppTextStyles.headlineSmall),
              const SizedBox(height: 6),
              Text(
                estacionamentos.isEmpty
                    ? 'Adicione o primeiro estacionamento para começar.'
                    : 'Gerencie os dados dos estacionamentos cadastrados.',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.grey),
              ),
              const SizedBox(height: 14),
              if (estacionamentos.isEmpty)
                _buildEmptyState()
              else
                ...List.generate(estacionamentos.length, (index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom:
                          index == estacionamentos.length - 1 ? 0 : 14,
                    ),
                    child: _buildEstacionamentoCard(
                        index, estacionamentos[index]),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}