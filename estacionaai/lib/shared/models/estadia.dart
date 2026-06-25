import 'package:estacionaai/shared/data/database/db.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';

extension NullableIntIsNotEmpty on int? {
  bool get isNotEmpty => this != null;
}

class Estadia {
  String id;
  String placaCarro;
  int? idVaga;
  int? idEstacionamento;
  double valor;
  String? formaPagamento;
  DateTime horarioEntrada;
  DateTime? horarioSaida;
  DateTime dataEntrada;
  DateTime? dataSaida;
  bool clienteCadastrado;

  Estadia({
    required this.id,
    required this.placaCarro,
    this.idVaga,
    this.idEstacionamento,
    this.valor = 0.0,
    this.formaPagamento,
    required this.horarioEntrada,
    this.horarioSaida,
    required this.dataEntrada,
    this.dataSaida,
    required this.clienteCadastrado,
  });

  // ──────────────────────────────────────────
  // copyWith
  // ──────────────────────────────────────────

  Estadia copyWith({
    String? id,
    String? placaCarro,
    int? idVaga,
    int? idEstacionamento,
    double? valor,
    String? formaPagamento,
    DateTime? horarioEntrada,
    DateTime? horarioSaida,
    DateTime? dataEntrada,
    DateTime? dataSaida,
    bool? clienteCadastrado,
  }) {
    return Estadia(
      id: id ?? this.id,
      placaCarro: placaCarro ?? this.placaCarro,
      idVaga: idVaga ?? this.idVaga,
      idEstacionamento: idEstacionamento ?? this.idEstacionamento,
      valor: valor ?? this.valor,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      horarioEntrada: horarioEntrada ?? this.horarioEntrada,
      horarioSaida: horarioSaida ?? this.horarioSaida,
      dataEntrada: dataEntrada ?? this.dataEntrada,
      dataSaida: dataSaida ?? this.dataSaida,
      clienteCadastrado: clienteCadastrado ?? this.clienteCadastrado,
    );
  }

