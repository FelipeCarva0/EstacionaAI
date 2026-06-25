import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/client/application/client_session.dart';
import 'package:estacionaai/shared/models/cliente.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:estacionaai/shared/presentation/widgets/input_masks.dart';
import 'package:estacionaai/shared/data/database/popula.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';

class ClientRegisterPage extends StatefulWidget {
  const ClientRegisterPage({super.key});

  @override
  State<ClientRegisterPage> createState() => _ClientRegisterPageState();
}

class _ClientRegisterPageState extends State<ClientRegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  DateTime? _birthDate;
  bool _isPreferential = false;
  String _preferentialType = 'Idoso';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSaving = false;

  static const _preferentialTypes = [
    'Idoso',
    'Pessoa com deficiência',
    'Gestante',
    'TEA',
    'Outro',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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
            stops: [0, 0.3, 0.3],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: AppColors.white,
                      tooltip: 'Voltar',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Cadastro de cliente',
                      style: AppTextStyles.displaySmall.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Crie sua conta para reservar vagas e manter seus dados salvos.',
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
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Nome completo'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _nameController,
                              keyboardType: TextInputType.name,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              autofillHints: const [AutofillHints.name],
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.darkPrimary,
                              ),
                              decoration: _buildInputDecoration(
                                hintText: 'Digite seu nome completo',
                                prefixIcon: Icons.person_outline_rounded,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Informe seu nome';
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: 18),
                            _buildLabel('E-mail'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              autocorrect: false,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.darkPrimary,
                              ),
                              decoration: _buildInputDecoration(
                                hintText: 'Digite seu e-mail',
                                prefixIcon: Icons.alternate_email_rounded,
                              ),
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (email.isEmpty) return 'Informe seu e-mail';
                                if (!email.contains('@')) {
                                  return 'Informe um e-mail válido';
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: 18),
                            _buildLabel('Telefone'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                              ],
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                PhoneInputFormatter(),
                              ],
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.darkPrimary,
                              ),
                              decoration: _buildInputDecoration(
                                hintText: '(31) 99999-9999',
                                prefixIcon: Icons.phone_outlined,
                              ),
                            ),
                            const SizedBox(height: 18),
                            _buildLabel('Data de nascimento'),
                            const SizedBox(height: 8),
                            _BirthDateField(
                              value: _birthDate,
                              onTap: _selectBirthDate,
                            ),
                            const SizedBox(height: 18),
                            _buildLabel('Senha'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _passwordController,
                              keyboardType: TextInputType.visiblePassword,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.newPassword,
                              ],
                              autocorrect: false,
                              obscureText: _obscurePassword,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.darkPrimary,
                              ),
                              decoration: _buildInputDecoration(
                                hintText: 'Crie uma senha',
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
                              validator: (value) {
                                if (value == null || value.length < 6) {
                                  return 'Use ao menos 6 caracteres';
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: 18),
                            _buildLabel('Confirmar senha'),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _confirmPasswordController,
                              keyboardType: TextInputType.visiblePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [
                                AutofillHints.newPassword,
                              ],
                              autocorrect: false,
                              obscureText: _obscureConfirmPassword,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.darkPrimary,
                              ),
                              decoration: _buildInputDecoration(
                                hintText: 'Repita sua senha',
                                prefixIcon: Icons.lock_reset_rounded,
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _obscureConfirmPassword =
                                          !_obscureConfirmPassword;
                                    });
                                  },
                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.grey,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value != _passwordController.text) {
                                  return 'As senhas precisam ser iguais';
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: 18),
                            SwitchListTile(
                              value: _isPreferential,
                              onChanged: (value) {
                                setState(() => _isPreferential = value);
                              },
                              contentPadding: EdgeInsets.zero,
                              activeColor: AppColors.primary,
                              title: Text(
                                'Cliente preferencial',
                                style: AppTextStyles.titleMedium,
                              ),
                              subtitle: Text(
                                'Use para identificar benefícios de vaga.',
                                style: AppTextStyles.bodySmall,
                              ),
                            ),
                            if (_isPreferential) ...[
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                value: _preferentialType,
                                decoration: _buildInputDecoration(
                                  hintText: 'Tipo preferencial',
                                  prefixIcon: Icons.accessible_rounded,
                                ),
                                dropdownColor: AppColors.white,
                                items: _preferentialTypes
                                    .map(
                                      (type) => DropdownMenuItem(
                                        value: type,
                                        child: Text(type),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _preferentialType = value);
                                },
                              ),
                            ],
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _isSaving ? null : _submit,
                                icon: _isSaving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.white,
                                        ),
                                      )
                                    : const Icon(Icons.person_add_alt_1_rounded),
                                label: Text(
                                  _isSaving ? 'Cadastrando...' : 'Cadastrar',
                                  style: AppTextStyles.button,
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.white,
                                  disabledBackgroundColor: AppColors.greyLight,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(label, style: AppTextStyles.titleMedium);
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }

