import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/flavor_config.dart';
import 'core/constants/colors/app_colors.dart';
import 'package:estacionaai/features/auth/presentation/pages/login_page_business.dart';
import 'package:estacionaai/features/auth/presentation/pages/login_page_client.dart';
import 'package:estacionaai/features/auth/application/business_session.dart';
import 'package:estacionaai/features/client/application/client_session.dart';
import 'package:estacionaai/shared/presentation/widgets/bottom_nav_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

final mapsApiKey = dotenv.env['API_KEY'];

late StateProvider<FlavorConfig> flavorConfigProvider;

void mainCommon(FlavorConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();

  print("Flutter iniciado");

  flavorConfigProvider = StateProvider((ref) => config);

  await dotenv.load(fileName: ".env");

  print("Inicializando Firebase");

  await Firebase.initializeApp();

  print("Inicializando app");

  await inicializarApp();

  // Carrega sessões persistidas (se houver)
  await BusinessSession.load();
  await ClientSession.load();

  print("Rodando app");

  runApp(
    ProviderScope(
      child: MyApp(),
    ),
  );
}

class UnauthorizedPage extends StatefulWidget {
  const UnauthorizedPage({Key? key}) : super(key: key);

  @override
  State<UnauthorizedPage> createState() => _UnauthorizedPageState();
}

class _UnauthorizedPageState extends State<UnauthorizedPage> {
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_shown) {
      _shown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Acesso não autorizado'),
            content: const Text('Você não tem autorização para acessar a área de proprietário.'),
            actions: [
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Área do Funcionário'),
      ),
      body: Center(
        child: Text(
          'Você não tem autorização para acessar esta área.',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(flavorConfigProvider);

    Widget home;
    

    if (config.flavor == AppFlavor.business) {
      if (BusinessSession.isLoggedIn && BusinessSession.profileNotifier.value != null) {
        final profile = BusinessSession.profileNotifier.value!;
        // Mostrar as páginas de 'owner' tanto para Proprietário quanto para Funcionário
        // (permissões internas irão restringir ações como criar estacionamentos/funcionários)
        final isOwner = BusinessSession.tipoAcesso(profile) == BusinessSession.proprietario ||
          BusinessSession.tipoAcesso(profile) == BusinessSession.funcionario;
        home = BottomNavBar(isOwner: isOwner);
      } else {
        home = const LoginPageBusiness();
      }
    } else {
      // Cliente (default)
      if (ClientSession.isLoggedIn && ClientSession.profileNotifier.value != null) {
        home = BottomNavBar(isOwner: false);
      } else {
        home = const LoginPageClient();
      }
    }

    return MaterialApp(
      title: config.appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
      ),
      home: home,
    );
  }
}
