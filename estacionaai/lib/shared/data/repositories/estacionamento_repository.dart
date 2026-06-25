// lib/shared/data/repositories/estacionamento_repository.dart
import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';
import 'package:estacionaai/shared/models/secao.dart';
import 'package:estacionaai/shared/models/vaga.dart';
import 'package:sqflite/sqflite.dart';
import 'package:estacionaai/shared/models/carro.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';


class EstacionamentoRepository {
  static final EstacionamentoRepository instance = EstacionamentoRepository._();
  EstacionamentoRepository._();

  Database get _db => database.db;
  
  // ──────────────────────────────────────────
  // READ
  // ──────────────────────────────────────────

  Future<List<Estacionamento>> loadByCnpj(String cnpj) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM estacionamento WHERE cnpjProprietario = ?',
      [cnpj],
    );

    if (rows.isEmpty) {
      final firebaseRows = await SyncFirebase().getEstacionamentosByCnpj(cnpj);
      final List<Estacionamento> firebaseResult = [];

      for (final row in firebaseRows) {
        firebaseResult.add(await _estacionamentoFromFirebase(row));
      }

      return firebaseResult;
    }

    final List<Estacionamento> result = [];
    for (final row in rows) {
      result.add(await _estacionamentoFromSqlite(row));
    }
    return result;
  }

  Future<List<Estacionamento>> loadByCnpjFromFirebase(String cnpj) async {
    final firebaseRows = await SyncFirebase().getEstacionamentosByCnpj(cnpj);
    final List<Estacionamento> result = [];

    for (final row in firebaseRows) {
      result.add(await _estacionamentoFromFirebase(row));
    }

    return result;
  }

  Future<List<Estacionamento>> loadAllFromSqlite() async {
    final rows = await _db.rawQuery('SELECT * FROM estacionamento ORDER BY id');
    final List<Estacionamento> result = [];

    for (final row in rows) {
      result.add(await _estacionamentoFromSqlite(row));
    }

    return result;
  }

  Future<Estacionamento?> readEstacionamento(int id) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM estacionamento WHERE id = ?',
      [id],
    );

    if (rows.isNotEmpty) {
      return _estacionamentoFromSqlite(rows.first);
    }

    final data = await SyncFirebase().getEstacionamento(id.toString());
    if (data == null) return null;

    return _estacionamentoFromFirebase(data);
  }


  Future<void> _ensureSecoesLocais(List<Secao> secoes, int idEstacionamento) async {
    for (final secao in secoes) {
      if (secao.idSecao == 0) continue;

      final rows = await _db.rawQuery(
        'SELECT id FROM secao WHERE id = ?',
        [secao.idSecao],
      );

      if (rows.isEmpty) {
        await _db.insert(
          'secao',
          {
            'id': secao.idSecao,
            'nome': secao.nome,
            'qtdVagas': secao.qtdVagas,
            'vagasOcupadas': secao.vagasOcupadas,
            'idEstacionamento': idEstacionamento,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      for (final vaga in secao.vagas) {
        if (vaga.idVaga == 0) continue;

        final vagaRows = await _db.rawQuery(
          'SELECT id FROM vaga WHERE id = ?',
          [vaga.idVaga],
        );

        if (vagaRows.isEmpty) {
          await _db.insert(
            'vaga',
            {
              'id': vaga.idVaga,
              'codigoVaga': vaga.codigoVaga,
              'vagaOcupada': vaga.vagaOcupada ? 1 : 0,
              'vagaPreferencial': vaga.vagaPreferencial ? 1 : 0,
              'idSecao': secao.idSecao,
              'status': vaga.status,
              'idEstadiaAtiva': vaga.idEstadiaAtiva,
              'data': vaga.data,
              'inicio': vaga.inicio,
              'donoCarro': vaga.donoCarro,
              'temCadastro': vaga.temCadastro ? 1 : 0,
              'valorHora': vaga.valorHora,
              'placaCarro': _placaCarro(vaga),
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }
    }
  }
  Future<void> ensureLocalEstacionamento(int idEstacionamento) async {
    final rows = await _db.rawQuery(
      'SELECT id FROM estacionamento WHERE id = ?',
      [idEstacionamento],
    );
    if (rows.isNotEmpty) return;

    final remoteData = await SyncFirebase().getEstacionamento(idEstacionamento.toString());
    if (remoteData == null) return;

    final estacionamento = await _estacionamentoFromFirebase(remoteData);
    await _ensureProprietarioLocal(estacionamento.cnpjProprietario);
    await _insertEstacionamentoLocal(estacionamento);
  }

  Future<void> _ensureProprietarioLocal(String cnpjProprietario) async {
    final rows = await _db.rawQuery(
      'SELECT cnpj FROM proprietario WHERE cnpj = ?',
      [cnpjProprietario],
    );
    if (rows.isNotEmpty) return;

    final remoteOwner = await SyncFirebase().getProprietario(cnpjProprietario);
    if (remoteOwner == null) return;

    await _db.insert('proprietario', {
      'cnpj': remoteOwner['cnpj']?.toString() ?? '',
      'nome': remoteOwner['nome']?.toString() ?? '',
      'dataNascimento': remoteOwner['dataNascimento']?.toString() ?? '2000-01-01',
      'email': remoteOwner['email']?.toString() ?? '',
      'telefone': remoteOwner['telefone']?.toString() ?? '',
      'senha': remoteOwner['senha']?.toString() ?? '',
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> _insertEstacionamentoLocal(Estacionamento estacionamento) async {
    await _db.insert(
      'estacionamento',
      {
        'id': estacionamento.id,
        'nome': estacionamento.nome,
        'cep': estacionamento.cep,
        'longitude': estacionamento.longitude,
        'latitude': estacionamento.latitude,
        'rua': estacionamento.rua,
        'bairro': estacionamento.bairro,
        'cidade': estacionamento.cidade,
        'numero': estacionamento.numero,
        'cnpjProprietario': estacionamento.cnpjProprietario,
        'preco': estacionamento.preco,
        'nomeDono': estacionamento.nomeDono,
        'logoEstacionamento': estacionamento.logoEstacionamento,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    for (final secao in estacionamento.secoes) {
      await _db.insert(
        'secao',
        {
          'id': secao.idSecao,
          'nome': secao.nome,
          'qtdVagas': secao.qtdVagas,
          'vagasOcupadas': secao.vagasOcupadas,
          'idEstacionamento': estacionamento.id,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );

      for (final vaga in secao.vagas) {
        await _db.insert(
          'vaga',
          {
            'id': vaga.idVaga,
            'codigoVaga': vaga.codigoVaga,
            'vagaOcupada': vaga.vagaOcupada ? 1 : 0,
            'vagaPreferencial': vaga.vagaPreferencial ? 1 : 0,
            'idSecao': secao.idSecao,
            'data': vaga.data,
            'inicio': vaga.inicio,
            'donoCarro': vaga.donoCarro,
            'temCadastro': vaga.temCadastro ? 1 : 0,
            'valorHora': vaga.valorHora,
            'placaCarro': vaga.carro?.placa,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
  }

  Future<Secao?> readSecao(int id) async {
    final rows = await _db.rawQuery('SELECT * FROM secao WHERE id = ?', [id]);

    if (rows.isNotEmpty) {
      return _secaoFromSqlite(rows.first);
    }

    final data = await SyncFirebase().getSecao(id.toString());
    if (data == null) return null;

    return _secaoFromFirebase(data);
  }

  Future<Vaga?> readVaga(int id) async {
    final rows = await _db.rawQuery(
      '''
      SELECT
        v.*,
        c.modelo       AS carro_modelo,
        c.cor          AS carro_cor,
        c.ano          AS carro_ano,
        c.emailCliente AS carro_email
      FROM vaga v
      LEFT JOIN carro c ON c.placa = v.placaCarro
      WHERE v.id = ?
      ''',
      [id],
    );

    if (rows.isNotEmpty) {
      return _vagaFromSqlite(rows.first);
    }

    final data = await SyncFirebase().getVaga(id.toString());
    if (data == null) return null;

    return _vagaFromFirebase(data);
  }

  Future<List<Secao>> _loadSecoes(int idEstacionamento) async {
    final rows = await _db.rawQuery(
      'SELECT * FROM secao WHERE idEstacionamento = ?',
      [idEstacionamento],
    );

    final List<Secao> result = [];
    for (final row in rows) {
      result.add(await _secaoFromSqlite(row));
    }
    return result;
  }

  Future<List<Vaga>> _loadVagas(int idSecao) async {
    final rows = await _db.rawQuery(
      '''
      SELECT
        v.*,
        c.modelo       AS carro_modelo,
        c.cor          AS carro_cor,
        c.ano          AS carro_ano,
        c.emailCliente AS carro_email
      FROM vaga v
      LEFT JOIN carro c ON c.placa = v.placaCarro
      WHERE v.idSecao = ?
      ORDER BY v.id
      ''',
      [idSecao],
    );

    return rows.map(_vagaFromSqlite).toList();
  }

  Future<Estacionamento> _estacionamentoFromSqlite(
    Map<String, Object?> row,
  ) async {
    final id = _intValue(row['id']);
    final secoes = await _loadSecoes(id);

    return Estacionamento(
      id: id,
      nome: _stringValue(row['nome']),
      cep: _stringValue(row['cep']),
      longitude: _doubleValue(row['longitude']),
      latitude: _doubleValue(row['latitude']),
      rua: _stringValue(row['rua']),
      bairro: _stringValue(row['bairro']),
      cidade: _stringValue(row['cidade']),
      numero: _stringValue(row['numero']),
      cnpjProprietario: _stringValue(row['cnpjProprietario']),
      preco: _doubleValue(row['preco']),
      nomeDono: _stringValue(row['nomeDono']),
      logoEstacionamento: _stringValue(row['logoEstacionamento']),
      secoes: secoes,
    );
  }

  Future<Estacionamento> _estacionamentoFromFirebase(
    Map<String, dynamic> data,
  ) async {
    final id = _intValue(data['id']);
    final secoesData = await SyncFirebase().getSecoesByEstacionamento(id);
    final List<Secao> secoes = [];

    for (final secaoData in secoesData) {
      secoes.add(await _secaoFromFirebase(secaoData));
    }

    return Estacionamento(
      id: id,
      nome: _stringValue(data['nome']),
      cep: _stringValue(data['cep']),
      longitude: _doubleValue(data['longitude']),
      latitude: _doubleValue(data['latitude']),
      rua: _stringValue(data['rua']),
      bairro: _stringValue(data['bairro']),
      cidade: _stringValue(data['cidade']),
      numero: _stringValue(data['numero']),
      cnpjProprietario: _stringValue(data['cnpjProprietario']),
      preco: _doubleValue(data['preco']),
      nomeDono: _stringValue(data['nomeDono']),
      logoEstacionamento: _stringValue(data['logoEstacionamento']),
      secoes: secoes,
    );
  }

  Future<Secao> _secaoFromSqlite(Map<String, Object?> row) async {
    final idSecao = _intValue(row['id']);
    final vagas = await _loadVagas(idSecao);

    return Secao(
      idSecao,
      _stringValue(row['nome']),
      _intValue(row['qtdVagas']),
      _intValue(row['vagasOcupadas']),
      _intValue(row['idEstacionamento']),
      vagas: vagas,
    );
  }

  Future<Secao> _secaoFromFirebase(Map<String, dynamic> data) async {
    final idSecao = _intValue(data['id']);
    final vagasData = await SyncFirebase().getVagasBySecao(idSecao);

    return Secao(
      idSecao,
      _stringValue(data['nome']),
      _intValue(data['qtdVagas']),
      _intValue(data['vagasOcupadas']),
      _intValue(data['idEstacionamento']),
      vagas: vagasData.map(_vagaFromFirebase).toList(),
    );
  }

  Vaga _vagaFromSqlite(Map<String, Object?> row) {
    final placa = _stringValue(row['placaCarro']);
    final carro = placa.isNotEmpty
        ? Carro(
            placa: placa,
            modelo: _stringValue(row['carro_modelo']),
            cor: _stringValue(row['carro_cor']),
            ano: _intValue(row['carro_ano']),
            emailCliente: _stringValue(row['carro_email']),
          )
        : null;

    return Vaga(
      idVaga: _intValue(row['id']),
      codigoVaga: _stringValue(row['codigoVaga']),
      vagaOcupada: _boolValue(row['vagaOcupada']),
      vagaPreferencial: _boolValue(row['vagaPreferencial']),
      data: _stringValue(row['data']),
      inicio: _stringValue(row['inicio']),
      donoCarro: _stringValue(row['donoCarro']),
      temCadastro: _boolValue(row['temCadastro']),
      valorHora: _doubleValue(row['valorHora'], fallback: 5.0),
      idSecao: _intValue(row['idSecao']),
      carro: carro,
    );
  }

  Vaga _vagaFromFirebase(Map<String, dynamic> data) {
    final placa = _stringValue(data['placaCarro']);

    return Vaga(
      idVaga: _intValue(data['id']),
      codigoVaga: _stringValue(data['codigoVaga']),
      vagaOcupada: _boolValue(data['vagaOcupada']),
      vagaPreferencial: _boolValue(data['vagaPreferencial']),
      data: _stringValue(data['data']),
      inicio: _stringValue(data['inicio']),
      donoCarro: _stringValue(data['donoCarro']),
      temCadastro: _boolValue(data['temCadastro']),
      valorHora: _doubleValue(data['valorHora'], fallback: 5.0),
      idSecao: _intValue(data['idSecao']),
      carro: placa.isEmpty
          ? null
          : Carro(
              placa: placa,
              modelo: '',
              cor: '',
              ano: 0,
              emailCliente: '',
            ),
    );
  }

  // ──────────────────────────────────────────
  // CREATE — helpers privados para a transação
  // ──────────────────────────────────────────

  Future<List<Secao>> _insertSecoes(
    Transaction txn,
    List<Secao>? secoes,
    int idEstacionamento,
  ) async {
    final List<Secao> result = [];

    if (secoes == null || secoes.isEmpty) {
      print('Nenhuma seção recebida');
      return result;
    }

    for (final secao in secoes) {
      print('Inserindo seção ${secao.nome}');

      final idSecao = await txn.rawInsert(
        '''
        INSERT INTO secao
        (nome, qtdVagas, vagasOcupadas, idEstacionamento)
        VALUES (?, ?, ?, ?)
        ''',
        [
          secao.nome,
          secao.qtdVagas,
          secao.vagasOcupadas,
          idEstacionamento,
        ],
      );

      print('Seção inserida: $idSecao');

      final vagasComId = await _insertVagas(
        txn,
        secao.vagas,
        idSecao,
      );

      result.add(
        Secao(
          idSecao,
          secao.nome,
          secao.qtdVagas,
          secao.vagasOcupadas,
          idEstacionamento,
          vagas: vagasComId,
        ),
      );
    }

    return result;
  }

  Future<List<Vaga>> _insertVagas(
    Transaction txn,
    List<Vaga> vagas,
    int idSecao,
  ) async {
    final List<Vaga> result = [];
    for (final vaga in vagas) {
      final agora = DateTime.now();
      final data = vaga.data.isNotEmpty
          ? vaga.data
          : agora.toIso8601String().split('T')[0];
      final inicio = vaga.inicio.isNotEmpty
          ? vaga.inicio
          : agora.toIso8601String().split('T')[1].substring(0, 5);

      final idGerado = await txn.rawInsert(
        '''INSERT INTO vaga
         (codigoVaga, vagaOcupada, vagaPreferencial, idSecao,
          data, inicio, donoCarro, temCadastro, valorHora, placaCarro)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          vaga.codigoVaga,
          vaga.vagaOcupada ? 1 : 0,
          vaga.vagaPreferencial ? 1 : 0,
          idSecao,
          data,
          inicio,
          vaga.donoCarro,
          vaga.temCadastro ? 1 : 0,
          vaga.valorHora,
          _placaCarro(vaga),
        ],
      );
      result.add(vaga.copyWith(idVaga: idGerado, idSecao: idSecao));
    }
    return result;
  }

  // ──────────────────────────────────────────
  // INSERT principal
  // ──────────────────────────────────────────

  Future<Estacionamento> insert(Estacionamento e, String cnpj) async {
    print('🔄 Iniciando insert...');
    print('📋 Estacionamento: ${e.nome} | CNPJ: $cnpj');
    print('📋 Seções: ${e.secoes.length}');

    final estacionamento = await _db.transaction((txn) async {
      print('🔄 Dentro da transação...');

      final idEstacionamento = await txn.rawInsert(
        '''INSERT INTO estacionamento
         (nome, longitude, latitude, preco, nomeDono, logoEstacionamento, cnpjProprietario)
         VALUES (?, ?, ?, ?, ?, ?, ?)''',
        [
          e.nome,
          e.longitude,
          e.latitude,
          e.preco,
          e.nomeDono,
          e.logoEstacionamento,
          cnpj,
        ],
      );

      print('✅ Estacionamento inserido com id: $idEstacionamento');

      final secoesComId = await _insertSecoes(txn, e.secoes, idEstacionamento);
      print('✅ Seções inseridas: ${secoesComId.length}');

      return Estacionamento(
        id: idEstacionamento,
        nome: e.nome,
        preco: e.preco,
        nomeDono: e.nomeDono,
        logoEstacionamento: e.logoEstacionamento,
        latitude: e.latitude,
        longitude: e.longitude,
        secoes: secoesComId,
      );
    });

    try {
      await SyncFirebase().insertEstacionamento({
        'id': estacionamento.id,
        'nome': estacionamento.nome,
        'longitude': estacionamento.longitude,
        'latitude': estacionamento.latitude,
        'preco': estacionamento.preco,
        'nomeDono': estacionamento.nomeDono,
        'logoEstacionamento': estacionamento.logoEstacionamento,
        'cnpjProprietario': cnpj,
      });

      for (final secao in estacionamento.secoes) {
        await SyncFirebase().insertSecao({
          'id': secao.idSecao,
          'nome': secao.nome,
          'qtdVagas': secao.qtdVagas,
          'vagasOcupadas': secao.vagasOcupadas,
          'idEstacionamento': estacionamento.id,
        });

        for (final vaga in secao.vagas) {
          final agora = DateTime.now();
          await SyncFirebase().insertVaga({
            'id': vaga.idVaga,
            'codigoVaga': vaga.codigoVaga,
            'vagaOcupada': vaga.vagaOcupada ? 1 : 0,
            'vagaPreferencial': vaga.vagaPreferencial ? 1 : 0,
            'idSecao': secao.idSecao,
            'data': vaga.data.isNotEmpty
                ? vaga.data
                : agora.toIso8601String().split('T')[0],
            'inicio': vaga.inicio.isNotEmpty
                ? vaga.inicio
                : agora.toIso8601String().split('T')[1].substring(0, 5),
            'donoCarro': vaga.donoCarro,
            'temCadastro': vaga.temCadastro ? 1 : 0,
            'valorHora': vaga.valorHora,
          });
        }
      }
    } catch (e) {
      print('⚠️ Firebase não sincronizado: $e');
    }

    return estacionamento;
  }

  // ──────────────────────────────────────────
  // UPDATE
  // ──────────────────────────────────────────

  /// Atualiza dados do estacionamento e faz upsert nas seções/vagas.
 Future<void> update(Estacionamento e) async {
  // 1. Salva tudo no Firebase
  await SyncFirebase().updateEstacionamento(_estacionamentoFirebaseMap(e));

  for (final secao in e.secoes) {
    if (secao.idSecao == 0) {
      await SyncFirebase().insertSecao(_secaoFirebaseMap(secao));
    } else {
      await SyncFirebase().updateSecao(_secaoFirebaseMap(secao));
    }
    for (final vaga in secao.vagas) {
      if (vaga.idVaga == 0) {
        await SyncFirebase().insertVaga(_vagaFirebaseMap(vaga));
      } else {
        await SyncFirebase().updateVaga(_vagaFirebaseMap(vaga));
      }
    }
  }

  // 2. Recarrega do Firebase e reconstrói local
  await _rebuildLocalFromFirebase(e.id);
}

Future<void> _rebuildLocalFromFirebase(int idEstacionamento) async {
  final data = await SyncFirebase().getEstacionamento(idEstacionamento.toString());
  if (data == null) return;

  final secoesData = await SyncFirebase().getSecoesByEstacionamento(idEstacionamento);

  await _db.execute('PRAGMA foreign_keys = OFF');
  try {
    await _db.transaction((txn) async {
      // Limpa local
      await txn.rawDelete(
        'DELETE FROM vaga WHERE idSecao IN (SELECT id FROM secao WHERE idEstacionamento = ?)',
        [idEstacionamento],
      );
      await txn.rawDelete(
        'DELETE FROM secao WHERE idEstacionamento = ?',
        [idEstacionamento],
      );
      await txn.rawUpdate(
        '''UPDATE estacionamento SET
          nome=?, cep=?, longitude=?, latitude=?,
          rua=?, bairro=?, cidade=?, numero=?,
          preco=?, nomeDono=?, logoEstacionamento=?
        WHERE id=?''',
        [
          _stringValue(data['nome']),
          _stringValue(data['cep']),
          _doubleValue(data['longitude']),
          _doubleValue(data['latitude']),
          _stringValue(data['rua']),
          _stringValue(data['bairro']),
          _stringValue(data['cidade']),
          _stringValue(data['numero']),
          _doubleValue(data['preco']),
          _stringValue(data['nomeDono']),
          _stringValue(data['logoEstacionamento']),
          idEstacionamento,
        ],
      );

      // Reinserire seções e vagas do Firebase
      for (final secaoData in secoesData) {
        final idSecao = _intValue(secaoData['id']);
        await txn.rawInsert(
          '''INSERT OR REPLACE INTO secao (id, nome, qtdVagas, vagasOcupadas, idEstacionamento)
             VALUES (?, ?, ?, ?, ?)''',
          [
            idSecao,
            _stringValue(secaoData['nome']),
            _intValue(secaoData['qtdVagas']),
            _intValue(secaoData['vagasOcupadas']),
            idEstacionamento,
          ],
        );

        final vagasData = await SyncFirebase().getVagasBySecao(idSecao);
        for (final vagaData in vagasData) {
          // ✅ Correção: preserva placaCarro vinda do Firebase em vez de null hardcoded
          final placaCarro = _stringValue(vagaData['placaCarro']).isEmpty
              ? null
              : _stringValue(vagaData['placaCarro']);

          await txn.rawInsert(
            '''INSERT OR REPLACE INTO vaga
              (id, codigoVaga, vagaOcupada, vagaPreferencial, idSecao,
               status, idEstadiaAtiva, data, inicio, donoCarro,
               temCadastro, valorHora, placaCarro)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
            [
              _intValue(vagaData['id']),
              _stringValue(vagaData['codigoVaga']),
              _boolValue(vagaData['vagaOcupada']) ? 1 : 0,
              _boolValue(vagaData['vagaPreferencial']) ? 1 : 0,
              idSecao,
              _stringValue(vagaData['status']),
              vagaData['idEstadiaAtiva'],
              _stringValue(vagaData['data']),
              _stringValue(vagaData['inicio']),
              _stringValue(vagaData['donoCarro']),
              _boolValue(vagaData['temCadastro']) ? 1 : 0,
              _doubleValue(vagaData['valorHora'], fallback: 5.0),
              placaCarro, // ✅ era: null
            ],
          );
        }
      }
    });
  } finally {
    await _db.execute('PRAGMA foreign_keys = ON');
  }
}

  /// Remove seções que não existem mais e insere/atualiza as restantes.
Future<void> _syncSecoes(
  Transaction txn,
  List<Secao> secoes,
  int idEstacionamento,
) async {
  final idsAtuais = secoes
      .where((s) => s.idSecao != 0)
      .map((s) => s.idSecao)
      .toList();

  // 1. Primeiro faz upsert de todas as seções e vagas
  for (final secao in secoes) {
    int idSecao;
    if (secao.idSecao == 0) {
      idSecao = await txn.rawInsert(
        '''INSERT INTO secao (nome, qtdVagas, vagasOcupadas, idEstacionamento)
           VALUES (?, ?, ?, ?)''',
        [secao.nome, secao.qtdVagas, secao.vagasOcupadas, idEstacionamento],
      );
      secao.idSecao = idSecao;
    } else {
      idSecao = secao.idSecao;

      final exists = await txn.rawQuery(
        'SELECT id FROM secao WHERE id = ?',
        [idSecao],
      );

      if (exists.isEmpty) {
        await txn.rawInsert(
          '''INSERT INTO secao (id, nome, qtdVagas, vagasOcupadas, idEstacionamento)
             VALUES (?, ?, ?, ?, ?)''',
          [idSecao, secao.nome, secao.qtdVagas, secao.vagasOcupadas, idEstacionamento],
        );
      } else {
        await txn.rawUpdate(
          '''UPDATE secao
             SET nome=?, qtdVagas=?, vagasOcupadas=?, idEstacionamento=?
             WHERE id=?''',
          [secao.nome, secao.qtdVagas, secao.vagasOcupadas, idEstacionamento, idSecao],
        );
      }
    }
    secao.idEstacionamento = idEstacionamento;

    await _syncVagas(txn, secao.vagas, idSecao);
  }

  // 2. Só depois remove as seções que não existem mais
  if (idsAtuais.isNotEmpty) {
    final placeholders = List.filled(idsAtuais.length, '?').join(', ');
    await txn.rawDelete(
      'DELETE FROM secao WHERE idEstacionamento=? AND id NOT IN ($placeholders)',
      [idEstacionamento, ...idsAtuais],
    );
  } else {
    await txn.rawDelete(
      'DELETE FROM secao WHERE idEstacionamento=?',
      [idEstacionamento],
    );
  }
}

  Future<void> updateSecao(Secao secao) async {
    await _db.rawUpdate(
      '''UPDATE secao
         SET nome=?, qtdVagas=?, vagasOcupadas=?, idEstacionamento=?
         WHERE id=?''',
      [
        secao.nome,
        secao.qtdVagas,
        secao.vagasOcupadas,
        secao.idEstacionamento,
        secao.idSecao,
      ],
    );

    await SyncFirebase().updateSecao(_secaoFirebaseMap(secao));
  }

  Future<void> _syncVagas(
  Transaction txn,
  List<Vaga> vagas,
  int idSecao,
) async {
  final idsAtuais = vagas
      .where((v) => v.idVaga != 0)
      .map((v) => v.idVaga)
      .toList();

  if (idsAtuais.isNotEmpty) {
    final placeholders = List.filled(idsAtuais.length, '?').join(', ');
    await txn.rawDelete(
      'DELETE FROM vaga WHERE idSecao = ? AND id NOT IN ($placeholders)',
      [idSecao, ...idsAtuais],
    );
  } else {
    await txn.rawDelete('DELETE FROM vaga WHERE idSecao = ?', [idSecao]);
  }

  for (final vaga in vagas) {
    vaga.idSecao = idSecao;
    if (vaga.idVaga == 0) {
      final idVaga = await txn.rawInsert(
        '''INSERT INTO vaga
           (codigoVaga, vagaOcupada, vagaPreferencial, idSecao,
            status, idEstadiaAtiva,
            data, inicio, donoCarro, temCadastro, valorHora, placaCarro)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          vaga.codigoVaga,
          vaga.vagaOcupada ? 1 : 0,
          vaga.vagaPreferencial ? 1 : 0,
          idSecao,
          vaga.status,
          vaga.idEstadiaAtiva,
          vaga.data,
          vaga.inicio,
          vaga.donoCarro,
          vaga.temCadastro ? 1 : 0,
          vaga.valorHora,
          _placaCarro(vaga),
        ],
      );
      vaga.idVaga = idVaga;
    } else {
      final exists = await txn.rawQuery(
        'SELECT id FROM vaga WHERE id = ?',
        [vaga.idVaga],
      );

      if (exists.isEmpty) {
        await txn.rawInsert(
          '''INSERT INTO vaga
             (id, codigoVaga, vagaOcupada, vagaPreferencial, idSecao,
              status, idEstadiaAtiva,
              data, inicio, donoCarro, temCadastro, valorHora, placaCarro)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
          [
            vaga.idVaga,
            vaga.codigoVaga,
            vaga.vagaOcupada ? 1 : 0,
            vaga.vagaPreferencial ? 1 : 0,
            idSecao,
            vaga.status,
            vaga.idEstadiaAtiva,
            vaga.data,
            vaga.inicio,
            vaga.donoCarro,
            vaga.temCadastro ? 1 : 0,
            vaga.valorHora,
            _placaCarro(vaga),
          ],
        );
      } else {
        await txn.rawUpdate(
          '''UPDATE vaga SET
            codigoVaga = ?,
            vagaOcupada = ?,
            vagaPreferencial = ?,
            status = ?,
            idEstadiaAtiva = ?,
            idSecao = ?,
            data = ?,
            inicio = ?,
            donoCarro = ?,
            temCadastro = ?,
            valorHora = ?,
            placaCarro = ?
          WHERE id = ?''',
          [
            vaga.codigoVaga,
            vaga.vagaOcupada ? 1 : 0,
            vaga.vagaPreferencial ? 1 : 0,
            vaga.status,
            vaga.idEstadiaAtiva,
            idSecao,
            vaga.data,
            vaga.inicio,
            vaga.donoCarro,
            vaga.temCadastro ? 1 : 0,
            vaga.valorHora,
            _placaCarro(vaga),
            vaga.idVaga,
          ],
        );
      }
    }
  }
}

 Future<void> updateVaga(Vaga vaga) async {
  // 1. Salva no Firebase
  await SyncFirebase().updateVaga(_vagaFirebaseMap(vaga));

  // 2. Atualiza direto no SQLite com os dados do objeto (sem roundtrip Firebase)
  await _db.rawUpdate(
    '''UPDATE vaga SET
      codigoVaga = ?, vagaOcupada = ?, vagaPreferencial = ?,
      status = ?, idEstadiaAtiva = ?, idSecao = ?,
      data = ?, inicio = ?, donoCarro = ?, temCadastro = ?,
      valorHora = ?, placaCarro = ?
    WHERE id = ?''',
    [
      vaga.codigoVaga,
      vaga.vagaOcupada ? 1 : 0,
      vaga.vagaPreferencial ? 1 : 0,
      vaga.status,
      vaga.idEstadiaAtiva,
      vaga.idSecao,
      vaga.data,
      vaga.inicio,
      vaga.donoCarro,
      vaga.temCadastro ? 1 : 0,
      vaga.valorHora,
      _placaCarro(vaga), // usa o objeto em memória, não busca do Firebase
      vaga.idVaga,
    ],
  );
}

  // ──────────────────────────────────────────
  // DELETE
  // ──────────────────────────────────────────

  /// O CASCADE no banco já remove seções e vagas automaticamente.
  Future<void> delete(int id) async {
    final idsSecoes = await _idsSecoesDoEstacionamento(id);
    final idsVagas = await _idsVagasDasSecoes(idsSecoes);

    await _db.transaction((txn) async {
      await txn.rawDelete(
        '''DELETE FROM vaga
           WHERE idSecao IN (
             SELECT id FROM secao WHERE idEstacionamento=?
           )''',
        [id],
      );
      await txn.rawDelete('DELETE FROM secao WHERE idEstacionamento=?', [id]);
      await txn.rawDelete('DELETE FROM estacionamento WHERE id=?', [id]);
    });

    for (final idVaga in idsVagas) {
      await SyncFirebase().deleteVaga(idVaga.toString());
    }
    for (final idSecao in idsSecoes) {
      await SyncFirebase().deleteSecao(idSecao.toString());
    }
    await SyncFirebase().deleteEstacionamento(id.toString());
  }

  Future<void> deleteSecao(int id) async {
    final idsVagas = await _idsVagasDasSecoes([id]);

    await _db.transaction((txn) async {
      await txn.rawDelete('DELETE FROM vaga WHERE idSecao=?', [id]);
      await txn.rawDelete('DELETE FROM secao WHERE id=?', [id]);
    });

    for (final idVaga in idsVagas) {
      await SyncFirebase().deleteVaga(idVaga.toString());
    }
    await SyncFirebase().deleteSecao(id.toString());
  }

  Future<void> deleteVaga(int id) async {
    await _db.rawDelete('DELETE FROM vaga WHERE id=?', [id]);
    await SyncFirebase().deleteVaga(id.toString());
  }

  Future<List<int>> _idsSecoesRemovidas(
    int idEstacionamento,
    List<Secao> secoes,
  ) async {
    final idsAtuais = secoes
        .where((secao) => secao.idSecao != 0)
        .map((secao) => secao.idSecao)
        .toSet();

    final rows = await _db.rawQuery(
      'SELECT id FROM secao WHERE idEstacionamento = ?',
      [idEstacionamento],
    );

    return rows
        .map((row) => row['id'] as int)
        .where((id) => !idsAtuais.contains(id))
        .toList();
  }

  Future<List<int>> _idsSecoesDoEstacionamento(int idEstacionamento) async {
    final rows = await _db.rawQuery(
      'SELECT id FROM secao WHERE idEstacionamento = ?',
      [idEstacionamento],
    );
    return rows.map((row) => row['id'] as int).toList();
  }

  Future<List<int>> _idsVagasDasSecoes(List<int> idsSecoes) async {
    final List<int> result = [];

    for (final idSecao in idsSecoes) {
      final rows = await _db.rawQuery(
        'SELECT id FROM vaga WHERE idSecao = ?',
        [idSecao],
      );
      result.addAll(rows.map((row) => row['id'] as int));
    }

    return result;
  }

  Future<List<int>> _idsVagasRemovidas(
    List<Secao> secoes,
    List<int> idsSecoesRemovidas,
  ) async {
    final List<int> result = [];

    for (final secao in secoes.where((secao) => secao.idSecao != 0)) {
      final idsAtuais = secao.vagas
          .where((vaga) => vaga.idVaga != 0)
          .map((vaga) => vaga.idVaga)
          .toSet();

      final rows = await _db.rawQuery(
        'SELECT id FROM vaga WHERE idSecao = ?',
        [secao.idSecao],
      );

      result.addAll(
        rows
            .map((row) => row['id'] as int)
            .where((id) => !idsAtuais.contains(id)),
      );
    }

    for (final idSecao in idsSecoesRemovidas) {
      final rows = await _db.rawQuery(
        'SELECT id FROM vaga WHERE idSecao = ?',
        [idSecao],
      );
      result.addAll(rows.map((row) => row['id'] as int));
    }

    return result;
  }

  Map<String, dynamic> _estacionamentoFirebaseMap(Estacionamento e) {
    final data = {
      'id': e.id,
      'nome': e.nome,
      'cep': e.cep,
      'longitude': e.longitude,
      'latitude': e.latitude,
      'rua': e.rua,
      'bairro': e.bairro,
      'cidade': e.cidade,
      'numero': e.numero,
      'preco': e.preco,
      'nomeDono': e.nomeDono,
      'logoEstacionamento': e.logoEstacionamento,
    };

    if (e.cnpjProprietario.trim().isNotEmpty) {
      data['cnpjProprietario'] = e.cnpjProprietario;
    }

    return data;
  }

  Map<String, dynamic> _secaoFirebaseMap(Secao secao) {
    return {
      'id': secao.idSecao,
      'nome': secao.nome,
      'qtdVagas': secao.qtdVagas,
      'vagasOcupadas': secao.vagasOcupadas,
      'idEstacionamento': secao.idEstacionamento,
    };
  }

  Map<String, dynamic> _vagaFirebaseMap(Vaga vaga) {
    return {
      'id': vaga.idVaga,
      'codigoVaga': vaga.codigoVaga,
      'vagaOcupada': vaga.vagaOcupada ? 1 : 0,
      'vagaPreferencial': vaga.vagaPreferencial ? 1 : 0,
      'status': vaga.status,
      'idEstadiaAtiva': vaga.idEstadiaAtiva,
      'idSecao': vaga.idSecao,
      'data': vaga.data,
      'inicio': vaga.inicio,
      'donoCarro': vaga.donoCarro,
      'temCadastro': vaga.temCadastro ? 1 : 0,
      'valorHora': vaga.valorHora,
      'placaCarro': _placaCarro(vaga),
    };
  }

  String _stringValue(dynamic value) {
    return value?.toString().trim() ?? '';
  }

  int _intValue(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  double _doubleValue(dynamic value, {double fallback = 0.0}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  bool _boolValue(dynamic value) {
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      return normalized == 'true' || normalized == '1';
    }
    return false;
  }

  String? _placaCarro(Vaga vaga) {
    final placa = vaga.carro?.placa.trim().toUpperCase();
    if (placa == null || placa.isEmpty) return null;
    return placa;
  }
}
