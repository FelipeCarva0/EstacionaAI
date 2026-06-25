import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:estacionaai/shared/data/database/popula.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';

class BancoSQLite {
  static final BancoSQLite _instance = BancoSQLite._internal();
  factory BancoSQLite() => _instance;
  BancoSQLite._internal();

  late Database db;
  bool _isOpen = false;

  // =========================
  // ABRIR BANCO
  // =========================
  Future<void> open() async {
    if (_isOpen) return;

    final databasesPath = await getDatabasesPath();
    final String path = join(databasesPath, 'estacionaai.db');

    db = await openDatabase(
      path,
      version: 1,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (Database db, int version) async {
        await _criarTabelas(db);
      },
    );

    // Migração: garante que a coluna `idEstacionamento` exista na tabela `estadia`
    await _migrateAddIdEstacionamentoIfNeeded();
    // Migração: garante que a coluna `status` e `idEstadiaAtiva` existam na tabela `vaga`
    await _migrateAddVagaStatusIfNeeded();

    _isOpen = true;

    await debugPopularBanco();
    await sincronizarClientesDoFirebase();
    await sincronizarCarrosDoFirebase();
    await SyncFirebase().sincronizarProprietarios(db);
    await sincronizarTudoDoFirebase(); // 👈 chamada aqui

    print("✅ Banco aberto com sucesso!");
  }

  Future<void> _migrateAddIdEstacionamentoIfNeeded() async {
    try {
      final info = await db.rawQuery("PRAGMA table_info('estadia')");
      final exists = info.any((row) => (row['name']?.toString() ?? '') == 'idEstacionamento');
      if (!exists) {
        await db.execute('ALTER TABLE estadia ADD COLUMN idEstacionamento INTEGER;');

        // Tenta povoar o idEstacionamento a partir de idVaga -> vaga.idSecao -> secao.idEstacionamento
        await db.rawUpdate('''
          UPDATE estadia
          SET idEstacionamento = (
            SELECT s.idEstacionamento
            FROM vaga v JOIN secao s ON v.idSecao = s.id
            WHERE v.id = estadia.idVaga
          )
          WHERE idVaga IS NOT NULL AND (idEstacionamento IS NULL OR idEstacionamento = '');
        ''');
        print('✅ Migração: coluna idEstacionamento adicionada e populada quando possível.');
      }
    } catch (e) {
      print('⚠️ Erro durante migração de estadia: $e');
    }
  }

  Future<void> _migrateAddVagaStatusIfNeeded() async {
    try {
      final info = await db.rawQuery("PRAGMA table_info('vaga')");
      final hasStatus = info.any((row) => (row['name']?.toString() ?? '') == 'status');
      final hasIdEstadia = info.any((row) => (row['name']?.toString() ?? '') == 'idEstadiaAtiva');
      if (!hasStatus) {
        await db.execute("ALTER TABLE vaga ADD COLUMN status TEXT DEFAULT ''");
        print('✅ Migração: coluna status adicionada em vaga.');
      }
      if (!hasIdEstadia) {
        await db.execute("ALTER TABLE vaga ADD COLUMN idEstadiaAtiva TEXT");
        print('✅ Migração: coluna idEstadiaAtiva adicionada em vaga.');
      }
    } catch (e) {
      print('⚠️ Erro durante migração de vaga: $e');
    }
  }

