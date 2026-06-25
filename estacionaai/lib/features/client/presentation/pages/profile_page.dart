import 'dart:async';
import 'dart:io';

import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/auth/presentation/pages/login_page_client.dart';
import 'package:estacionaai/features/client/application/client_session.dart';
import 'package:estacionaai/features/client/presentation/pages/about_page.dart';
import 'package:estacionaai/features/client/presentation/pages/car_form_page.dart';
import 'package:estacionaai/features/client/presentation/pages/edit_profile_page.dart';
import 'package:estacionaai/features/client/presentation/pages/pagamento.dart';
import 'package:estacionaai/shared/models/carro.dart';
import 'package:estacionaai/shared/models/cliente.dart';
import 'package:estacionaai/shared/presentation/widgets/input_masks.dart';


class ProfilePage extends StatefulWidget {
  final bool isOwner;

  const ProfilePage({super.key, required this.isOwner});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Cliente? _profile;
  bool _isLoadingProfile = true;

  File? _image;
  IconData _selectedIcon = Icons.person_rounded;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    ClientSession.profileNotifier.addListener(_syncProfile);
    _loadProfileData();
  }

  @override
  void dispose() {
    ClientSession.profileNotifier.removeListener(_syncProfile);
    super.dispose();
  }

  void _syncProfile() {
    if (!mounted) return;

    setState(() {
      _profile = ClientSession.profileNotifier.value;
      _isLoadingProfile = false;
    });
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('profile_image');

    File? image;
    IconData? icon;

    if (path != null && File(path).existsSync()) {
      image = File(path);
    } else {
      final iconCode = prefs.getInt('profile_icon');
      if (iconCode != null) {
        icon = IconData(iconCode, fontFamily: 'MaterialIcons');
      }
    }

    await ClientSession.load();

    if (!mounted) return;

    setState(() {
      _image = image;
      if (icon != null) {
        _selectedIcon = icon;
      }
      _profile = ClientSession.profileNotifier.value;
      _isLoadingProfile = false;
    });
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('profile_image', pickedFile.path);
      await prefs.remove('profile_icon');

      if (!mounted) return;

      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  void _chooseIcon() {
    final icons = [
      Icons.person,
      Icons.person_outline,
      Icons.account_circle,
      Icons.face,
      Icons.star,
      Icons.favorite,
      Icons.directions_car,
      Icons.home,
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Escolha um Ícone', style: AppTextStyles.titleLarge),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: icons.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                  ),
                  itemBuilder: (context, index) {
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.remove('profile_image');
                        await prefs.setInt('profile_icon', icons[index].codePoint);

                        if (!context.mounted) return;
                        setState(() {
                          _image = null;
                          _selectedIcon = icons[index];
                        });
                        Navigator.pop(context);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icons[index], size: 32, color: AppColors.primary),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                child: Text('Foto de Perfil', style: AppTextStyles.titleLarge),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
                title: const Text('Escolher da galeria'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.face_rounded, color: AppColors.primary),
                title: const Text('Escolher ícone padrão'),
                onTap: () {
                  Navigator.pop(context);
                  _chooseIcon();
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openLogin() async {
    final loggedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const LoginPageClient(returnOnSuccess: true),
      ),
    );

    if (!mounted || loggedIn != true) return;
    await ClientSession.load(force: true);
  }

  Future<void> _logout() async {
    await ClientSession.logout();

    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.darkPrimary,
        foregroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text(
          'Perfil',
          style: AppTextStyles.headlineMedium.copyWith(color: AppColors.white),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: _isLoadingProfile
          ? const Center(child: CircularProgressIndicator())
          : _profile == null
              ? _LoggedOutView(onLogin: _openLogin)
              : _ProfileContentView(
                  profile: _profile!,
                  isOwner: widget.isOwner,
                  image: _image,
                  selectedIcon: _selectedIcon,
                  onAvatarTap: _showOptions,
                  onLogout: _logout,
                ),
    );
  }
}

class _LoggedOutView extends StatelessWidget {
  final VoidCallback onLogin;

  const _LoggedOutView({required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_person_rounded,
                  size: 48,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Acesse sua conta',
                style: AppTextStyles.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Faça login para ver seu perfil, gerenciar seus veículos e ver o histórico.',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: onLogin,
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Entrar / Cadastrar'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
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
}

class _ProfileContentView extends StatelessWidget {
  final Cliente profile;
  final bool isOwner;
  final File? image;
  final IconData selectedIcon;
  final VoidCallback onAvatarTap;
  final VoidCallback onLogout;

  const _ProfileContentView({
    required this.profile,
    required this.isOwner,
    required this.image,
    required this.selectedIcon,
    required this.onAvatarTap,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ProfileHeader(
            profile: profile,
            image: image,
            selectedIcon: selectedIcon,
            onAvatarTap: onAvatarTap,
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListenableBuilder(
                  listenable: UserSession.current!,
                  builder: (context, _) {
                    return _InfoCard(
                      icon: Icons.phone_rounded,
                      title: 'Telefone / Celular',
                      value: formatPhone(UserSession.current!.telefone),
                      onEdit: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        builder: (_) => EditProfilePage(profile: profile),
                    );
                  },
                      );
                  },
                ),
                const SizedBox(height: 24),
                if (!isOwner) ...[
                  _SectionHeader(
                    title: 'Meus veículos',
                    actionTitle: 'Adicionar',
                    onActionTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        builder: (_) => const CarFormPage(),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _CarList(carros: profile.carros ?? []),
                  const SizedBox(height: 32),
                ],
                Text('Opções', style: AppTextStyles.titleLarge),
                const SizedBox(height: 16),
                _OptionCard(
                  icon: Icons.payment_rounded,
                  title: 'Meios de Pagamento',
                  subtitle: 'Gerencie cartões e pix',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PagamentosPage()),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _OptionCard(
                  icon: Icons.info_outline_rounded,
                  title: 'Sobre o App',
                  subtitle: 'Versão, termos e privacidade',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AboutPage()),
                    );
                  },
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: onLogout,
                    icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                    label: Text(
                      'Sair da conta',
                      style: AppTextStyles.button.copyWith(color: AppColors.error),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final Cliente profile;
  final File? image;
  final IconData selectedIcon;
  final VoidCallback onAvatarTap;

  const _ProfileHeader({
    required this.profile,
    required this.image,
    required this.selectedIcon,
    required this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
      decoration: const BoxDecoration(
        color: AppColors.darkPrimary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              GestureDetector(
                onTap: onAvatarTap,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 4),
                  ),
                  child: ClipOval(
                    child: image != null
                        ? Image.file(image!, fit: BoxFit.cover)
                        : Icon(selectedIcon, size: 60, color: AppColors.white),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: onAvatarTap,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.darkPrimary, width: 3),
                    ),
                    child: const Icon(Icons.camera_alt_rounded, size: 20, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ListenableBuilder(
            listenable: UserSession.current!,
            builder: (context, _) {
              return Text(
                UserSession.current!.nome,
                style: AppTextStyles.displaySmall.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              );
            },
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) => EditProfilePage(profile: profile),
              );
            },
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text('Editar Perfil'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionTitle;
  final VoidCallback onActionTap;

  const _SectionHeader({
    required this.title,
    required this.actionTitle,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppTextStyles.titleLarge),
        TextButton.icon(
          onPressed: onActionTap,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: Text(actionTitle),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onEdit;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final displayValue = value.trim().isEmpty ? 'Não informado' : value;
    final isPlaceholder = value.trim().isEmpty;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppColors.primary, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  displayValue,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isPlaceholder ? AppColors.grey : AppColors.darkPrimary,
                    fontWeight: isPlaceholder ? FontWeight.normal : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_rounded, color: AppColors.primary),
            tooltip: 'Editar $title',
          ),
        ],
      ),
    );
  }
}

class _CarList extends StatelessWidget {
  final List<Carro> carros;

  const _CarList({required this.carros});

  @override
  Widget build(BuildContext context) {
    if (carros.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.greyLight.withValues(alpha: 0.5)),
        ),
        child: Column(
          children: [
            Icon(Icons.no_crash_outlined, size: 48, color: AppColors.greyLight),
            const SizedBox(height: 16),
            Text(
              'Nenhum veículo cadastrado',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: carros.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final carro = carros[index];
        return _CarCard(carro: carro, index: index);
      },
    );
  }
}

class _CarCard extends StatelessWidget {
  final Carro carro;
  final int index;

  const _CarCard({required this.carro, required this.index});

  Future<void> _deleteCar(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          title: Text('Remover veículo', style: AppTextStyles.headlineSmall),
          content: Text('Deseja remover o veículo ${carro.modelo} do seu perfil?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Remover'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !context.mounted) return;

    final profile = ClientSession.profileNotifier.value;
    if (profile == null) return;

    final carrosList = List<Carro>.of(profile.carros ?? const [])..removeAt(index);
    await ClientSession.updateProfile(profile.copyWith(carros: carrosList));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.directions_car_rounded,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  carro.modelo,
                  style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.greyLight.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    carro.placa,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.darkPrimary,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    builder: (_) => CarFormPage(carro: carro, index: index),
                  );
                },
                icon: const Icon(Icons.edit_rounded, color: AppColors.grey),
                tooltip: 'Editar veículo',
              ),
              IconButton(
                onPressed: () => _deleteCar(context),
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                tooltip: 'Remover veículo',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.primary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTextStyles.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.grey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
