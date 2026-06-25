import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:estacionaai/features/auth/application/business_session.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/auth/presentation/pages/owner_register_page.dart';
import 'package:estacionaai/features/auth/presentation/widgets/auth_register_button.dart';
import 'package:estacionaai/shared/models/funcionario.dart';
import 'package:estacionaai/shared/models/proprietario.dart';
import 'package:estacionaai/shared/presentation/widgets/bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';
import 'package:sqflite/sqflite.dart';

enum LoginProfileBusiness { employee, owner }

class LoginPageBusiness extends StatefulWidget {
  const LoginPageBusiness({super.key});

  @override
  State<LoginPageBusiness> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPageBusiness> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  LoginProfileBusiness _selectedProfile = LoginProfileBusiness.employee;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEmployee = _selectedProfile == LoginProfileBusiness.employee;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.darkPrimary,
              AppColors.darkSecondary,
              AppColors.background,
            ],
            stops: [0, 0.38, 0.38],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: -80,
                right: -40,
                child: _buildDecorativeCircle(
                  size: 220,
                  color: AppColors.primaryLight.withValues(alpha: 0.28),
                ),
              ),
              Positioned(
                top: 140,
                left: -50,
                child: _buildDecorativeCircle(
                  size: 140,
                  color: AppColors.white.withValues(alpha: 0.08),
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.black.withValues(alpha: 0.18),
                                blurRadius: 18,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.local_parking_rounded,
                            color: AppColors.white,
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Estaciona Aí',
                          style: AppTextStyles.displayMedium.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Entre como funcionário ou proprietário do estacionamento para continuar.',
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: AppColors.background,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.black.withValues(alpha: 0.12),
                                blurRadius: 24,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Escolha o tipo de acesso',
                                style: AppTextStyles.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isEmployee
                                    ? 'Acesse o sistema interno e gerencie operações do estacionamento.'
                                    : 'Gerencie o estacionamento e acompanhe as operações.',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.grey,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: _ProfileSelectorCard(
                                      label: 'Funcionário',
                                      icon: Icons.person_outline_rounded,
                                      description:
                                          'Gerencie vagas e operações do estacionamento',
                                      selected: isEmployee,
                                      onTap: () {
                                        setState(() {
                                          _selectedProfile =
                                              LoginProfileBusiness.employee;
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _ProfileSelectorCard(
                                      label: 'Proprietário',
                                      icon: Icons.storefront_outlined,
                                      description:
                                          'Administre seu estacionamento, monitore vagas',
                                      selected: !isEmployee,
                                      onTap: () {
                                        setState(() {
                                          _selectedProfile =
                                              LoginProfileBusiness.owner;
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Text('E-mail', style: AppTextStyles.titleMedium),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.email],
                                autocorrect: false,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.darkPrimary,
                                ),
                                decoration: _buildInputDecoration(
                                  hintText: isEmployee
                                      ? 'funcionario@email.com'
                                      : 'proprietario@email.com',
                                  prefixIcon: Icons.alternate_email_rounded,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text('Senha', style: AppTextStyles.titleMedium),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _passwordController,
                                keyboardType: TextInputType.visiblePassword,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                autocorrect: false,
                                obscureText: _obscurePassword,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.darkPrimary,
                                ),
                                onSubmitted: (_) => _handleLogin(),
                                decoration: _buildInputDecoration(
                                  hintText: 'Digite qualquer senha',
                                  prefixIcon: Icons.lock_outline_rounded,
                                  suffixIcon: IconButton(
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: AppColors.grey,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: _handleLogin,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  child: Text(
                                    isEmployee
                                        ? 'Entrar como funcionário'
                                        : 'Entrar como proprietário',
                                    style: AppTextStyles.button,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (!isEmployee)
                                AuthRegisterButton(
                                  label: 'Cadastrar-se como proprietário',
                                  icon: Icons.add_business_outlined,
                                  onPressed: _handleRegister,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDecorativeCircle({required double size, required Color color}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey),
      prefixIcon: Icon(prefixIcon, color: AppColors.darkTertiary),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.greyLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

Future<void> _handleLogin() async {
  final email = _emailController.text.trim();
  final senha = _passwordController.text;

  if (email.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Informe seu e-mail')),
    );
    return;
  }

  if (senha.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Informe sua senha')),
    );
    return;
  }

  try {
    Object profile;
    // ✅ Instância correta (sem .instance)
    final syncFirebase = SyncFirebase();

    if (_selectedProfile == LoginProfileBusiness.owner) {
      final rows = await database.db.rawQuery(
        'SELECT * FROM proprietario WHERE email = ? AND senha = ?',
        [email, senha],
      );

      Map map;

      if (rows.isNotEmpty) {
        map = rows.first;
      } else {
        print('⚠️ Não encontrado localmente, buscando no Firebase...');
        final snapshot = await syncFirebase.firestore
            .collection('proprietarios')
            .where('email', isEqualTo: email)
            .where('senha', isEqualTo: senha)
            .limit(1)
            .get();

        if (snapshot.docs.isEmpty) throw Exception('Não encontrado');

        map = snapshot.docs.first.data();

        await database.db.insert(
          'proprietario',
          Map<String, dynamic>.from(map),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        print('✅ Proprietário sincronizado do Firebase para o SQLite!');
      }

      profile = Proprietario(
        cnpj: map['cnpj'],
        nome: map['nome'] ?? '',
        dataNascimento:
            DateTime.tryParse(map['dataNascimento'] ?? '') ?? DateTime(2000),
        email: map['email'] ?? '',
        telefone: map['telefone'] ?? '',
        senha: map['senha'] ?? '',
      );
    } else {
      final rows = await database.db.rawQuery(
        'SELECT * FROM funcionario WHERE email = ? AND senha = ?',
        [email, senha],
      );

      Map map;

      if (rows.isNotEmpty) {
        map = rows.first;
      } else {
        print('⚠️ Não encontrado localmente, buscando no Firebase...');
        final snapshot = await syncFirebase.firestore
            .collection('funcionarios')
            .where('email', isEqualTo: email)
            .where('senha', isEqualTo: senha)
            .limit(1)
            .get();

        if (snapshot.docs.isEmpty) throw Exception('Não encontrado');

        map = snapshot.docs.first.data();

        await database.db.insert(
          'funcionario',
          Map<String, dynamic>.from(map),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        print('✅ Funcionário sincronizado do Firebase para o SQLite!');
      }

      profile = Funcionario(
        cpf: map['cpf'],
        nome: map['nome'] ?? '',
        email: map['email'] ?? '',
        cnpjContratante: map['cnpjContratante'] ?? '',
        idEstacionamento:
            int.tryParse(map['idEstacionamento']?.toString() ?? '') ?? 0,
        senha: map['senha'] ?? '',
      );
    }

    // Mantém informação do tipo de acesso (proprietário vs funcionário)
    final isOwner = _selectedProfile == LoginProfileBusiness.owner;

    final tipoAcesso = isOwner
        ? BusinessSession.proprietario
        : BusinessSession.funcionario;

    await BusinessSession.login(perfil: profile, tipoAcesso: tipoAcesso);

    if (!mounted) return;

    // Após login no flavor Business, sempre abrir a interface "business"
    // (aqui `isOwner: true` indica que deve mostrar as abas do proprietário),
    // enquanto permissões internas (canEdit) permanecem baseadas em
    // `BusinessSession.tipoAcesso(profile)` para diferenciar proprietário
    // de funcionário.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => BottomNavBar(isOwner: true),
      ),
    );
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Email e/ou senha incorretos, tente novamente'),
      ),
    );
  }
}

  Future<void> _handleRegister() async {
    final registered = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const OwnerRegisterPage()));

    if (!mounted || registered != true) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => BottomNavBar(isOwner: true)),
    );
  }
}

class _ProfileSelectorCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  const _ProfileSelectorCard({
    required this.label,
    required this.icon,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppColors.darkPrimary : AppColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.greyLight,
              width: 1.4,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: selected ? AppColors.primary : AppColors.darkPrimary,
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: AppTextStyles.titleLarge.copyWith(
                  color: selected ? AppColors.white : AppColors.darkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: AppTextStyles.bodySmall.copyWith(
                  color: selected ? AppColors.background : AppColors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
