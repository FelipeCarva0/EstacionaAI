import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/client/application/client_session.dart';
import 'package:estacionaai/features/client/presentation/widgets/home_page_reservation.dart';
import 'package:estacionaai/features/client/presentation/widgets/map.dart';
import 'package:estacionaai/shared/data/repositories/estacionamento_repository.dart';
import 'package:estacionaai/shared/models/cliente.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';
import 'package:latlong2/latlong.dart' as latlng;

class ClientHomePage extends StatefulWidget {
  const ClientHomePage({super.key});

  @override
  State<ClientHomePage> createState() => _ClientHomePageState();
}

class _ClientHomePageState extends State<ClientHomePage> {
  latlng.LatLng? currentPosition;

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  List<Estacionamento> estacionamentos = [];
  bool _carregandoEstacionamentos = true;
  String? _erroEstacionamentos;

  @override
  void initState() {
    super.initState();
    ClientSession.load();
    _loadEstacionamentos();
  }

  Future<void> _loadEstacionamentos() async {
    try {
      setState(() {
        _carregandoEstacionamentos = true;
        _erroEstacionamentos = null;
      });

      final listaDb = await EstacionamentoRepository.instance.loadAllFromSqlite();

      setState(() {
        if (listaDb.isNotEmpty) {
          estacionamentos = listaDb;
        } else {
          estacionamentos = [];
        }
        _carregandoEstacionamentos = false;
      });
    } catch (e) {
      setState(() {
        _erroEstacionamentos = e.toString();
        _carregandoEstacionamentos = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: MapScreen(
              estacionamentos: estacionamentos,
              onLocationChanged: (pos) {
                setState(() {
                  currentPosition = pos;
                });
              },
            ),
          ),

          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: ValueListenableBuilder<Cliente?>(
              valueListenable: ClientSession.profileNotifier,
              builder: (context, profile, _) {
                if (profile == null) {
                  return const SizedBox.shrink();
                }

                return Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.black.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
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
                        Text(
                          'Olá, ${profile.nome}',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: AppColors.darkPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: 0.35,
            minChildSize: 0.25,
            maxChildSize: 0.9,
            snap: true,
            snapSizes: const [0.3, 0.6, 0.9],
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black.withValues(alpha: 0.12),
                      blurRadius: 20,
                      spreadRadius: 0,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragUpdate: (details) {
                        final newSize =
                            (_sheetController.size -
                                    details.primaryDelta! /
                                        MediaQuery.of(context).size.height)
                                .clamp(0.25, 0.9);

                        _sheetController.jumpTo(newSize);
                      },
                      child: Center(
                        child: Container(
                          width: 48,
                          height: 5,
                          margin: const EdgeInsets.only(top: 12, bottom: 8),
                          decoration: BoxDecoration(
                            color: AppColors.greyLight.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    Expanded(
                      child: _buildListaEstacionamentos(scrollController),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildListaEstacionamentos(ScrollController scrollController) {
    if (_carregandoEstacionamentos) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(
                strokeWidth: 4,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                backgroundColor: Colors.transparent,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Buscando estacionamentos...',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (_erroEstacionamentos != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                'Falha ao carregar dados',
                style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.darkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _erroEstacionamentos!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.grey,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                onPressed: _loadEstacionamentos,
                icon: const Icon(Icons.refresh_rounded, size: 20),
                label: Text(
                  'Tentar Novamente',
                  style: AppTextStyles.button,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (estacionamentos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.local_parking_rounded,
                color: AppColors.greyLight,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                'Nenhum estacionamento encontrado',
                style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.darkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Não há vagas ou estacionamentos cadastrados no banco de dados local.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.grey,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      controller: scrollController,
      physics: const BouncingScrollPhysics(),
      itemCount: estacionamentos.length,
      separatorBuilder: (_, __) => Divider(
        height: 1,
        thickness: 1,
        color: AppColors.greyLight,
      ),
      itemBuilder: (context, index) {
        final estacionamento = estacionamentos[index];

        return HomePageReservation(
          estacionamento: estacionamento,
          currentPosition: currentPosition,
        );
      },
    );
  }
}