import 'package:camera/camera.dart';
import 'package:estacionaai/core/constants/colors/app_colors.dart';
import 'package:estacionaai/core/constants/text_styles/app_text_styles.dart';
import 'package:estacionaai/features/auth/session/funcionario_session.dart';
import 'package:estacionaai/features/auth/session/proprietario.session.dart';
import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:estacionaai/shared/data/database/db.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';
import 'package:estacionaai/shared/models/estadia.dart';
import 'package:estacionaai/features/owner/presentation/state/owner_estacionamentos_store.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';
import 'package:estacionaai/shared/models/secao.dart';
import 'package:estacionaai/shared/models/carro.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  final TextRecognizer _textRecognizer = TextRecognizer();
  List<CameraDescription> _cameras = const [];
  int _activeCameraIndex = 0;
  bool _isLoading = true;
  bool _isScanning = false;
  String? _errorMessage;
  String _recognizedText = '';
  late final AnimationController _scanAnimationController;

  bool get _isCameraReady =>
      !_isLoading &&
      _errorMessage == null &&
      _controller != null &&
      _controller!.value.isInitialized;

  // ─── Retorna o idEstacionamento da sessão atual ───────────────────────────
  // • FuncionarioSession  → idEstacionamento direto (int)
  // • ProprietarioSession → primeiro da lista (usa o primeiro estacionamento
  //   cadastrado; ajuste aqui caso queira um seletor multi-estacionamento)
  // • Retorna null se não houver sessão válida
  int? get _sessionEstacionamentoId {
    final session = UserSession.current;
    if (session is FuncionarioSession) {
      return session.idEstacionamento;
    }
    if (session is ProprietarioSession) {
      final lista = session.idEstacionamento;
      if (lista != null && lista.isNotEmpty) return lista.first;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _scanAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _initCamera();
  }

  Future<void> _initCamera([int cameraIndex = 0]) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw Exception('Nenhuma câmera encontrada.');

      final selectedIndex = cameraIndex.clamp(0, cameras.length - 1);
      final nextController = CameraController(
        cameras[selectedIndex],
        ResolutionPreset.high,
        enableAudio: false,
      );

      await nextController.initialize();
      if (!mounted) {
        await nextController.dispose();
        return;
      }

      final previousController = _controller;
      setState(() {
        _cameras = cameras;
        _activeCameraIndex = selectedIndex;
        _controller = nextController;
        _isLoading = false;
      });
      await previousController?.dispose();
    } catch (e) {
      await _controller?.dispose();
      _controller = null;
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Não foi possível iniciar a câmera.';
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isLoading) return;
    final nextIndex = (_activeCameraIndex + 1) % _cameras.length;
    await _initCamera(nextIndex);
  }

  List<String> _extractPlates(String text) {
    final patterns = [
      RegExp(r'(?<![A-Z0-9])[A-Z]{3}\d{4}(?![A-Z0-9])'),
      RegExp(r'(?<![A-Z0-9])[A-Z]{3}\d[A-HJ-NP-Z]\d{2}(?![A-Z0-9])'),
    ];

    final plates = <String>{};
    final cleaned = text.toUpperCase().replaceAll(RegExp(r'[-\s]'), '');

    for (final pattern in patterns) {
      for (final match in pattern.allMatches(cleaned)) {
        plates.add(match.group(0)!);
      }
    }
    return plates.toList();
  }

  Future<void> _scanText() async {
    if (_controller == null || _isScanning) return;

    // ── Valida sessão antes de qualquer coisa ────────────────────────────────
    final idEstacionamento = _sessionEstacionamentoId;
    if (idEstacionamento == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text(
            'Sessão inválida. Faça login novamente.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
          ),
        ),
      );
      return;
    }

    setState(() => _isScanning = true);

    try {
      final picture = await _controller!.takePicture();
      final inputImage = InputImage.fromFilePath(picture.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      debugPrint('=== OCR RAW ===\n${recognizedText.text}\n===============');

      final candidates = _extractPlates(recognizedText.text);
      debugPrint('=== CANDIDATES === $candidates');

      final banco = BancoSQLite();
      final sync = SyncFirebase();
      final plates = <String>[];

      for (final plate in candidates) {
        // 1. Busca no SQLite local
        final localRows = await banco.db.rawQuery(
          'SELECT placa FROM carro WHERE placa = ?',
          [plate],
        );

        if (localRows.isNotEmpty) {
          debugPrint('$plate FOUND no SQLite');
          plates.add(plate);
          continue;
        }

        // 2. Fallback: busca no Firebase
        final firebaseDoc = await sync.getCarro(plate);
        if (firebaseDoc != null) {
          final emailCliente = firebaseDoc['emailCliente']?.toString() ?? '';
          debugPrint('=== EMAIL DO CARRO === "$emailCliente"');

          final clienteExists = await banco.db.rawQuery(
            'SELECT email FROM cliente WHERE email = ?',
            [emailCliente],
          );
          debugPrint(
            '=== CLIENTE LOCAL === ${clienteExists.isEmpty ? "NÃO EXISTE" : "EXISTE"}',
          );

          if (clienteExists.isEmpty) {
            final clienteDoc = await sync.getCliente(emailCliente);
            debugPrint('=== CLIENTE FIREBASE === $clienteDoc');

            if (clienteDoc != null) {
              await banco.db.rawInsert(
                '''INSERT OR IGNORE INTO cliente
                   (email, senha, nome, dataNascimento, ehPreferencial, tipoPreferencial, telefone)
                   VALUES (?, ?, ?, ?, ?, ?, ?)''',
                [
                  clienteDoc['email']?.toString() ?? emailCliente,
                  clienteDoc['senha']?.toString() ?? '',
                  clienteDoc['nome']?.toString() ?? '',
                  clienteDoc['dataNascimento']?.toString() ?? '',
                  clienteDoc['ehPreferencial'] == true ? 1 : 0,
                  clienteDoc['tipoPreferencial']?.toString() ?? '',
                  clienteDoc['telefone']?.toString() ?? '',
                ],
              );
              debugPrint('=== CLIENTE INSERIDO LOCALMENTE ===');
            }
          }

          await banco.db.rawInsert(
            '''INSERT OR IGNORE INTO carro (placa, modelo, cor, ano, emailCliente)
               VALUES (?, ?, ?, ?, ?)''',
            [
              firebaseDoc['placa']?.toString() ?? plate,
              firebaseDoc['modelo']?.toString() ?? '',
              firebaseDoc['cor']?.toString() ?? '',
              int.tryParse(firebaseDoc['ano']?.toString() ?? '') ?? 2020,
              emailCliente,
            ],
          );

          plates.add(plate);
        } else {
          debugPrint('$plate NOT FOUND em nenhuma fonte');
        }
      }

      setState(() {
        _recognizedText = plates.isEmpty ? '' : plates.join('\n');
      });

      if (!mounted) return;

      // Uma única placa → reserva automática
      if (plates.length == 1) {
        await _reservarVagaParaPlaca(plates.first, idEstacionamento: idEstacionamento);
        return;
      }

      // Múltiplas placas → monta informações extras e exibe diálogo
      final List<Map<String, String>> plateInfos = [];
      for (final plate in plates) {
        String clienteNome = '';
        String vagaCodigo = '';

        final carroRows = await banco.db.rawQuery(
          'SELECT * FROM carro WHERE placa = ?',
          [plate],
        );
        final emailCliente = carroRows.isNotEmpty
            ? (carroRows.first['emailCliente']?.toString() ?? '')
            : '';

        if (emailCliente.isNotEmpty) {
          final clienteRows = await banco.db.rawQuery(
            'SELECT nome FROM cliente WHERE email = ?',
            [emailCliente],
          );
          if (clienteRows.isNotEmpty) {
            clienteNome = clienteRows.first['nome']?.toString() ?? '';
          }
        }

        // ── Busca vaga ocupada pela placa SOMENTE no estacionamento atual ───
        final vagaRows = await banco.db.rawQuery(
          '''SELECT v.codigoVaga FROM vaga v
             INNER JOIN secao s ON v.idSecao = s.id
             WHERE v.placaCarro = ?
               AND v.vagaOcupada = 1
               AND s.idEstacionamento = ?
             LIMIT 1''',
          [plate, idEstacionamento],
        );
        if (vagaRows.isNotEmpty) {
          vagaCodigo = vagaRows.first['codigoVaga']?.toString() ?? '';
        }

        plateInfos.add({
          'plate': plate,
          'clienteNome': clienteNome,
          'vagaCodigo': vagaCodigo,
        });
      }

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: AppColors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(Icons.directions_car_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('Placas detectadas', style: AppTextStyles.headlineSmall),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OCR leu:',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.grey),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        recognizedText.text.isEmpty
                            ? '(nada)'
                            : recognizedText.text,
                        style: AppTextStyles.bodySmall.copyWith(
                          fontFamily: 'monospace',
                          color: AppColors.darkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                plates.isEmpty
                    ? Text(
                        'Nenhuma placa cadastrada encontrada.',
                        style: AppTextStyles.bodyMedium
                            .copyWith(color: AppColors.grey),
                      )
                    : Column(
                        children: plateInfos
                            .map(
                              (info) {
                                final plate = info['plate'] ?? '';
                                final clienteNome = info['clienteNome'] ?? '';
                                final vagaCodigo = info['vagaCodigo'] ?? '';

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              plate,
                                              style: AppTextStyles.bodyLarge
                                                  .copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.darkPrimary,
                                                letterSpacing: 2,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            if (clienteNome.isNotEmpty)
                                              Text(
                                                clienteNome,
                                                style: AppTextStyles.bodySmall
                                                    .copyWith(
                                                        color: AppColors.grey),
                                              )
                                            else
                                              Text(
                                                'Cliente não cadastrado',
                                                style: AppTextStyles.bodySmall
                                                    .copyWith(
                                                        color: AppColors.grey),
                                              ),
                                            if (vagaCodigo.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                'Vaga: $vagaCodigo',
                                                style: AppTextStyles.bodySmall
                                                    .copyWith(
                                                        color: AppColors
                                                            .darkPrimary),
                                              ),
                                            ]
                                          ],
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () async {
                                          Navigator.pop(context);
                                          // ── Passa o idEstacionamento da sessão ──
                                          await _reservarVagaParaPlaca(
                                            plate,
                                            idEstacionamento: idEstacionamento,
                                          );
                                        },
                                        child: Text(
                                          'Usar',
                                          style: AppTextStyles.button.copyWith(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            )
                            .toList(),
                      ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Fechar',
                style: AppTextStyles.button.copyWith(color: AppColors.grey),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint(e.toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text(
            'Erro ao reconhecer texto',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
          ),
        ),
      );
    } finally {
      setState(() => _isScanning = false);
    }
  }

  /// Reserva a vaga mais próxima disponível dentro do [idEstacionamento]
  /// fornecido pela sessão atual (proprietário ou funcionário).
  Future<void> _reservarVagaParaPlaca(
    String placa, {
    required int idEstacionamento,
  }) async {
    final banco = BancoSQLite();

    // 1. Verifica se a placa está cadastrada
    final carroRows = await banco.db.rawQuery(
      'SELECT * FROM carro WHERE placa = ?',
      [placa],
    );

    if (carroRows.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text(
            'Placa $placa não cadastrada no sistema.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
          ),
        ),
      );
      return;
    }

    // Garante que o cliente dono do carro exista localmente
    try {
      final emailCliente = carroRows.first['emailCliente']?.toString() ?? '';
      if (emailCliente.isNotEmpty) {
        final clienteExists = await banco.db.rawQuery(
          'SELECT email FROM cliente WHERE email = ?',
          [emailCliente],
        );
        if (clienteExists.isEmpty) {
          final clienteDoc = await SyncFirebase().getCliente(emailCliente);
          if (clienteDoc != null) {
            await banco.db.rawInsert(
              '''INSERT OR IGNORE INTO cliente
                 (email, senha, nome, dataNascimento, ehPreferencial, tipoPreferencial, telefone)
                 VALUES (?, ?, ?, ?, ?, ?, ?)''',
              [
                clienteDoc['email']?.toString() ?? emailCliente,
                clienteDoc['senha']?.toString() ?? '',
                clienteDoc['nome']?.toString() ?? '',
                clienteDoc['dataNascimento']?.toString() ?? '',
                clienteDoc['ehPreferencial'] == true ? 1 : 0,
                clienteDoc['tipoPreferencial']?.toString() ?? '',
                clienteDoc['telefone']?.toString() ?? '',
              ],
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Erro garantindo cliente local: $e');
    }

    // ── 2. Busca a primeira vaga LIVRE do estacionamento da sessão ────────────
    //    JOIN com secao garante que só vagas deste estacionamento são retornadas.
    final vagaRows = await banco.db.rawQuery(
      '''SELECT v.* FROM vaga v
         INNER JOIN secao s ON v.idSecao = s.id
         WHERE v.vagaOcupada = 0
           AND s.idEstacionamento = ?
         LIMIT 1''',
      [idEstacionamento],
    );

    if (vagaRows.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.orange,
          content: Text(
            'Nenhuma vaga disponível no estacionamento.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
          ),
        ),
      );
      return;
    }

    final vaga = vagaRows.first;
    final int idVaga = vaga['id'] as int;
    final int? idSecao = vaga['idSecao'] as int?;

    // idEstacionamento já vem do parâmetro, mas confirmamos via secao
    int resolvedIdEstacionamento = idEstacionamento;
    if (idSecao != null) {
      final secaoRows = await banco.db.rawQuery(
        'SELECT idEstacionamento FROM secao WHERE id = ?',
        [idSecao],
      );
      if (secaoRows.isNotEmpty) {
        resolvedIdEstacionamento =
            secaoRows.first['idEstacionamento'] as int? ?? idEstacionamento;
      }
    }

    final String codigoVaga = vaga['codigoVaga'].toString();
    final double valorHora = (vaga['valorHora'] as num?)?.toDouble() ?? 5.0;
    final agora = DateTime.now();
    final String data =
        '${agora.year}-${agora.month.toString().padLeft(2, '0')}-${agora.day.toString().padLeft(2, '0')}';
    final String hora =
        '${agora.hour.toString().padLeft(2, '0')}:${agora.minute.toString().padLeft(2, '0')}';
    final String id = '${placa}_${agora.millisecondsSinceEpoch}';

    await banco.open();

    // 3. Marca a vaga como ocupada no SQLite
    await banco.db.rawUpdate(
      '''UPDATE vaga
         SET vagaOcupada    = 1,
             placaCarro     = ?,
             donoCarro      = ?,
             data           = ?,
             inicio         = ?,
             temCadastro    = 1,
             status         = ?,
             idEstadiaAtiva = ?
         WHERE id = ?''',
      [
        placa,
        carroRows.first['emailCliente'].toString(),
        data,
        hora,
        'ocupada',
        id,
        idVaga,
      ],
    );

    // 3b. Espelha a vaga no Firebase
    await SyncFirebase().setVaga({
      'id': idVaga.toString(),
      'codigoVaga': codigoVaga,
      'vagaOcupada': 1,
      'placaCarro': placa,
      'donoCarro': carroRows.first['emailCliente'].toString(),
      'data': data,
      'inicio': hora,
      'status': 'ocupada',
      'idEstadiaAtiva': id,
      'temCadastro': 1,
    });

    // 4. Cria a estadia com o idEstacionamento correto
    final est = Estadia(
      id: id,
      placaCarro: placa,
      idVaga: idVaga,
      idEstacionamento: resolvedIdEstacionamento,
      valor: valorHora,
      formaPagamento: null,
      horarioEntrada: agora,
      horarioSaida: null,
      dataEntrada: agora,
      dataSaida: null,
      clienteCadastrado: true,
    );

    try {
      await est.inserir(banco);
    } catch (e, st) {
      debugPrint('Erro ao inserir estadia: $e');
      debugPrint(st.toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text(
            'Erro ao criar estadia para $placa.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
          ),
        ),
      );
      return;
    }

    // 5. Atualiza o store local para refletir a mudança imediatamente na UI
    try {
      final store = OwnerEstacionamentosStore.instance;
      final lista = store.estacionamentos.toList();
      bool mudou = false;

      for (var ei = 0; ei < lista.length; ei++) {
        final estac = lista[ei];
        final novoSecoes = <Secao>[];

        for (final sec in estac.secoes) {
          final novasVagas = sec.vagas.map((v) {
            if (v.idVaga == idVaga) {
              final carro = Carro(
                placa: placa,
                modelo: carroRows.first['modelo']?.toString() ?? '',
                cor: carroRows.first['cor']?.toString() ?? '',
                ano: int.tryParse(
                        carroRows.first['ano']?.toString() ?? '') ??
                    0,
                emailCliente:
                    carroRows.first['emailCliente']?.toString() ?? '',
              );

              mudou = true;
              return v.copyWith(
                vagaOcupada: true,
                donoCarro:
                    carroRows.first['emailCliente']?.toString() ?? '',
                idEstadiaAtiva: id,
                carro: carro,
                data: data,
                inicio: hora,
                temCadastro: true,
              );
            }
            return v;
          }).toList();

          novoSecoes.add(Secao(
            sec.idSecao,
            sec.nome,
            sec.qtdVagas,
            sec.vagasOcupadas,
            sec.idEstacionamento,
            vagas: novasVagas,
          ));
        }

        if (mudou) {
          final updatedEst = Estacionamento(
            id: estac.id,
            nome: estac.nome,
            cep: estac.cep,
            longitude: estac.longitude,
            latitude: estac.latitude,
            rua: estac.rua,
            bairro: estac.bairro,
            cidade: estac.cidade,
            numero: estac.numero,
            cnpjProprietario: estac.cnpjProprietario,
            preco: estac.preco,
            nomeDono: estac.nomeDono,
            secoes: novoSecoes,
            logoEstacionamento: estac.logoEstacionamento,
          );

          store.update(ei, updatedEst);
          break;
        }
      }
    } catch (e) {
      debugPrint('Erro atualizando OwnerEstacionamentosStore: $e');
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.green,
        content: Text(
          'Vaga $codigoVaga reservada para $placa!',
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.white),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scanAnimationController.dispose();
    _controller?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.darkPrimary, AppColors.darkSecondary],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildHeroSection(),
              const SizedBox(height: 16),
              _buildScannerCard(),
              const SizedBox(height: 14),
              _buildQuickInfoRow(),
              const SizedBox(height: 14),
              _buildActions(),
              if (_recognizedText.isNotEmpty) ...[
                const SizedBox(height: 20),
                _buildRecognizedTextCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Scanner OCR',
            style: AppTextStyles.displaySmall.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Reconhecimento de textos em tempo real usando câmera e ML Kit.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.greyLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: [_buildScannerContent(), _buildScannerOverlay()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerContent() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) {
      return Center(
        child: Text(
          _errorMessage!,
          style: const TextStyle(color: Colors.white),
        ),
      );
    }
    return CameraPreview(_controller!);
  }

  Widget _buildScannerOverlay() {
    if (!_isCameraReady) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxTop = constraints.maxHeight - 44;
        final lineTop =
            22 + ((maxTop - 22) * _scanAnimationController.value);

        return Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.white.withValues(alpha: 0.7),
                  width: 1.6,
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: lineTop,
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickInfoRow() {
    return Row(
      children: [
        Expanded(
          child: _StatusCard(
            icon: Icons.camera_alt_rounded,
            label: 'Câmeras',
            value: _cameras.isEmpty ? '-' : _cameras.length.toString(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatusCard(
            icon: Icons.memory_rounded,
            label: 'OCR',
            value: _isCameraReady ? 'Ativo' : 'Offline',
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: _isCameraReady ? _scanText : null,
            icon: _isScanning
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.document_scanner),
            label: Text(_isScanning ? 'Lendo...' : 'Escanear'),
          ),
        ),
      ],
    );
  }

  Widget _buildRecognizedTextCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Texto reconhecido', style: AppTextStyles.titleMedium),
          const SizedBox(height: 10),
          Text(_recognizedText, style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatusCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.greyLight,
                ),
              ),
              Text(
                value,
                style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
