import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/shared/models/cartao.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';

class PagamentosPage extends StatefulWidget {
  const PagamentosPage({super.key});

  @override
  State<PagamentosPage> createState() => _PagamentosPageState();
}

class _PagamentosPageState extends State<PagamentosPage> {
  List<Cartao> _listaCartoes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _carregarCartoes();
  }

  // ─── Banco ───────────────────────────────────────────────────────────────

  String get _emailCliente => UserSession.current!.email;

  Future<void> _carregarCartoes() async {
    setState(() => _isLoading = true);

    final rows = await database.db.rawQuery(
      "SELECT * FROM cartao WHERE emailCliente = ?",
      [_emailCliente],
    );

    if (!mounted) return;
    setState(() {
      _listaCartoes = rows.map((r) => Cartao.fromMap(r)).toList();
      _isLoading = false;
    });
  }

  Future<void> _adicionarCartao(String bandeira, String numeroFinal) async {
    await database.db.rawInsert(
      "INSERT INTO cartao (bandeira, numeroFinal, emailCliente) VALUES (?, ?, ?)",
      [bandeira.trim(), numeroFinal.trim(), _emailCliente],
    );
    await _carregarCartoes();
  }

  Future<void> _excluirCartao(int id) async {
    await database.db.rawDelete(
      "DELETE FROM cartao WHERE id = ?",
      [id],
    );
    await _carregarCartoes();
  }

  // ─── Modal adicionar ─────────────────────────────────────────────────────

  void _abrirModalAdicionar() {
    final bandeiraController = TextEditingController();
    final numeroController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Novo Cartão', style: AppTextStyles.headlineSmall),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: bandeiraController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Bandeira (Visa, Mastercard...)',
                    prefixIcon: const Icon(Icons.credit_card, color: AppColors.primary),
                    filled: true,
                    fillColor: AppColors.greyLight.withValues(alpha: 0.2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    floatingLabelStyle: const TextStyle(color: AppColors.primary),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Informe a bandeira' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: numeroController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  maxLength: 4,
                  decoration: InputDecoration(
                    labelText: 'Últimos 4 dígitos',
                    prefixIcon: const Icon(Icons.pin, color: AppColors.primary),
                    filled: true,
                    fillColor: AppColors.greyLight.withValues(alpha: 0.2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    floatingLabelStyle: const TextStyle(color: AppColors.primary),
                    counterText: '',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Informe o número';
                    if (v.trim().length != 4) return 'Digite exatamente 4 dígitos';
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(context);
                await _adicionarCartao(
                  bandeiraController.text,
                  numeroController.text,
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );
  }

  // ─── Confirmar exclusão ──────────────────────────────────────────────────

  Future<void> _confirmarExclusao(Cartao cartao) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Remover cartão', style: AppTextStyles.headlineSmall),
        content: Text(
          'Deseja remover o cartão ${cartao.bandeira} •••• ${cartao.numeroFinal}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (confirmar == true && cartao.id != null) {
      await _excluirCartao(cartao.id!);
    }
  }

  // ─── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          color: AppColors.white,
          icon: const Icon(Icons.arrow_back, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Pagamento',
          style: AppTextStyles.headlineMedium.copyWith(color: AppColors.white),
        ),
        centerTitle: true,
        backgroundColor: AppColors.darkPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Cabeçalho
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    color: AppColors.darkPrimary,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                  child: Text(
                    '${_listaCartoes.length} cartão(s) cadastrado(s)',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ),

                // Lista
                Expanded(
                  child: _listaCartoes.isEmpty
                      ? _EmptyState(onAdd: _abrirModalAdicionar)
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          itemCount: _listaCartoes.length,
                          itemBuilder: (context, index) {
                            final cartao = _listaCartoes[index];
                            return _PaymentCard(
                              cartao: cartao,
                              onDelete: () => _confirmarExclusao(cartao),
                            );
                          },
                        ),
                ),

                // Botão adicionar
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: _abrirModalAdicionar,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Adicionar forma de pagamento'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ─── Empty state ─────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.credit_card_off_rounded, size: 56, color: AppColors.primary),
          ),
          const SizedBox(height: 20),
          Text('Nenhum cartão cadastrado', style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Adicione um cartão para facilitar seus pagamentos.',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─── Card de cartão ───────────────────────────────────────────────────────────

class _PaymentCard extends StatelessWidget {
  final Cartao cartao;
  final VoidCallback onDelete;

  const _PaymentCard({required this.cartao, required this.onDelete});

  Widget _bandeiraIcon(String bandeira) {
    switch (bandeira.toLowerCase()) {
      case 'visa':
        return Image.asset('assets/images/Visa.png', width: 48);
      case 'mastercard':
        return Image.asset('assets/images/Mastercard.png', width: 48);
      default:
        return const Icon(Icons.credit_card_rounded, size: 40, color: AppColors.primary);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _bandeiraIcon(cartao.bandeira),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cartao.bandeira.toUpperCase(),
                  style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '•••• •••• •••• ${cartao.numeroFinal}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.grey,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
            tooltip: 'Remover cartão',
          ),
        ],
      ),
    );
  }
}