import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/auth/application/business_session.dart';
import 'package:estacionaai/features/client/application/client_session.dart';
import 'package:estacionaai/features/client/presentation/pages/client_home_page.dart';
import 'package:estacionaai/features/client/presentation/pages/profile_page.dart';
import 'package:estacionaai/features/client/presentation/pages/reservations_page.dart';
import 'package:estacionaai/features/owner/presentation/pages/owner_crud_page.dart';
import 'package:estacionaai/features/owner/presentation/pages/owner_monitoring_page.dart';
import 'package:estacionaai/features/owner/presentation/pages/owner_profile_page.dart';
import 'package:estacionaai/features/owner/presentation/pages/owner_employees_page.dart';
import 'package:estacionaai/shared/presentation/widgets/custom_app_bar.dart';
import 'package:estacionaai/shared/data/database/db.dart'; // ← DEBUG
import 'package:estacionaai/shared/Services/camera_page.dart';

// owner tab state is now managed locally by BottomNavBar

// Notifier para permitir que outras partes da aplicação alterem o índice
// do menu inferior do proprietário sem criar dependência cíclica.
final ValueNotifier<int> ownerBottomNavIndexNotifier = ValueNotifier<int>(0);

// Páginas do proprietário serão montadas por instância para permitir
// controle de permissões (proprietário vs funcionário).

class BottomNavBar extends StatefulWidget {
  final bool isOwner;

  // Global key to allow other parts of the app to change the active owner tab
  // without depending on a separate global notifier file.
  static final GlobalKey<_BottomNavBarState> navKey = GlobalKey<_BottomNavBarState>();

  BottomNavBar({Key? key, this.isOwner = false}) : super(key: key ?? navKey);

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  // Estado interno do índice do proprietário.
  int _ownerCurrentIndex = 0;

  int get _currentIndex => _ownerCurrentIndex;

  int _clientCurrentIndex = 0;

  late List<Widget> _ownerPages;

  late final VoidCallback _businessProfileListener;

  // Páginas do cliente montadas após a sessão ser carregada
  late final List<Widget> _clientPages;

  late final VoidCallback _ownerNotifierListener;

  @override
  void initState() {
    super.initState();

    if (widget.isOwner) {
      BusinessSession.load();
      void buildOwnerPages() {
        final profile = BusinessSession.profileNotifier.value;
        final canEdit = profile != null && BusinessSession.tipoAcesso(profile) == BusinessSession.proprietario;
        _ownerPages = [
          const OwnerMonitoringPage(),
          OwnerCrudPage(canEdit: canEdit),
          OwnerEmployeesPage(canEdit: canEdit),
          CameraPage(),
          const OwnerProfilePage(),
        ];
      }

      buildOwnerPages();

      _businessProfileListener = () {
        setState(() => buildOwnerPages());
      };
      BusinessSession.profileNotifier.addListener(_businessProfileListener);
      _ownerNotifierListener = () {
        final newIndex = ownerBottomNavIndexNotifier.value;
        if (newIndex != _ownerCurrentIndex) {
          setState(() => _ownerCurrentIndex = newIndex);
        }
      };
      ownerBottomNavIndexNotifier.addListener(_ownerNotifierListener);
    } else {
      ClientSession.load();

      _clientPages = [
        const ClientHomePage(),
        const ReservationsPage(),
        const ProfilePage(isOwner: false),
      ];
    }
  }

  @override
  void dispose() {
    if (widget.isOwner) {
      ownerBottomNavIndexNotifier.removeListener(_ownerNotifierListener);
      BusinessSession.profileNotifier.removeListener(_businessProfileListener);
    }
    super.dispose();
  }

  // Exposed method to allow other widgets to change the active owner tab.
  void setOwnerIndex(int index) {
    if (index == _ownerCurrentIndex) return;
    setState(() => _ownerCurrentIndex = index);
    ownerBottomNavIndexNotifier.value = index;
  }

  // ════════════════════════════════════════
  // DEBUG — remover antes de ir p/ produção
  /*Future<void> _debugPrintDatabase() async {
    final banco = BancoSQLite();
    await banco.open();
    final db = banco.db;

    const tables = [
      'cliente', 'carro', 'cartao', 'proprietario',
      'estacionamento', 'secao', 'vaga', 'estadia', 'funcionario',
    ];

    final buffer = StringBuffer();

    for (final table in tables) {
      final rows = await db.query(table);
      buffer.writeln('══════════════════════════════');
      buffer.writeln('  TABELA: $table (${rows.length} registros)');
      buffer.writeln('══════════════════════════════');
      if (rows.isEmpty) {
        buffer.writeln('  (vazia)');
      } else {
        for (final row in rows) {
          buffer.writeln('  $row');
        }
      }
      buffer.writeln();
    }

    final resultado = buffer.toString();
    debugPrint(resultado);

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _DebugDatabaseDialog(content: resultado),
    );
  }*/
  // ════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(),
      body: widget.isOwner ? _ownerPages[_ownerCurrentIndex] : _clientPages[_clientCurrentIndex],

      // ════════════════════════════════════════
      // DEBUG — remover antes de ir p/ produção
      /*floatingActionButton: FloatingActionButton.small(
        onPressed: _debugPrintDatabase,
        backgroundColor: Colors.redAccent,
        tooltip: 'Debug: ver banco',
        child: const Icon(Icons.bug_report, color: Colors.white),
      ),*/
      // ════════════════════════════════════════

      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: AppColors.darkPrimary,
        currentIndex: widget.isOwner ? _currentIndex : _clientCurrentIndex,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.grey,

        selectedLabelStyle: AppTextStyles.labelLarge.copyWith(
          color: AppColors.primary,
        ),

        unselectedLabelStyle: AppTextStyles.labelMedium,

        onTap: (index) {
          if (widget.isOwner) {
            setState(() => _ownerCurrentIndex = index);
          } else {
            setState(() => _clientCurrentIndex = index);
          }
        },

        type: BottomNavigationBarType.fixed,

        items: widget.isOwner
            ? const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.monitor_rounded),
                  label: 'Início',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.edit_note_rounded),
                  label: 'Estacionamentos',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.people),
                  label: 'Funcionários',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.center_focus_strong_rounded),
                  label: 'Simulação',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'Perfil',
                ),
              ]
            : const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home),
                  label: 'Início',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.task_alt),
                  label: 'Reservas',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'Perfil',
                ),
              ],
      ),
    );
  }
}

// ════════════════════════════════════════
// DEBUG — remover antes de ir p/ produção
class _DebugDatabaseDialog extends StatelessWidget {
  final String content;

  const _DebugDatabaseDialog({required this.content});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1E1E1E),
      insetPadding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.redAccent,
            child: Row(
              children: [
                const Icon(Icons.bug_report, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'DEBUG — Banco de Dados',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                content,
                style: const TextStyle(
                  color: Color(0xFF80FF80),
                  fontFamily: 'monospace',
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
// ════════════════════════════════════════