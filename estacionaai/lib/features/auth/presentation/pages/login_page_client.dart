import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/auth/presentation/pages/client_register_page.dart';
import 'package:estacionaai/features/auth/presentation/widgets/auth_register_button.dart';
import 'package:estacionaai/features/client/application/client_session.dart';
import 'package:estacionaai/shared/models/cliente.dart';
import 'package:estacionaai/shared/presentation/widgets/bottom_nav_bar.dart';
import 'package:flutter/material.dart';

class LoginPageClient extends StatefulWidget {
  final bool returnOnSuccess;

  const LoginPageClient({
    super.key,
    this.returnOnSuccess = false,
  });


  @override
  State<LoginPageClient> createState() => _LoginPageClientState();
}

class _LoginPageClientState extends State<LoginPageClient> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                          'Entre para reservar vagas e acompanhar seus estacionamentos.',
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
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Login de Usuário',
                                style: AppTextStyles.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Acesse sua conta para reservar vagas próximas.',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.grey,
                                ),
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
                                  hintText: 'usuario@email.com',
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
                                onSubmitted: (_) => _handleLogin(),
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.darkPrimary,
                                ),
                                decoration: _buildInputDecoration(
                                  hintText: 'Digite sua senha',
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
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  child: Text(
                                    'Entrar',
                                    style: AppTextStyles.button,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              AuthRegisterButton(
                                label: 'Cadastrar-se',
                                icon: Icons.person_add_alt_1_rounded,
                                onPressed: _handleRegister,
                              ),

                              const SizedBox(height: 12),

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

  Widget _buildDecorativeCircle({
    required double size,
    required Color color,
  }) {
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
      prefixIcon: Icon(prefixIcon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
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
    // ClientSession.login() já faz o SELECT, busca os carros,
    // monta o Cliente completo e notifica o profileNotifier
    await ClientSession.login(
      Cliente(
        email: email,
        senha: senha,
        nome: '',
        dataNascimento: DateTime(2000),
        ehPreferencial: false,
        tipoPreferencial: '',
      ),
    );
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Email e/ou senha incorretos, tente novamente')),
    );
    return;
  }

  if (!mounted) return;

  if (widget.returnOnSuccess) {
    Navigator.of(context).pop(true);
    return;
  }

  Navigator.of(context).pushReplacement(
    MaterialPageRoute(builder: (_) => BottomNavBar(isOwner: false)),
  );
}

  Future<void> _handleRegister() async {
    final registered = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ClientRegisterPage()),
    );

    if (!mounted || registered != true) return;

    if (widget.returnOnSuccess) {
      Navigator.of(context).pop(true);
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => BottomNavBar(isOwner: false),
      ),
    );
  }
}
