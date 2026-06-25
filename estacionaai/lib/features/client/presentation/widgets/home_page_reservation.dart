import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:estacionaai/features/auth/session/cliente_session.dart';
import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/client/application/client_session.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';
import 'package:estacionaai/shared/models/estadia.dart';
import 'package:intl/intl.dart';
import 'package:estacionaai/shared/data/repositories/estacionamento_repository.dart';
import 'package:estacionaai/shared/models/vaga.dart';
import 'package:estacionaai/shared/presentation/widgets/estacionamento_card.dart';
import 'package:estacionaai/features/auth/presentation/pages/login_page_client.dart';
import 'package:latlong2/latlong.dart' as latlng;
import 'package:geolocator/geolocator.dart';

class HomePageReservation extends StatefulWidget {
  final Estacionamento estacionamento;
  final latlng.LatLng? currentPosition;
  final bool confirmacao;

  const HomePageReservation({
    super.key,
    required this.estacionamento,
    this.currentPosition,
    this.confirmacao = false,
  });

  @override
  State<HomePageReservation> createState() => _HomePageReservationState();
}

class _HomePageReservationState extends State<HomePageReservation> {
  bool confirmou = false;

  @override
  void initState() {
    super.initState();
    confirmou = widget.confirmacao;
  }

  Future<void> _handleReserva(int vagasDisponiveis) async {
    if (vagasDisponiveis == 0 && !confirmou) return;

    if (!confirmou) {
      await ClientSession.load();

      if (!ClientSession.isLoggedIn) {
        final loggedIn = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => const LoginPageClient(returnOnSuccess: true),
          ),
        );

        if (!mounted || loggedIn != true) {
          return;
        }
      }

      if (!mounted) {
        return;
      }

      // abre caixa de confirmação e recebe seleção (carro + pagamento)
      final result = await _showConfirmationBox(context);
      if (result != null) {
        final selectedCar = result['car']!;
        final selectedPayment = result['payment']!;

        // cria a estadia no banco local e Firebase
        final agora = DateTime.now();
        final String id = '${selectedCar}_${agora.millisecondsSinceEpoch}';
        final est = Estadia(
          id: id,
          placaCarro: selectedCar,
          idVaga: null,
          idEstacionamento: widget.estacionamento.id,
          valor: widget.estacionamento.preco,
          formaPagamento: selectedPayment.toLowerCase(),
          horarioEntrada: agora,
          horarioSaida: null,
          dataEntrada: agora,
          dataSaida: null,
          clienteCadastrado: true,
        );

        await est.inserir(database);

        // Tenta atribuir uma vaga livre ao criar a estadia e atualizar ambas as entidades
        // Procura a primeira vaga não ocupada nas seções do estacionamento
        Vaga? vagaEscolhida;
        for (var secao in widget.estacionamento.secoes) {
          for (var vaga in secao.vagas) {
            if (!vaga.vagaOcupada && (vaga.idVaga != 0)) {
              vagaEscolhida = vaga;
              break;
            }
          }
          if (vagaEscolhida != null) break;
        }

        if (vagaEscolhida != null) {
          // Atualiza a estadia local com o idVaga
          final updatedEst = est.copyWith(idVaga: vagaEscolhida.idVaga);
          await database.db.rawUpdate(
            'UPDATE estadia SET idVaga = ? WHERE id = ?',
            [vagaEscolhida.idVaga, updatedEst.id],
          );
          await updatedEst.atualizarFirebase();

          // Atualiza a vaga para refletir ocupação
          vagaEscolhida = vagaEscolhida.copyWith(
            vagaOcupada: true,
            status: 'ocupada',
            idEstadiaAtiva: updatedEst.id,
            donoCarro: ClientSession.profileNotifier.value?.nome ?? vagaEscolhida.donoCarro,
            temCadastro: true,
            data: DateFormat('yyyy-MM-dd').format(updatedEst.dataEntrada),
            inicio: DateFormat('HH:mm').format(updatedEst.horarioEntrada),
          );

          await EstacionamentoRepository.instance.updateVaga(vagaEscolhida);
        }

        setState(() {
          confirmou = true;
        });

        for (var secao in widget.estacionamento.secoes) {
          if (secao.vagasOcupadas < secao.qtdVagas) {
            secao.vagasOcupadas++;
            break;
          }
        }
      }
    } else {
      bool? resultado = await _showCancelBox(context);

      if (resultado == true) {
        setState(() {
          confirmou = false;
        });

        for (var secao in widget.estacionamento.secoes) {
          if (secao.vagasOcupadas > 0) {
            secao.vagasOcupadas--;
            break;
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final distanciaKm = calcularDistanciaKm(
      currentPosition: widget.currentPosition,
      lat: widget.estacionamento.latitude,
      lng: widget.estacionamento.longitude,
    );

    int totalVagas = widget.estacionamento.secoes.fold(
      0,
      (sum, secao) => sum + secao.qtdVagas,
    );

    int vagasOcupadas = widget.estacionamento.secoes.fold(
      0,
      (sum, secao) => sum + secao.vagasOcupadas,
    );

    int vagasDisponiveis = totalVagas - vagasOcupadas;

    return GestureDetector(
      onTap: vagasDisponiveis == 0 && !confirmou
          ? null
          : () async {
              await _handleReserva(vagasDisponiveis);
            },

      child: EstacionamentoCard(
        estacionamento: widget.estacionamento,

        trailing: SizedBox(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // STATUS
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 10,
                    color: (vagasDisponiveis != 0) ? Colors.green : Colors.red,
                  ),
                  SizedBox(width: 5),
                  Text(
                    (vagasDisponiveis != 0) ? "Disponível" : "Lotado",
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.black,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 10),

              // BOTÃO
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: confirmou
                      ? AppColors.darkSecondary
                      : AppColors.primary,
                ),
                label: Text(
                  confirmou ? "Reservado" : "Reservar",
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.background,
                  ),
                ),
                onPressed: vagasDisponiveis == 0 && !confirmou
                    ? null
                    : () async {
                        await _handleReserva(vagasDisponiveis);
                      },
              ),
            ],
          ),
        ),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.estacionamento.nome,
              style: AppTextStyles.titleLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),

            SizedBox(height: 5),

            Text(
              distanciaKm != null
                  ? "${distanciaKm.toStringAsFixed(2)} km de você"
                  : "Calculando distância...",
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.black),
            ),

            SizedBox(height: 5),

            Text(
              "$vagasDisponiveis / $totalVagas vagas",
              style: AppTextStyles.bodyMedium,
            ),

            SizedBox(height: 5),

            Text(
              "R\$ ${widget.estacionamento.preco.toStringAsFixed(2)}/h",
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.black),
            ),
          ],
        ),
      ),
    );
  }
}

