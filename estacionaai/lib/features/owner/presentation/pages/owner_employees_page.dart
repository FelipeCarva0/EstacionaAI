import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/shared/models/funcionario.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';
import 'package:estacionaai/shared/data/repositories/estacionamento_repository.dart';
import 'package:estacionaai/shared/data/repositories/funcionario_repository.dart';
import 'package:estacionaai/features/auth/application/business_session.dart';
import 'package:estacionaai/features/auth/presentation/pages/login_page_business.dart';
import 'package:estacionaai/features/owner/presentation/pages/owner_crud_page.dart';

class OwnerEmployeesPage extends StatefulWidget {
  final bool canEdit;

  const OwnerEmployeesPage({super.key, this.canEdit = true});

  @override
  State<OwnerEmployeesPage> createState() => _OwnerEmployeesPageState();
}

class _OwnerEmployeesPageState extends State<OwnerEmployeesPage> with WidgetsBindingObserver {
  final _repo = EstacionamentoRepository.instance;

  bool _loading = true;
  String? _error;

  List<Estacionamento> _estacionamentos = [];
  final Map<int, List<Funcionario>> _funcionariosPorEstacionamento = {};
  int? _selectedEstacionamentoId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
  }

  bool _dialogShown = false;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // Recarrega os dados quando o app volta ao foreground — evita tela em branco
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final perfil = BusinessSession.profileNotifier.value;
      final cnpj = perfil == null ? '' : BusinessSession.cnpj(perfil);

      final lista = await _repo.loadByCnpjFromFirebase(cnpj);
      if (!mounted) return;
      setState(() {
        _estacionamentos = lista;
        _selectedEstacionamentoId = lista.isNotEmpty ? lista.first.id : null;
      });

      for (final e in lista) {
        final funcs = await FuncionarioRepository.instance.getByEstacionamento(e.id);
        if (!mounted) return;
        _funcionariosPorEstacionamento[e.id] = funcs;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Funcionario?> _showFuncionarioFormDialog({
    required Estacionamento estacionamento,
    Funcionario? funcionario,
  }) async {
    // Calcula o CNPJ antes de abrir o diálogo para evitar depender do contexto
    final perfil = BusinessSession.profileNotifier.value;
    final cnpjContratante = perfil == null ? '' : BusinessSession.cnpj(perfil);

    final result = await showDialog<Funcionario?>(
      context: context,
      builder: (ctx) => FuncionarioFormDialog(
        estacionamento: estacionamento,
        funcionario: funcionario,
        cnpjContratante: cnpjContratante,
      ),
    );

    return result;
  }

  

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(child: Text('Erro: ${_error}'));
    }

    // Use `canEdit` (injetado por BottomNavBar) to decidir se o usuário pode criar/editar
    final bool isOwner = widget.canEdit;

    // Exibe aviso caso o perfil atual seja um Funcionário (não tem autorização)
    final perfilAtual = BusinessSession.profileNotifier.value;
    final bool isFuncionario = perfilAtual != null && BusinessSession.tipoAcesso(perfilAtual) == BusinessSession.funcionario;

    // Ao entrar na aba de Funcionários como Funcionário, exibe um diálogo explicando a falta de autorização.
    if (isFuncionario && !_dialogShown) {
      _dialogShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          barrierDismissible: true,
          builder: (ctx) => AlertDialog(
            title: const Text('Acesso restrito'),
            content: const Text('Seu usuário é um funcionário e não possui autorização para modificar cadastros. Você pode sair para acessar com outro perfil.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Fechar'),
              ),
              TextButton(
                onPressed: () async {
                  await BusinessSession.logout();
                  Navigator.of(ctx).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginPageBusiness()),
                    (route) => false,
                  );
                },
                child: const Text('Sair'),
              ),
            ],
          ),
        );
      });
    }

    if (_estacionamentos.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.greyLight.withValues(alpha: 0.45)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_parking_rounded,
                size: 64,
                color: AppColors.greyLight,
              ),
              const SizedBox(height: 16),
              Text(
                'Nenhum estacionamento cadastrado',
                style: AppTextStyles.bodyLarge.copyWith(color: AppColors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                'Comece criando sua primeira unidade para organizar as informações do owner.',
                style: AppTextStyles.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: isOwner
                    ? () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => OwnerCrudPage(canEdit: widget.canEdit)));
                      }
                    : null,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Criar agora'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: 1,
        itemBuilder: (context, idx) {
          // Seletor no topo para escolher o estacionamento que será exibido
          final selectedId = _selectedEstacionamentoId;
          final Estacionamento? selectedEstacionamento = selectedId == null
              ? null
              : _estacionamentos.firstWhere((e) => e.id == selectedId, orElse: () => _estacionamentos.first);

          final estacionamentoToShow = selectedEstacionamento ?? _estacionamentos.first;
          final funcionarios = _funcionariosPorEstacionamento.putIfAbsent(estacionamentoToShow.id, () => []);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Banner de autorização (visível apenas para funcionários)
              if (isFuncionario)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline_rounded, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Aviso: seu usuário é um funcionário e não possui autorização para modificar cadastros.',
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),

              // Hero-like header similar to OwnerMonitoringPage
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.darkPrimary, AppColors.darkSecondary],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Funcionários',
                        style: AppTextStyles.labelLarge.copyWith(color: AppColors.greyLight),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        estacionamentoToShow.nome,
                        style: AppTextStyles.displaySmall.copyWith(color: AppColors.white),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Selecione a unidade para ver a lista de funcionários abaixo.',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.greyLight),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        isExpanded: true,
                        value: _selectedEstacionamentoId ?? estacionamentoToShow.id,
                        iconEnabledColor: AppColors.primary,
                        dropdownColor: AppColors.white,
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.darkPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary)),
                        ),
                        items: _estacionamentos.map((e) => DropdownMenuItem<int>(value: e.id, child: Text(e.nome))).toList(),
                        onChanged: (v) => setState(() => _selectedEstacionamentoId = v),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.white.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                                    child: Icon(Icons.people, color: AppColors.white, size: 18),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${funcionarios.length}',
                                    style: AppTextStyles.headlineMedium.copyWith(color: AppColors.white),
                                  ),
                                  const SizedBox(height: 2),
                                  Text('Funcionários', style: AppTextStyles.bodySmall.copyWith(color: AppColors.greyLight)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Apenas quando `canEdit` estiver habilitado é possível adicionar
                          if (isOwner)
                            InkWell(
                              onTap: () async {
                                final novo = await _showFuncionarioFormDialog(estacionamento: estacionamentoToShow);
                                if (novo != null) {
                                  try {
                                    await FuncionarioRepository.instance.insert(novo);
                                    if (!mounted) return;
                                    final funcsAtualizados = await FuncionarioRepository.instance.getByEstacionamento(estacionamentoToShow.id);
                                    if (!mounted) return;
                                    setState(() => _funcionariosPorEstacionamento[estacionamentoToShow.id] = funcsAtualizados);
                                  } catch (e) {
                                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro: $e')));
                                  }
                                }
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Ink(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(color: AppColors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.add_rounded, color: AppColors.white, size: 18),
                                    const SizedBox(width: 8),
                                    Text('Adicionar', style: AppTextStyles.labelLarge.copyWith(color: AppColors.white)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Employees list container
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.greyLight.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (funcionarios.isEmpty)
                      Text('Nenhum funcionário cadastrado.', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey)),
                    ...funcionarios.asMap().entries.map((entry) {
                      final i = entry.key;
                      final func = entry.value;
                      final initials = (func.nome.split(' ').where((p) => p.isNotEmpty).map((s) => s[0]).take(2).join()).toUpperCase();
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.primary.withOpacity(0.12),
                                child: Text(initials, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(func.nome, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 4),
                                    Text('${func.email} · CPF: ${func.cpf}', style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey)),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_rounded),
                                    color: AppColors.primary,
                                    onPressed: () async {
                                      final updated = await _showFuncionarioFormDialog(estacionamento: estacionamentoToShow, funcionario: func);
                                      if (updated != null) {
                                        await FuncionarioRepository.instance.update(updated);
                                        setState(() => funcionarios[i] = updated);
                                      }
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded),
                                    color: AppColors.error,
                                    onPressed: () async {
                                      await FuncionarioRepository.instance.delete(func.cpf);
                                      setState(() => funcionarios.removeAt(i));
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: isOwner
                          ? () async {
                              final parentContext = context;
                              final messenger = ScaffoldMessenger.of(parentContext);

                              final novo = await _showFuncionarioFormDialog(estacionamento: estacionamentoToShow);
                              if (novo != null) {
                                try {
                                  await FuncionarioRepository.instance.insert(novo);
                                  if (!mounted) return;

                                  final funcsAtualizados = await FuncionarioRepository.instance.getByEstacionamento(estacionamentoToShow.id);
                                  if (!mounted) return;

                                  setState(() {
                                    _funcionariosPorEstacionamento[estacionamentoToShow.id] = funcsAtualizados;
                                  });

                                  if (mounted) {
                                    messenger.showSnackBar(
                                      const SnackBar(content: Text('Funcionário cadastrado com sucesso!')),
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    messenger.showSnackBar(
                                      SnackBar(content: Text('Erro ao cadastrar funcionário: $e')),
                                    );
                                  }
                                }
                              }
                            }
                          : null,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Adicionar funcionário'),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.white),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

}

class FuncionarioFormDialog extends StatefulWidget {
  final Estacionamento estacionamento;
  final Funcionario? funcionario;
  final String cnpjContratante;

  const FuncionarioFormDialog({
    super.key,
    required this.estacionamento,
    this.funcionario,
    required this.cnpjContratante,
  });

  @override
  State<FuncionarioFormDialog> createState() => _FuncionarioFormDialogState();
}

class _FuncionarioFormDialogState extends State<FuncionarioFormDialog> {
  late final TextEditingController cpfController;
  late final TextEditingController nomeController;
  late final TextEditingController emailController;
  late final TextEditingController telefoneController;
  late final TextEditingController senhaController;

  @override
  void initState() {
    super.initState();
    cpfController = TextEditingController(text: widget.funcionario?.cpf ?? '');
    nomeController = TextEditingController(text: widget.funcionario?.nome ?? '');
    emailController = TextEditingController(text: widget.funcionario?.email ?? '');
    telefoneController = TextEditingController(text: widget.funcionario?.telefone ?? '');
    senhaController = TextEditingController(text: widget.funcionario?.senha ?? '');
  }

  @override
  void dispose() {
    cpfController.dispose();
    nomeController.dispose();
    emailController.dispose();
    telefoneController.dispose();
    senhaController.dispose();
    super.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool autocorrect = true,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      autocorrect: autocorrect,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        labelText: label,
        filled: true,
        fillColor: AppColors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        widget.funcionario == null ? 'Novo funcionário' : 'Editar funcionário',
        style: AppTextStyles.headlineSmall,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field(cpfController, 'CPF', Icons.badge_outlined, keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            _field(nomeController, 'Nome', Icons.person_outline_rounded, textCapitalization: TextCapitalization.words),
            const SizedBox(height: 12),
            _field(emailController, 'E-mail', Icons.email_outlined, keyboardType: TextInputType.emailAddress, autocorrect: false),
            const SizedBox(height: 12),
            _field(telefoneController, 'Telefone', Icons.phone_outlined, keyboardType: TextInputType.phone, autocorrect: false),
            const SizedBox(height: 12),
            _field(senhaController, 'Senha', Icons.lock_outline, autocorrect: false),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text('Cancelar', style: AppTextStyles.button.copyWith(color: AppColors.grey)),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              Funcionario(
                cpf: cpfController.text.trim(),
                nome: nomeController.text.trim(),
                email: emailController.text.trim(),
                cnpjContratante: widget.cnpjContratante,
                idEstacionamento: widget.estacionamento.id,
                senha: senhaController.text,
                telefone: telefoneController.text.trim(),
              ),
            );
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text('Salvar', style: AppTextStyles.button),
        ),
      ],
    );
  }
}
