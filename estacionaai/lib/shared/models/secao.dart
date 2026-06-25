import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:estacionaai/shared/models/vaga.dart';

class Secao {
  int idSecao;
  String nome;
  int qtdVagas;
  int vagasOcupadas;
  int idEstacionamento;
  List<Vaga> vagas;

  Secao(
    this.idSecao,
    this.nome,
    this.qtdVagas,
    this.vagasOcupadas,
    this.idEstacionamento, {
    this.vagas = const [],
  });

  Future<void> carregarVagas() async {
    vagas = await _puxaVagasSql(idSecao);
  }

  Future<List<Vaga>> _puxaVagasSql(int idSecao) async {
    final resultado = await database.db.rawQuery(
      'SELECT * FROM vaga WHERE idSecao = ?',
      [idSecao],
    );

    return resultado.map((row) => Vaga(
      idVaga: row['id'] as int? ?? 0,           // 'id' no banco → idVaga no model
      codigoVaga: row['codigoVaga']?.toString() ?? '',
      vagaOcupada: row['vagaOcupada'] == 1,
      vagaPreferencial: row['vagaPreferencial'] == 1,
      data: row['data']?.toString() ?? '',
      inicio: row['inicio']?.toString() ?? '',
      donoCarro: row['donoCarro']?.toString() ?? '',
      temCadastro: row['temCadastro'] == 1,
      valorHora: (row['valorHora'] as num).toDouble(),
      idSecao: row['idSecao'] as int? ?? 0,
      carro: null, // carregue via placaCarro separadamente se necessário
    )).toList();
  }

  Secao.defaultValues()
      : idSecao = 0,
        nome = 'A',
        qtdVagas = 20,
        vagasOcupadas = 2,
        idEstacionamento = 0,
        vagas = [
          Vaga.defaultValues(),
          Vaga.defaultValues(),
        ];

  factory Secao.fromMap(Map<String, dynamic> map) {
    return Secao(
      map['id'] as int? ?? 0,
      map['nome']?.toString() ?? '',
      map['qtdVagas'] as int? ?? 0,
      map['vagasOcupadas'] as int? ?? 0,
      map['idEstacionamento'] as int? ?? 0,
    );
  }
}