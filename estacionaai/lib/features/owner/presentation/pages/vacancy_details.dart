import 'package:flutter/material.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/shared/models/vaga.dart';
import 'package:estacionaai/shared/data/database/db.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';
import 'package:estacionaai/shared/models/carro.dart';
import 'package:estacionaai/shared/models/cliente.dart';
import 'dart:async';

class VacancyDetailsPage extends StatefulWidget {
  final Vaga vaga;
  const VacancyDetailsPage({super.key, required this.vaga});

  @override
  State<VacancyDetailsPage> createState() => _VacancyDetailsPageState();
}

class _VacancyDetailsPageState extends State<VacancyDetailsPage> {
  late Vaga vaga;
  Cliente? cliente;
  Duration tempoDecorrido = Duration.zero;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    vaga = widget.vaga;
    _refreshVagaFromDb();
    calcularTempoDecorrido();
    timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => calcularTempoDecorrido());
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _refreshVagaFromDb() async {
    try {
      final banco = BancoSQLite();
      await banco.open();

      // Tenta local primeiro, depois Firebase
      var rows = await banco.db.rawQuery(
        'SELECT * FROM vaga WHERE id = ?',
        [vaga.idVaga],
      );

      Map<String, dynamic>? row;
      if (rows.isNotEmpty) {
        row = Map<String, dynamic>.from(rows.first);
      } else {
        row = await SyncFirebase().getVaga(vaga.idVaga.toString());
      }

      if (row == null) return;

      // ── RESOLUÇÃO DA PLACA ────────────────────────────────────────────────

      // 1. Campo placaCarro da vaga
      String? placa = (row['placaCarro']?.toString() ?? '').trim();
      placa = placa.isEmpty ? null : placa;

      final idEstadiaAtiva = row['idEstadiaAtiva']?.toString() ?? '';

      // 2. Busca na tabela estadia pelo idEstadiaAtiva
      if ((placa == null || placa.isEmpty) && idEstadiaAtiva.isNotEmpty) {
        try {
          var estadiaRows = await banco.db.rawQuery(
            'SELECT placaCarro FROM estadia WHERE id = ?',
            [idEstadiaAtiva],
          );
          if (estadiaRows.isEmpty) {
            final fb = await SyncFirebase().getEstadia(idEstadiaAtiva);
            if (fb != null) estadiaRows = [fb];
          }
          if (estadiaRows.isNotEmpty) {
            final p =
                estadiaRows.first['placaCarro']?.toString().trim() ?? '';
            if (p.isNotEmpty) placa = p;
          }
        } catch (_) {}
      }

      // 3. Extrai direto do idEstadiaAtiva (formato PLACA_TIMESTAMP)
      if ((placa == null || placa.isEmpty) && idEstadiaAtiva.isNotEmpty) {
        final underscoreIndex = idEstadiaAtiva.indexOf('_');
        if (underscoreIndex > 0) {
          placa =
              idEstadiaAtiva.substring(0, underscoreIndex).trim().toUpperCase();
        }
      }

      // ── BUSCA DO CARRO ────────────────────────────────────────────────────

      Carro? carroObj;
      if (placa != null && placa.isNotEmpty) {
        final variantes = {
          placa,
          placa.toUpperCase(),
          placa.replaceAll(RegExp(r'[-\s]'), '').toUpperCase(),
        };
        for (final p in variantes) {
          final carroRows = await banco.db.rawQuery(
            'SELECT * FROM carro WHERE placa = ?',
            [p],
          );
          if (carroRows.isNotEmpty) {
            final c = carroRows.first;
            carroObj = Carro(
              placa: c['placa']?.toString() ?? p,
              modelo: c['modelo']?.toString() ?? '',
              cor: c['cor']?.toString() ?? '',
              ano: int.tryParse(c['ano']?.toString() ?? '') ?? 2020,
              emailCliente: c['emailCliente']?.toString() ?? '',
            );
            break;
          }
        }
        // Não achou no banco local mas tem placa — cria objeto só com a placa
        carroObj ??= Carro(
          placa: placa.toUpperCase(),
          modelo: '',
          cor: '',
          ano: 0,
          emailCliente: '',
        );
      }

      // ── BUSCA DO CLIENTE ──────────────────────────────────────────────────

      Cliente? clienteObj;
      final emailCliente = carroObj?.emailCliente ?? '';
      final donoRaw = row['donoCarro']?.toString() ?? '';
      final emailBusca = emailCliente.isNotEmpty
          ? emailCliente
          : donoRaw.contains('@')
              ? donoRaw
              : '';

      if (emailBusca.isNotEmpty) {
        final clienteRows = await banco.db.rawQuery(
          'SELECT * FROM cliente WHERE email = ?',
          [emailBusca],
        );
        if (clienteRows.isNotEmpty) {
          final cm = clienteRows.first;
          clienteObj = Cliente(
            nome: cm['nome']?.toString() ?? '',
            email: cm['email']?.toString() ?? '',
            senha: cm['senha']?.toString() ?? '',
            telefone: cm['telefone']?.toString() ?? '',
            dataNascimento:
                DateTime.tryParse(cm['dataNascimento']?.toString() ?? '') ??
                    DateTime(2000),
            ehPreferencial: (cm['ehPreferencial'] as int? ?? 0) == 1,
            tipoPreferencial: cm['tipoPreferencial']?.toString() ?? '',
          );
        }
      }

      if (!mounted) return;
      setState(() {
        vaga = Vaga(
          idVaga: (row!['id'] as int?) ?? vaga.idVaga,
          vagaOcupada: (row['vagaOcupada'] as int? ?? 0) == 1,
          carro: carroObj,
          codigoVaga: row['codigoVaga']?.toString() ?? vaga.codigoVaga,
          data: row['data']?.toString() ?? vaga.data,
          inicio: row['inicio']?.toString() ?? vaga.inicio,
          donoCarro: row['donoCarro']?.toString() ?? vaga.donoCarro,
          idEstadiaAtiva:
              row['idEstadiaAtiva']?.toString() ?? vaga.idEstadiaAtiva,
          vagaPreferencial: (row['vagaPreferencial'] as int? ?? 0) == 1,
          temCadastro: (row['temCadastro'] as int? ?? 0) == 1,
          valorHora:
              (row['valorHora'] as num?)?.toDouble() ?? vaga.valorHora,
          idSecao: (row['idSecao'] as int?) ?? vaga.idSecao,
        );
        cliente = clienteObj;
        calcularTempoDecorrido();
      });
    } catch (_) {}
  }

  void calcularTempoDecorrido() {
    if (!vaga.vagaOcupada || vaga.data.isEmpty || vaga.inicio.isEmpty) {
      tempoDecorrido = Duration.zero;
      return;
    }
    try {
      DateTime inicioDateTime;

      if (vaga.data.contains('-')) {
        // formato yyyy-MM-dd
        final partes = vaga.data.split('-');
        final partesHora = vaga.inicio.split(':');
        inicioDateTime = DateTime(
          int.parse(partes[0]),
          int.parse(partes[1]),
          int.parse(partes[2]),
          int.parse(partesHora[0]),
          int.parse(partesHora[1]),
        );
      } else {
        // formato dd/MM/yyyy
        final partes = vaga.data.split('/');
        final partesHora = vaga.inicio.split(':');
        inicioDateTime = DateTime(
          int.parse(partes[2]),
          int.parse(partes[1]),
          int.parse(partes[0]),
          int.parse(partesHora[0]),
          int.parse(partesHora[1]),
        );
      }

      final diff = DateTime.now().difference(inicioDateTime);
      tempoDecorrido = diff.isNegative ? Duration.zero : diff;
    } catch (_) {
      tempoDecorrido = Duration.zero;
    }
  }

  String formatarDuracao(Duration d) {
    if (d == Duration.zero) return '0h 0min';
    final horas = d.inHours;
    final minutos = d.inMinutes.remainder(60);
    return '${horas}h ${minutos}min';
  }

  double calcularValor() {
    if (tempoDecorrido == Duration.zero) return 0;
    final horas = tempoDecorrido.inHours;
    final minutos = tempoDecorrido.inMinutes.remainder(60);
    double valorTotal = horas * vaga.valorHora;
    if (minutos > 0) valorTotal += vaga.valorHora;
    return valorTotal;
  }

  @override
  Widget build(BuildContext context) {
    final isAtivo = vaga.vagaOcupada;
    final statusText =
        isAtivo ? 'Estacionamento ativo' : 'Estacionamento não ativo';
    final statusColor = isAtivo ? AppColors.success : AppColors.error;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes da vaga'),
        centerTitle: true,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: statusColor.withValues(alpha: 0.24),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isAtivo ? Icons.check_circle : Icons.cancel,
                    color: statusColor,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    statusText,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.directions_car,
              size: 100,
              color: AppColors.darkPrimary,
            ),
            const SizedBox(height: 16),
            Text(
              vaga.carro?.placa.isNotEmpty == true
                  ? vaga.carro!.placa
                  : 'Sem placa',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              vaga.carro?.modelo.isNotEmpty == true
                  ? vaga.carro!.modelo
                  : '',
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            if (cliente != null) ...[
              Text(
                cliente!.nome,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                cliente!.telefone,
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
            ] else ...[
              Text(
                vaga.temCadastro
                    ? 'Cliente cadastrado'
                    : 'Cliente não cadastrado',
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
            ],
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  vaga.donoCarro,
                  style: const TextStyle(fontSize: 18, color: Colors.black),
                ),
                vaga.temCadastro
                    ? const Icon(Icons.person, color: Colors.green)
                    : const Icon(Icons.person_off, color: Colors.red),
                const SizedBox(width: 20),
                Text(
                  'Vaga ${vaga.codigoVaga}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: vaga.vagaPreferencial ? Colors.blue : Colors.green,
                  ),
                ),
                if (vaga.vagaPreferencial)
                  const Icon(Icons.accessible, color: Colors.blue),
              ],
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Column(
                  children: [
                    const Icon(Icons.calendar_today, color: Colors.grey),
                    const Text('Data'),
                    Text(vaga.data.isNotEmpty ? vaga.data : '—'),
                  ],
                ),
                const SizedBox(width: 30),
                Column(
                  children: [
                    const Icon(Icons.access_time, color: Colors.grey),
                    const Text('Início'),
                    Text(vaga.inicio.isNotEmpty ? vaga.inicio : '—'),
                  ],
                ),
                const SizedBox(width: 30),
                Column(
                  children: [
                    const Icon(Icons.hourglass_bottom, color: Colors.orange),
                    const Text('Decorrido'),
                    Text(formatarDuracao(tempoDecorrido)),
                  ],
                ),
                const SizedBox(width: 30),
                Column(
                  children: [
                    const Icon(Icons.attach_money, color: Colors.green),
                    const Text('Valor'),
                    Text('R\$ ${calcularValor().toStringAsFixed(2)}'),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}