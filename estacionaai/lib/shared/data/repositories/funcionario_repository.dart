import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';
import 'package:estacionaai/shared/models/funcionario.dart';
import 'package:estacionaai/shared/data/repositories/estacionamento_repository.dart';
import 'package:sqflite/sqflite.dart';

class FuncionarioRepository {
  static final FuncionarioRepository instance = FuncionarioRepository._();
  FuncionarioRepository._();

  Database get _db => database.db;

  Future<List<Funcionario>> getByEstacionamento(int idEstacionamento) async {
    final rows = await _db.query(
      'funcionario',
      where: 'idEstacionamento = ?',
      whereArgs: [idEstacionamento],
    );

    if (rows.isNotEmpty) {
      return rows.map((r) => _fromRow(r)).toList();
    }

    // Fallback: buscar no Firebase caso não haja dados locais
    try {
      final remote = await SyncFirebase().getFuncionariosByEstacionamento(idEstacionamento);

      final List<Funcionario> list = [];
      for (final m in remote) {
        final idEst = m['idEstacionamento'] is int
            ? m['idEstacionamento'] as int
            : int.tryParse(m['idEstacionamento']?.toString() ?? '') ?? 0;

        final f = Funcionario(
          cpf: (m['cpf']?.toString()) ?? '',
          nome: (m['nome']?.toString()) ?? '',
          email: (m['email']?.toString()) ?? '',
          cnpjContratante: (m['cnpjContratante']?.toString()) ?? '',
          idEstacionamento: idEst,
          senha: (m['senha']?.toString()) ?? '',
          telefone: (m['telefone']?.toString()) ?? '',
        );

        // Garantir que o estacionamento exista localmente antes de inserir o funcionário
        try {
          await EstacionamentoRepository.instance.ensureLocalEstacionamento(idEst);
        } catch (_) {
          // ignore errors ensuring estacionamento
        }

        // Persistir/atualizar funcionário localmente para cache
        try {
          await _db.insert(
            'funcionario',
            {
              'cpf': f.cpf,
              'nome': f.nome,
              'email': f.email,
              'cnpjContratante': f.cnpjContratante,
              'idEstacionamento': f.idEstacionamento,
              'senha': f.senha,
              'telefone': f.telefone,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        } catch (_) {
          // se inserção falhar, ignore e continue — cache não é crítico
        }

        list.add(f);
      }

      return list;
    } catch (e) {
      return [];
    }
  }

  Future<void> insert(Funcionario f) async {
    await EstacionamentoRepository.instance.ensureLocalEstacionamento(f.idEstacionamento);
    await _db.insert('funcionario', {
      'cpf': f.cpf,
      'nome': f.nome,
      'email': f.email,
      'cnpjContratante': f.cnpjContratante,
      'idEstacionamento': f.idEstacionamento,
      'senha': f.senha,
      'telefone': f.telefone,
    });

    await SyncFirebase().insertFuncionario(_toMap(f));
  }

  Future<void> update(Funcionario f) async {
    await _db.update(
      'funcionario',
      {
        'nome': f.nome,
        'email': f.email,
        'telefone': f.telefone,
        'senha': f.senha,
        'cnpjContratante': f.cnpjContratante,
        'idEstacionamento': f.idEstacionamento,
      },
      where: 'cpf = ?',
      whereArgs: [f.cpf],
    );

    await SyncFirebase().updateFuncionario(_toMap(f));
  }

  Future<void> delete(String cpf) async {
    await _db.delete('funcionario', where: 'cpf = ?', whereArgs: [cpf]);
    await SyncFirebase().deleteFuncionario(cpf);
  }

  Funcionario _fromRow(Map<String, Object?> row) {
    return Funcionario(
      cpf: (row['cpf'] as String?) ?? '',
      nome: (row['nome'] as String?) ?? '',
      email: (row['email'] as String?) ?? '',
      cnpjContratante: (row['cnpjContratante'] as String?) ?? '',
      idEstacionamento: (row['idEstacionamento'] as int?) ?? 0,
      senha: (row['senha'] as String?) ?? '',
      telefone: (row['telefone'] as String?) ?? '',
    );
  }

  Map<String, dynamic> _toMap(Funcionario f) {
    return {
      'cpf': f.cpf,
      'nome': f.nome,
      'email': f.email,
      'cnpjContratante': f.cnpjContratante,
      'idEstacionamento': f.idEstacionamento,
      'senha': f.senha,
      'telefone': f.telefone,
    };
  }
}
