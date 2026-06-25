import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/auth/application/business_session.dart';
import 'package:estacionaai/shared/presentation/widgets/input_masks.dart';
import 'package:estacionaai/features/auth/presentation/pages/login_page_business.dart';
import 'package:estacionaai/features/client/presentation/pages/about_page.dart';
import 'package:estacionaai/features/owner/presentation/pages/owner_history_page.dart';
import 'package:estacionaai/features/owner/presentation/state/owner_estacionamentos_store.dart';

class OwnerProfilePage extends StatefulWidget {
  const OwnerProfilePage({super.key});

  @override
  State<OwnerProfilePage> createState() => _OwnerProfilePageState();
}

class _OwnerProfilePageState extends State<OwnerProfilePage> {
  final OwnerEstacionamentosStore _store = OwnerEstacionamentosStore.instance;

  @override
  void initState() {
    super.initState();
    BusinessSession.load();
    _carregarPerfilFirebase();
  }

  Future<void> _carregarPerfilFirebase() async {
    await BusinessSession.load();

    final profile = BusinessSession.profileNotifier.value;
    final cnpj = profile == null ? '' : BusinessSession.cnpj(profile);
    if (cnpj.isEmpty) return;

    final proprietario = await BusinessSession.readProprietarioFromFirebase(
      cnpj,
    );
    if (proprietario == null) return;

    BusinessSession.profileNotifier.value = proprietario;

    final current = UserSession.current;
    if (current != null) {
      current.nome = proprietario.nome;
      current.email = proprietario.email;
      current.telefone = proprietario.telefone;
      if (proprietario.senha.isNotEmpty) {
        current.senha = proprietario.senha;
      }
      current.notify();
    }
  }

  Future<void> _editName(Object profile) async {
    final nome = await _showProfileFieldDialog(
      title: 'Editar nome',
      label: 'Nome',
      icon: Icons.badge_rounded,
      initialValue: BusinessSession.nome(profile),
      keyboardType: TextInputType.name,
      textCapitalization: TextCapitalization.words,
      allowEmpty: false,
    );
    
    if (nome == null) return;

    await BusinessSession.updateProfile(
      BusinessSession.copyWith(profile, nome: nome),
    );

  }

  Future<void> _editPhone(Object profile) async {

    try{

      final telefone = await _showProfileFieldDialog(
        title: 'Editar telefone',
        label: 'Telefone',
        icon: Icons.phone_rounded,
        initialValue: BusinessSession.telefone(profile),
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.telephoneNumber],
      );

      if (telefone == null) return;

      await BusinessSession.updateProfile(
        BusinessSession.copyWith(profile, telefone: telefone),
      );
    }catch(e){
      print ("\n\n\n\n\nDeu o erro: $e\n\n\n\n\n");
    }

  }

  Future<String?> _showProfileFieldDialog({
    required String title,
    required String label,
    required IconData icon,
    required String initialValue,
    TextInputType? keyboardType,
    TextInputAction textInputAction = TextInputAction.done,
    TextCapitalization textCapitalization = TextCapitalization.none,
    Iterable<String>? autofillHints,
    bool allowEmpty = true,
  }) async {
    final controller = TextEditingController(text: initialValue);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          title: Text(title, style: AppTextStyles.headlineSmall),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textCapitalization: textCapitalization,
            autofillHints: autofillHints,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.darkPrimary,
            ),
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: Icon(icon),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();
                if (!allowEmpty && value.isEmpty) return;

                Navigator.pop(dialogContext, value);
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );

    //controller.dispose();

    return result;
  }

  Future<void> _logout() async {
    await BusinessSession.logout();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPageBusiness()),
      (route) => false,
    );
  }

  Widget _buildLoggedBadge(Object profile) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_user_rounded,
            color: AppColors.success,
            size: 18,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Logado como ${BusinessSession.tipoAcesso(profile)}',
              style: AppTextStyles.labelLarge.copyWith(
                color: AppColors.white,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(
    Object profile,
    int quantidadeEstacionamentos,
  ) {
    final tipoAcesso = BusinessSession.tipoAcesso(profile);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.darkPrimary, AppColors.darkSecondary],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.white,
                child: Icon(
                  Icons.person_rounded,
                  color: AppColors.darkPrimary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Perfil do ${tipoAcesso.toLowerCase()}',
                      style: AppTextStyles.headlineSmall.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      BusinessSession.email(profile),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.greyLight,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            BusinessSession.nome(profile),
            style: AppTextStyles.displaySmall.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _buildLoggedBadge(profile),
          const SizedBox(height: 14),
          Text(
            '$quantidadeEstacionamentos estacionamento${quantidadeEstacionamentos == 1 ? '' : 's'} cadastrado${quantidadeEstacionamentos == 1 ? '' : 's'}',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.greyLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onEdit,
  }) {
    final displayValue = value.trim().isEmpty ? 'Não informado' : value;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.greyLight.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleSmall),
                const SizedBox(height: 4),
                Text(
                  displayValue,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: value.trim().isEmpty
                        ? AppColors.grey
                        : AppColors.darkPrimary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar $title',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.greyLight.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleSmall),
                const SizedBox(height: 4),
                Text(value, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMissingSessionState() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_person_rounded,
                  size: 64,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Sessão não encontrada',
                  style: AppTextStyles.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Entre novamente para carregar os dados do perfil.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const LoginPageBusiness(),
                        ),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Entrar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Object?>(
      valueListenable: BusinessSession.profileNotifier,
      builder: (context, profile, _) {
        if (profile == null) {
          return _buildMissingSessionState();
        }

        return AnimatedBuilder(
          animation: _store,
          builder: (context, _) {
            final quantidadeEstacionamentos = _store.estacionamentos.length;

            return Scaffold(
              backgroundColor: AppColors.background,
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                children: [
                  _buildProfileHeader(profile, quantidadeEstacionamentos),
                  const SizedBox(height: 20),
                  Text('Dados da conta', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: UserSession.current!,
                    builder: (context, _) {
                      return _buildEditableInfoCard(
                              icon: Icons.badge_rounded,
                              title: 'Nome',
                              value: UserSession.current!.nome,
                              onEdit: () => _editName(profile),
                            );
                      },
                  ),
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: UserSession.current!,
                    builder: (context, _) {
                      return _buildEditableInfoCard(
                              icon: Icons.badge_rounded,
                              title: 'Telefone',
                              value: formatPhone(UserSession.current!.telefone),
                              onEdit: () => _editPhone(profile),
                            );
                      },
                  ),
                  const SizedBox(height: 12),
                  _buildReadOnlyInfoCard(
                    icon: Icons.alternate_email_rounded,
                    title: 'E-mail',
                    value: BusinessSession.email(profile),
                  ),
                  if (BusinessSession.cnpj(profile).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildReadOnlyInfoCard(
                      icon: Icons.storefront_outlined,
                      title: 'CNPJ',
                      value: formatCnpj(BusinessSession.cnpj(profile)),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text('Acessos rápidos', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 12),
                  _ProfileActionCard(
                    icon: Icons.history_rounded,
                    title: 'Histórico',
                    subtitle: 'Consulte os registros por estacionamento.',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const OwnerHistoryPage(showAppBar: true),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _ProfileActionCard(
                    icon: Icons.info_outline_rounded,
                    title: 'Sobre',
                    subtitle: 'Veja informações do aplicativo e licenças.',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AboutPage(showAppBar: true),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: AppColors.error,
                    ),
                    label: Text(
                      'Sair da conta',
                      style: AppTextStyles.button.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ProfileActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.greyLight.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.darkTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.darkTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