  // =========================
  // SINCRONIZAR TUDO DO FIREBASE
  // =========================
  Future<void> sincronizarTudoDoFirebase() async {
    final localVagas = await db.rawQuery('SELECT id FROM vaga LIMIT 1');
    if (localVagas.isNotEmpty) return;

    await db.execute('PRAGMA foreign_keys = OFF');

    try {
      // 1️⃣ Proprietários
      final proprietarios = await SyncFirebase().getAllProprietarios();
      for (final p in proprietarios) {
        await db.insert(
          'proprietario',
          {
            'cnpj': p['cnpj']?.toString() ?? '',
            'nome': p['nome']?.toString() ?? '',
            'dataNascimento': p['dataNascimento']?.toString() ?? '2000-01-01',
            'email': p['email']?.toString() ?? '',
            'telefone': p['telefone']?.toString() ?? '',
            'senha': p['senha']?.toString() ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      print("✅ Proprietários sincronizados!");

      // 2️⃣ Estacionamentos
      final estacionamentos = await SyncFirebase().getAllEstacionamentos();
      for (final e in estacionamentos) {
        await db.insert(
          'estacionamento',
          {
            'id': int.tryParse(e['id']?.toString() ?? '') ?? 0,
            'nome': e['nome']?.toString() ?? '',
            'cep': e['cep']?.toString() ?? '',
            'longitude': (e['longitude'] as num?)?.toDouble() ?? 0.0,
            'latitude': (e['latitude'] as num?)?.toDouble() ?? 0.0,
            'rua': e['rua']?.toString() ?? '',
            'bairro': e['bairro']?.toString() ?? '',
            'cidade': e['cidade']?.toString() ?? '',
            'numero': e['numero']?.toString() ?? '',
            'cnpjProprietario': e['cnpjProprietario']?.toString() ?? '',
            'preco': (e['preco'] as num?)?.toDouble() ?? 0.0,
            'nomeDono': e['nomeDono']?.toString() ?? '',
            'logoEstacionamento': e['logoEstacionamento']?.toString() ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      print("✅ Estacionamentos sincronizados!");

      // 3️⃣ Seções
      final secoes = await FirebaseFirestore.instance.collection('secoes').get();
      for (final doc in secoes.docs) {
        final s = doc.data();
        await db.insert(
          'secao',
          {
            'id': int.tryParse(doc.id) ?? 0,
            'nome': s['nome']?.toString() ?? '',
            'qtdVagas': (s['qtdVagas'] as num?)?.toInt() ?? 0,
            'vagasOcupadas': (s['vagasOcupadas'] as num?)?.toInt() ?? 0,
            'idEstacionamento':
                int.tryParse(s['idEstacionamento']?.toString() ?? '') ?? 0,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      print("✅ Seções sincronizadas!");

      // 4️⃣ Vagas
      final vagas = await FirebaseFirestore.instance.collection('vagas').get();
      for (final doc in vagas.docs) {
        final v = doc.data();
        await db.insert(
          'vaga',
          {
            'id': int.tryParse(doc.id) ?? 0,
            'codigoVaga': v['codigoVaga']?.toString() ?? '',
            'vagaOcupada':
                (v['vagaOcupada'] == true || v['vagaOcupada'] == 1) ? 1 : 0,
            'vagaPreferencial':
                (v['vagaPreferencial'] == true || v['vagaPreferencial'] == 1)
                    ? 1
                    : 0,
            'idSecao': int.tryParse(v['idSecao']?.toString() ?? ''),
            'data': v['data']?.toString() ?? '',
            'inicio': v['inicio']?.toString() ?? '',
            'donoCarro': v['donoCarro']?.toString() ?? '',
            'status': v['status']?.toString() ?? '',
            'idEstadiaAtiva': v['idEstadiaAtiva']?.toString(),
            'temCadastro':
                (v['temCadastro'] == true || v['temCadastro'] == 1) ? 1 : 0,
            'valorHora': (v['valorHora'] as num?)?.toDouble() ?? 5.0,
            'placaCarro': v['placaCarro']?.toString(),
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      print("✅ Vagas sincronizadas!");

    } catch (e) {
      print("❌ Erro na sincronização: $e");
      rethrow;
    } finally {
      await db.execute('PRAGMA foreign_keys = ON');
    }
  }

  // =========================
  // SINCRONIZAR CLIENTES
  // =========================
  Future<void> sincronizarClientesDoFirebase() async {
    try {
      final clientesFirebase = await SyncFirebase().getAllClientes();
      if (clientesFirebase.isEmpty) return;

      for (final cliente in clientesFirebase) {
        await db.insert(
          'cliente',
          {
            'email': cliente['email']?.toString() ?? '',
            'senha': cliente['senha']?.toString() ?? '',
            'nome': cliente['nome']?.toString() ?? '',
            'dataNascimento':
                cliente['dataNascimento']?.toString() ?? '2000-01-01',
            'ehPreferencial':
                (cliente['ehPreferencial'] == true ||
                        cliente['ehPreferencial'] == 1)
                    ? 1
                    : 0,
            'tipoPreferencial': cliente['tipoPreferencial']?.toString() ?? '',
            'telefone': cliente['telefone']?.toString() ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      print("✅ Clientes sincronizados do Firebase!");
    } catch (e) {
      print("❌ Erro ao sincronizar clientes: $e");
    }
  }

  // =========================
  // SINCRONIZAR CARROS
  // =========================
  Future<void> sincronizarCarrosDoFirebase() async {
    try {
      final carrosFirebase = await SyncFirebase().getAllCarros();
      for (final carro in carrosFirebase) {
        final emailCliente = carro['emailCliente']?.toString() ?? '';
        if (emailCliente.isEmpty) continue;

        await db.insert(
          'carro',
          {
            'placa': carro['placa']?.toString().toUpperCase() ?? '',
            'modelo': carro['modelo']?.toString() ?? '',
            'cor': carro['cor']?.toString() ?? '',
            'ano': int.tryParse(carro['ano'].toString()) ?? 2020,
            'emailCliente': emailCliente,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      print("✅ Carros sincronizados!");
    } catch (e) {
      print("❌ Erro ao sincronizar carros: $e");
    }
  }

  // =========================
  // CRIAÇÃO DAS TABELAS
  // =========================
  Future<void> _criarTabelas(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cliente(
        email TEXT PRIMARY KEY,
        senha TEXT NOT NULL,
        nome TEXT NOT NULL,
        dataNascimento TEXT NOT NULL,
        ehPreferencial INTEGER NOT NULL DEFAULT 0,
        tipoPreferencial TEXT DEFAULT '',
        telefone TEXT DEFAULT ''
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS carro(
        placa TEXT PRIMARY KEY,
        modelo TEXT NOT NULL,
        cor TEXT DEFAULT '',
        ano INTEGER DEFAULT 2020,
        emailCliente TEXT NOT NULL,
        FOREIGN KEY (emailCliente) REFERENCES cliente(email) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cartao(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bandeira TEXT NOT NULL,
        numeroFinal TEXT NOT NULL,
        emailCliente TEXT NOT NULL,
        FOREIGN KEY (emailCliente) REFERENCES cliente(email) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS proprietario(
        cnpj TEXT PRIMARY KEY,
        nome TEXT NOT NULL,
        dataNascimento TEXT NOT NULL,
        email TEXT NOT NULL,
        telefone TEXT NOT NULL,
        senha TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS estacionamento(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        cep TEXT DEFAULT '',
        longitude REAL DEFAULT 0.0,
        latitude REAL DEFAULT 0.0,
        rua TEXT DEFAULT '',
        bairro TEXT DEFAULT '',
        cidade TEXT DEFAULT '',
        numero TEXT DEFAULT '',
        cnpjProprietario TEXT DEFAULT '',
        preco REAL NOT NULL,
        nomeDono TEXT NOT NULL,
        logoEstacionamento TEXT NOT NULL,
        FOREIGN KEY (cnpjProprietario) REFERENCES proprietario(cnpj) ON DELETE SET NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS secao(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        qtdVagas INTEGER NOT NULL,
        vagasOcupadas INTEGER NOT NULL,
        idEstacionamento INTEGER NOT NULL,
        FOREIGN KEY (idEstacionamento) REFERENCES estacionamento(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS vaga(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigoVaga TEXT NOT NULL,
        vagaOcupada INTEGER NOT NULL DEFAULT 0,
        vagaPreferencial INTEGER NOT NULL DEFAULT 0,
        status TEXT DEFAULT '',
        idEstadiaAtiva TEXT DEFAULT NULL,
        idSecao INTEGER,
        data TEXT NOT NULL DEFAULT '',
        inicio TEXT NOT NULL DEFAULT '',
        donoCarro TEXT NOT NULL DEFAULT '',
        temCadastro INTEGER NOT NULL DEFAULT 0,
        valorHora REAL NOT NULL DEFAULT 5.0,
        placaCarro TEXT DEFAULT NULL,
        FOREIGN KEY (idSecao) REFERENCES secao(id) ON DELETE CASCADE,
        FOREIGN KEY (placaCarro) REFERENCES carro(placa) ON DELETE SET NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS estadia(
        id TEXT PRIMARY KEY,
        placaCarro TEXT NOT NULL,
        idVaga INTEGER DEFAULT NULL,
        idEstacionamento INTEGER DEFAULT NULL,
        valor REAL NOT NULL DEFAULT 0.0,
        formaPagamento TEXT,
        horarioEntrada TEXT NOT NULL,
        horarioSaida TEXT,
        dataEntrada TEXT NOT NULL,
        dataSaida TEXT,
        clienteCadastrado INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (placaCarro) REFERENCES carro(placa) ON DELETE CASCADE,
        FOREIGN KEY (idVaga) REFERENCES vaga(id) ON DELETE SET NULL,
        FOREIGN KEY (idEstacionamento) REFERENCES estacionamento(id) ON DELETE SET NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS funcionario(
        cpf TEXT PRIMARY KEY,
        nome TEXT NOT NULL,
        email TEXT NOT NULL,
        cnpjContratante TEXT NOT NULL,
        idEstacionamento INTEGER NOT NULL,
        senha TEXT NOT NULL,
        telefone TEXT DEFAULT '',
        FOREIGN KEY (cnpjContratante) REFERENCES proprietario(cnpj) ON DELETE CASCADE,
        FOREIGN KEY (idEstacionamento) REFERENCES estacionamento(id) ON DELETE CASCADE
      );
    ''');

    print("✅ Tabelas criadas com sucesso!");
  }

  // =========================
  // POPULAR BANCO
  // =========================
  Future<void> debugPopularBanco() async {
    final clientes = await db.query('cliente');
    if (clientes.isNotEmpty) {
      print("⚠️ Banco já possui dados.");
      return;
    }

    await db.insert('cliente', {
      'email': 'teste@gmail.com',
      'senha': '123456',
      'nome': 'Thiago',
      'dataNascimento': '2000-01-01',
      'ehPreferencial': 0,
      'tipoPreferencial': '',
      'telefone': '31999999999',
    });

    await db.rawInsert(
      'INSERT INTO proprietario (cnpj, nome, dataNascimento, email, telefone, senha) VALUES (?, ?, ?, ?, ?, ?)',
      ['12345678000195', 'Roberto Estacionamentos LTDA', '1975-03-10', 'roberto@estaciona.com', '3133334444', 'admin123'],
    );

    await db.rawInsert(
      'INSERT INTO estacionamento (nome, cep, longitude, latitude, rua, bairro, cidade, numero, cnpjProprietario, preco, nomeDono, logoEstacionamento) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      ['Estaciona Center', '30130010', -43.9378, -19.9208, 'Av. Afonso Pena', 'Centro', 'Belo Horizonte', '1500', '12345678000195', 8.50, 'Roberto Estacionamentos LTDA', 'assets/logos/estaciona_center.png'],
    );

    print("✅ Banco populado com sucesso!");
  }

  // =========================
  // FECHAR BANCO
  // =========================
  Future<void> close() async {
    await db.close();
    _isOpen = false;
  }
}