  // ──────────────────────────────────────────
  // Serialização
  // ──────────────────────────────────────────

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'placaCarro': placaCarro,
      'idVaga': idVaga,           // ✅
      'idEstacionamento': idEstacionamento,
      'valor': valor,
      'formaPagamento': formaPagamento,
      'horarioEntrada': _formatTime(horarioEntrada),
      'horarioSaida': horarioSaida != null ? _formatTime(horarioSaida!) : null,
      'dataEntrada': _formatDate(dataEntrada),
      'dataSaida': dataSaida != null ? _formatDate(dataSaida!) : null,
      'clienteCadastrado': clienteCadastrado,
    };
  }

  /// Lê um documento do Firebase (campos separados: data + hora).
  factory Estadia.fromJson(Map<String, dynamic> json) {
    final dataEntrada = json['dataEntrada'] as String? ?? '';
    final horarioEntrada = json['horarioEntrada'] as String? ?? '00:00';
    final dataSaida = json['dataSaida'] as String?;
    final horarioSaida = json['horarioSaida'] as String?;

    return Estadia(
      id: json['id'] as String? ?? '',
      placaCarro: json['placaCarro'] as String? ?? '',
      idVaga: json['idVaga'] as int?,   // ✅
      idEstacionamento: json['idEstacionamento'] is int
          ? json['idEstacionamento'] as int
          : (json['idEstacionamento'] != null
              ? int.tryParse(json['idEstacionamento'].toString())
              : null),
      valor: (json['valor'] as num?)?.toDouble() ?? 0.0,
      formaPagamento: json['formaPagamento'] as String?,
      // ✅ combina data + hora separados, como estão no Firebase/SQLite
      horarioEntrada: _parseDateTime(dataEntrada, horarioEntrada),
      horarioSaida: (dataSaida != null && horarioSaida != null)
          ? _parseDateTime(dataSaida, horarioSaida)
          : null,
      dataEntrada: DateTime.parse(dataEntrada),
      dataSaida: dataSaida != null ? DateTime.tryParse(dataSaida) : null,
      clienteCadastrado: json['clienteCadastrado'] == true ||
          json['clienteCadastrado'] == 1,
    );
  }

  // ──────────────────────────────────────────
  // Firebase
  // ──────────────────────────────────────────

  Future<void> inserirFirebase() async {
    await SyncFirebase().insertEstadia(toJson());
  }

  Future<void> atualizarFirebase() async {
    await SyncFirebase().updateEstadia(toJson());
  }

  Future<void> deletarFirebase() async {
    await SyncFirebase().deleteEstadia(id);
  }

  // ──────────────────────────────────────────
  // Buscas (static)
  // ──────────────────────────────────────────

  static Future<List<Estadia>> buscarFuturas(
    BancoSQLite banco,
    String placa,
  ) async {
    // Futuras = estadias que ainda não registraram saída (horarioSaida == NULL)
    final rows = await banco.db.rawQuery(
      '''
      SELECT * FROM estadia
      WHERE placaCarro = ?
        AND horarioSaida IS NULL
      ORDER BY dataEntrada ASC, horarioEntrada ASC
      ''',
      [placa],
    );
    return rows.map(_fromRow).toList();
  }

  static Future<List<Estadia>> buscarPassadas(
    BancoSQLite banco,
    String placa,
  ) async {
    // Passadas = estadias que tiveram saída registrada (horarioSaida != NULL)
    final rows = await banco.db.rawQuery(
      '''
      SELECT * FROM estadia
      WHERE placaCarro = ?
        AND horarioSaida IS NOT NULL
      ORDER BY dataEntrada DESC, horarioEntrada DESC
      ''',
      [placa],
    );
    return rows.map(_fromRow).toList();
  }

  static Future<List<Estadia>> buscarPorPlaca(
    BancoSQLite banco,
    String placa,
  ) async {
    final rows = await banco.db.rawQuery(
      '''
      SELECT * FROM estadia
      WHERE placaCarro = ?
      ORDER BY dataEntrada DESC, horarioEntrada DESC
      ''',
      [placa],
    );
    return rows.map(_fromRow).toList();
  }

  // ──────────────────────────────────────────
  // Operações de instância
  // ──────────────────────────────────────────

  Future<void> inserir(BancoSQLite banco) async {
    try {
      await banco.db.rawInsert(
        '''
        INSERT INTO estadia
          (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento,
           horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          id,
          placaCarro,
          idVaga, // int? — SQLite aceita null direto
          idEstacionamento,
          valor,
          formaPagamento,
          _formatTime(horarioEntrada),
          horarioSaida != null ? _formatTime(horarioSaida!) : null,
          _formatDate(dataEntrada),
          dataSaida != null ? _formatDate(dataSaida!) : null,
          clienteCadastrado ? 1 : 0,
        ],
      );

      await inserirFirebase();
      print('✅ Estadia $id inserida no SQLite e Firebase.');
    } catch (e, st) {
      print('❌ Erro ao inserir estadia $id: $e');
      print(st.toString());
      rethrow;
    }
  }

  Future<void> deletar(BancoSQLite banco) async {
    await banco.db.rawDelete('DELETE FROM estadia WHERE id = ?', [id]);
    await deletarFirebase();
  }

  Future<void> cancelarFatura(BancoSQLite banco) async {
    valor = 0.0;
    formaPagamento = null;
    await banco.db.rawUpdate(
      '''
      UPDATE estadia
      SET valor = ?, formaPagamento = ?
      WHERE id = ?
      ''',
      [valor, formaPagamento, id],
    );
    await atualizarFirebase();
  }

  Future<void> registrarSaida(
    BancoSQLite banco, {
    required DateTime saida,
    double? valorFinal,
    String? formaPagamentoFinal,
  }) async {
    horarioSaida = saida;
    dataSaida = saida;
    if (valorFinal != null) valor = valorFinal;
    if (formaPagamentoFinal != null) formaPagamento = formaPagamentoFinal;

    await banco.db.rawUpdate(
      '''
      UPDATE estadia
      SET horarioSaida = ?, dataSaida = ?, valor = ?, formaPagamento = ?
      WHERE id = ?
      ''',
      [_formatTime(saida), _formatDate(saida), valor, formaPagamento, id],
    );
    await atualizarFirebase();
  }

  // ──────────────────────────────────────────
  // Helpers privados
  // ──────────────────────────────────────────

  /// Lê uma linha do SQLite — data e hora são colunas separadas.
  static Estadia _fromRow(Map<String, Object?> row) {
    final dataEntrada = row['dataEntrada'] as String? ?? '';
    final horarioEntrada = row['horarioEntrada'] as String? ?? '00:00';
    final dataSaida = row['dataSaida'] as String?;
    final horarioSaida = row['horarioSaida'] as String?;

    return Estadia(
      id: row['id'] as String,
      placaCarro: row['placaCarro'] as String,
      idVaga: row['idVaga'] as int?,    // ✅
      idEstacionamento: row['idEstacionamento'] as int?,
      valor: (row['valor'] as num?)?.toDouble() ?? 0.0,
      formaPagamento: row['formaPagamento'] as String?,
      horarioEntrada: _parseDateTime(dataEntrada, horarioEntrada),
      horarioSaida: (dataSaida != null && horarioSaida != null)
          ? _parseDateTime(dataSaida, horarioSaida)
          : null,
      dataEntrada: DateTime.parse(dataEntrada),
      dataSaida: dataSaida != null ? DateTime.tryParse(dataSaida) : null,
      clienteCadastrado: (row['clienteCadastrado'] as int? ?? 0) != 0,
    );
  }

  static DateTime _parseDateTime(String date, String time) {
    // Normaliza hora: aceita "HH:mm" ou "HH:mm:ss"
    final t = time.length == 5 ? '$time:00' : time;
    return DateTime.parse('$date $t');
  }

  static String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  static String _formatTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:'
      '${dt.minute.toString().padLeft(2, '0')}';
}