Future<Map<String, String>?> _showConfirmationBox(BuildContext context) async {
  String? selectedPayment;
  String? selectedCar;

  final List<String> paymentMethods = ['Cartão de Crédito', 'Cartão de Débito', 'Pix', 'Dinheiro'];
  final List<String> cars = [];

  final cliente = UserSession.current! as ClienteSession;

  for (final carro in cliente.carros!) {
    cars.add(carro.placa);
  }

  return await showDialog<Map<String, String>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Text(
          "Confirmar",
          style: AppTextStyles.displaySmall.copyWith(color: AppColors.black),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Deseja confirmar reserva?",
              style: AppTextStyles.bodyLarge.copyWith(color: AppColors.black),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'Método de pagamento',
                labelStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.black),
                border: const OutlineInputBorder(),
              ),
              value: selectedPayment,
              items: paymentMethods
                  .map((method) => DropdownMenuItem(value: method, child: Text(method)))
                  .toList(),
              onChanged: (value) => setState(() => selectedPayment = value),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'Carro',
                labelStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.black),
                border: const OutlineInputBorder(),
              ),
              value: selectedCar,
              items: cars
                  .map((car) => DropdownMenuItem(value: car, child: Text(car)))
                  .toList(),
              onChanged: (value) => setState(() => selectedCar = value),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancelar',
              style: AppTextStyles.titleMedium.copyWith(color: AppColors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: selectedPayment != null && selectedCar != null
                ? () async {
                    Navigator.pop(context, {
                      'car': selectedCar!,
                      'payment': selectedPayment!,
                    });
                  }
                : null,
            child: Text(
              'Ok',
              style: AppTextStyles.titleMedium.copyWith(color: AppColors.background),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<bool?> _showCancelBox(BuildContext context) async {
  return await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.background,

      title: Text(
        "Cancelar Reserva",
        style: AppTextStyles.displaySmall.copyWith(color: AppColors.black),
      ),
      content: Text(
        "Deseja Cancelar a sua reserva?",
        style: AppTextStyles.bodyLarge.copyWith(color: AppColors.black),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'Cancelar',
            style: AppTextStyles.titleMedium.copyWith(color: AppColors.grey),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () {
            Navigator.pop(context, true);
          },
          child: Text(
            'Ok',
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.background,
            ),
          ),
        ),
      ],
    ),
  );
}

double? calcularDistanciaKm({
  required latlng.LatLng? currentPosition,
  required double lat,
  required double lng,
}) {
  if (currentPosition == null) return null;

  return Geolocator.distanceBetween(
        currentPosition.latitude,
        currentPosition.longitude,
        lat,
        lng,
      ) /
      1000;
}