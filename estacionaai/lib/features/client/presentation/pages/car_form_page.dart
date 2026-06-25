import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/client/application/client_session.dart';
import 'package:estacionaai/shared/models/carro.dart';

class CarFormPage extends StatefulWidget {
  final Carro? carro;   // null = novo carro, não-null = edição
  final int? index;     // índice na lista local (usado para edição)

  const CarFormPage({super.key, this.carro, this.index});

  @override
  State<CarFormPage> createState() => _CarFormPageState();
}

class _CarFormPageState extends State<CarFormPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _modeloController;
  late TextEditingController _placaController;
  late TextEditingController _anoController;
  late TextEditingController _corController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _modeloController = TextEditingController(text: widget.carro?.modelo ?? '');
    _placaController  = TextEditingController(text: widget.carro?.placa  ?? '');
    _anoController    = TextEditingController(text: widget.carro?.ano.toString() ?? '');
    _corController    = TextEditingController(text: widget.carro?.cor    ?? '');
  }

  @override
  void dispose() {
    _modeloController.dispose();
    _placaController.dispose();
    _anoController.dispose();
    _corController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final profile = ClientSession.profileNotifier.value;
    if (profile == null) return;

    setState(() => _isSaving = true);

    try {
      final novoCarro = Carro(
        placa: _placaController.text.trim().toUpperCase(),
        modelo: _modeloController.text.trim(),
        cor: _corController.text.trim(),
        ano: int.tryParse(_anoController.text.trim()) ?? 2020,
        emailCliente: UserSession.current!.email,
      );

      final carrosList = List<Carro>.of(profile.carros ?? []);

      if (widget.index != null) {
        // Edição: substitui o carro no índice existente
        carrosList[widget.index!] = novoCarro;
      } else {
        // Novo carro: adiciona ao final
        carrosList.add(novoCarro);
      }
      // updateProfile salva no banco, relê os carros e notifica o profileNotifier
      // — a ProfilePage atualiza automaticamente via listener
      await ClientSession.updateProfile(profile.copyWith(carros: carrosList));

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao salvar veículo: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.carro != null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      color: AppColors.greyLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                // Título
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing ? 'Editar Veículo' : 'Adicionar Veículo',
                      style: AppTextStyles.headlineMedium.copyWith(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.grey),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.greyLight.withValues(alpha: 0.3),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Modelo
                TextFormField(
                  controller: _modeloController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: _inputDecoration('Modelo', Icons.directions_car_rounded),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Informe o modelo' : null,
                ),
                const SizedBox(height: 20),

                // Placa
                TextFormField(
                  controller: _placaController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  // Desabilita edição da placa se for edição (PK no banco)
                  readOnly: isEditing,
                  decoration: _inputDecoration(
                    'Placa',
                    Icons.confirmation_number_rounded,
                    hint: isEditing ? 'Placa não pode ser alterada' : null,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Informe a placa' : null,
                ),
                const SizedBox(height: 20),

                // Ano
                TextFormField(
                  controller: _anoController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration('Ano', Icons.calendar_today),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Informe o ano';
                    final ano = int.tryParse(v.trim());
                    if (ano == null || ano < 1900 || ano > DateTime.now().year + 1) {
                      return 'Ano inválido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // Cor
                TextFormField(
                  controller: _corController,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.words,
                  decoration: _inputDecoration('Cor', Icons.color_lens),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Informe a cor' : null,
                  onFieldSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 48),

                // Botão salvar
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Salvar Veículo',
                            style: AppTextStyles.button.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.primary),
      filled: true,
      fillColor: AppColors.greyLight.withValues(alpha: 0.2),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      floatingLabelStyle: const TextStyle(color: AppColors.primary),
    );
  }
}