Future<void> _selectBirthDate() async {
  final now = DateTime.now();
  final selectedDate = await showDatePicker(
    context: context,
    initialDate: _birthDate ?? DateTime(now.year - 18),
    firstDate: DateTime(1900),
    lastDate: now,
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.primary,
                onPrimary: AppColors.white,
                surface: AppColors.background,
                onSurface: AppColors.darkPrimary,
                secondary: AppColors.primary,
                onSecondary: AppColors.white,
                surfaceContainerHigh: AppColors.white,
              ),
          dialogTheme: DialogThemeData(
            backgroundColor: AppColors.background,
            elevation: 24,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          iconTheme: const IconThemeData(
            color: AppColors.darkTertiary,
          ),
          dividerTheme: const DividerThemeData(
            color: AppColors.greyLight,
          ),
        ),
        child: child!,
      );
    },
  );

  if (selectedDate == null) return;

  setState(() {
    _birthDate = selectedDate;
  });
}

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    if (_birthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe a data de nascimento')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {

      /* Excluir dados 
      String queryDelete = "DELETE FROM cliente";
      await database.db.rawQuery(queryDelete);
      //await debugPopularBanco(database.db);
      */
      
      /* Inserir cliente atual */
      String queryInsert = "INSERT INTO cliente (email, senha, nome, dataNascimento, ehPreferencial, tipoPreferencial, telefone) VALUES (?, ?, ?, ?, ?, ?, ?)";
      final normalizedPhone = onlyDigits(_phoneController.text);

      await database.db.rawInsert(queryInsert, [
        _emailController.text,
        _passwordController.text,
        _nameController.text,
        _birthDate!.toIso8601String(),
        _isPreferential,
        _preferentialType,
        normalizedPhone,
      ]);

      await SyncFirebase().insertCliente({
        'email': _emailController.text,
        'nome': _nameController.text,
        'dataNascimento': _birthDate!.toIso8601String(),
        'telefone': normalizedPhone,
        'senha': _passwordController.text,
        'ehPreferencial': _isPreferential,
        'tipoPreferencial': _preferentialType,
    });

       /* Print para debugar */
       String querySelect = "SELECT * FROM cliente";
       List<Map> clientes = await database.db.rawQuery(querySelect);
           for (final cliente in clientes) 
             print(cliente); // imprime cada linha como Map


      await ClientSession.register(
        nome: _nameController.text,
        email: _emailController.text,
        senha: _passwordController.text,
        telefone: normalizedPhone,
        dataNascimento: _birthDate!,
        ehPreferencial: _isPreferential,
        tipoPreferencial: _preferentialType,
      );

      setState(() => _isSaving = false);

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      print("\n\n\n\nDeu erro: $e\n\n\n\n");
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível cadastrar o cliente')),
      );
    }
  }
}

class _BirthDateField extends StatelessWidget {
  final DateTime? value;
  final VoidCallback onTap;

  const _BirthDateField({
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayDate = value == null
        ? 'Selecione a data'
        : '${value!.day.toString().padLeft(2, '0')}/'
            '${value!.month.toString().padLeft(2, '0')}/${value!.year}';

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.greyLight),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                color: AppColors.darkTertiary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  displayDate,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color:
                        value == null ? AppColors.grey : AppColors.darkPrimary,
                  ),
                ),
              ),
              const Icon(Icons.expand_more_rounded, color: AppColors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
