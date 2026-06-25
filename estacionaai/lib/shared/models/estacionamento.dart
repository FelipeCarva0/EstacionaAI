import 'package:estacionaai/shared/models/secao.dart';
import 'package:estacionaai/shared/models/vaga.dart';
import 'package:estacionaai/shared/models/carro.dart';
import 'dart:math';

class Estacionamento {
  int id;
  String nome;
  String cep;
  double longitude;
  double latitude;
  String rua, bairro, cidade, numero; //Endereço completo
  String cnpjProprietario;
  double preco;
  String nomeDono;
  List<Secao> secoes;
  String logoEstacionamento;

  Estacionamento({
    int? id,
    required this.nome,
    this.cep = '',
    this.longitude = 0.0,
    this.latitude = 0.0,
    this.rua = '',
    this.bairro = '',
    this.cidade = '',
    this.numero = '',
    this.cnpjProprietario = '',
    required this.preco,
    required this.nomeDono,
    required this.secoes,
    required this.logoEstacionamento,
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch;

  Estacionamento.completo()
    : id = 1001,
      //dados via api
      cep = "via api cep",
      rua = "via api cep",
      bairro = "via api cep",
      cidade = "via api cep",
      numero = "via api cep",

      cnpjProprietario = "XXXXXXXXX/XXXX",
      nome = "Estaciona Aí",
      nomeDono = "Felipe Andrade",
      logoEstacionamento =
          "https://tse3.mm.bing.net/th/id/OIP.P6mkjRM-V1Ttqii2kUxduAAAAA",
      latitude = -19.9167,
      longitude = -43.9345,
      preco = 20.50,
      secoes = List.generate(7, (i) {
        String letra = String.fromCharCode(65 + i);
        int qtdVagas = 20 + Random().nextInt(20);
        int vagasOcupadas = Random().nextInt(qtdVagas);

        List<Vaga> vagas = List.generate(qtdVagas, (j) {
          bool ocupada = Random().nextBool();
          return Vaga(
            idVaga: j + 1,
            vagaOcupada: ocupada,
            carro: ocupada ? Carro.defaultValues() : null,
            codigoVaga: "$letra${j + 1}",
            data: ocupada ? "31/03/2026" : "",
            inicio: ocupada
                ? "${8 + Random().nextInt(10)}:${Random().nextInt(59).toString().padLeft(2, '0')}"
                : "",
            donoCarro: ocupada
                ? ["João", "Maria", "Carlos", "Ana", "Felipe"][Random().nextInt(
                    5,
                  )]
                : "",
            vagaPreferencial: Random().nextBool(),
            temCadastro: ocupada ? Random().nextBool() : false,
            valorHora: 5.0,
          );
        });
//Revisar aqui depois, talvez seja necessário passar o id do estacionamento para a seção
        return Secao(1,letra, qtdVagas, vagasOcupadas,  1001, vagas: vagas);
      });

  Estacionamento.vazio()
    : id = 1002,
      //dados via api
      cep = "via api cep",
      rua = "via api cep",
      bairro = "via api cep",
      cidade = "via api cep",
      numero = "via api cep",

      cnpjProprietario = "XXXXXXXXX/XXXX",
      nome = "Vagas Livres",
      nomeDono = "Carlos Silva",
      logoEstacionamento =
          "https://cdn-icons-png.flaticon.com/512/684/684908.png",
      latitude = -19.9200,
      longitude = -43.9400,
      preco = 10.0,
      secoes = List.generate(5, (i) {
        String letra = String.fromCharCode(65 + i);
        int qtdVagas = 30;

        List<Vaga> vagas = List.generate(qtdVagas, (j) {
          return Vaga(
            idVaga: j + 1,
            vagaOcupada: false,
            carro: null,
            codigoVaga: "$letra${j + 1}",
            data: "",
            inicio: "",
            donoCarro: "",
            vagaPreferencial: j % 10 == 0,
            temCadastro: false,
            valorHora: 4.0,
          );
        });
//Revisar aqui depois, talvez seja necessário passar o id do estacionamento para a seção

        return Secao(0, letra, qtdVagas, 0,  1002, vagas: vagas);
      });

  Estacionamento.lotado()
    : id = 1003,
      //dados via api
      cep = "via api cep",
      rua = "via api cep",
      bairro = "via api cep",
      cidade = "via api cep",
      numero = "via api cep",

      cnpjProprietario = "XXXXXXXXX/XXXX",
      nome = "Lotado Center",
      nomeDono = "Ana Souza",
      logoEstacionamento =
          "https://cdn-icons-png.flaticon.com/512/854/854878.png",
      latitude = -19.9150,
      longitude = -43.9300,
      preco = 25.0,
      secoes = List.generate(6, (i) {
        String letra = String.fromCharCode(65 + i);
        int qtdVagas = 25;

        List<Vaga> vagas = List.generate(qtdVagas, (j) {
          return Vaga(
            idVaga: j + 1,
            vagaOcupada: true,
            carro: Carro.defaultValues(),
            codigoVaga: "$letra${j + 1}",
            data: "01/04/2026",
            inicio: "10:00",
            donoCarro: "Cliente $j",
            vagaPreferencial: j % 5 == 0,
            temCadastro: true,
            valorHora: 6.0,
          );
        });

        return Secao(0, letra, qtdVagas, qtdVagas,  1003, vagas: vagas);
      });

  Estacionamento.barato()
    : id = 1004,
      //dados via api
      cep = "via api cep",
      rua = "via api cep",
      bairro = "via api cep",
      cidade = "via api cep",
      numero = "via api cep",

      cnpjProprietario = "XXXXXXXXX/XXXX",
      nome = "Estacionamento Econômico",
      nomeDono = "João Pedro",
      logoEstacionamento =
          "https://cdn-icons-png.flaticon.com/512/854/854878.png",
      latitude = -19.9180,
      longitude = -43.9320,
      preco = 5.0,
      secoes = List.generate(4, (i) {
        String letra = String.fromCharCode(65 + i);
        int qtdVagas = 15;

        List<Vaga> vagas = List.generate(qtdVagas, (j) {
          bool ocupada = j % 3 == 0;

          return Vaga(
            idVaga: j + 1,
            vagaOcupada: ocupada,
            carro: ocupada ? Carro.defaultValues() : null,
            codigoVaga: "$letra${j + 1}",
            data: ocupada ? "01/04/2026" : "",
            inicio: ocupada ? "09:30" : "",
            donoCarro: ocupada ? "Usuário $j" : "",
            vagaPreferencial: false,
            temCadastro: ocupada,
            valorHora: 3.0,
          );
        });
//Revisar aqui depois, talvez seja necessário passar o id do estacionamento para a seção

        return Secao(0, letra, qtdVagas, qtdVagas ~/ 3,  1004, vagas: vagas);
      });

  Estacionamento.premium()
    : id = 1005,
      //dados via api
      cep = "via api cep",
      rua = "via api cep",
      bairro = "via api cep",
      cidade = "via api cep",
      numero = "via api cep",

      cnpjProprietario = "XXXXXXXXX/XXXX",
      nome = "Premium Parking",
      nomeDono = "Luxury Group",
      logoEstacionamento =
          "https://cdn-icons-png.flaticon.com/512/854/854878.png",
      latitude = -19.9170,
      longitude = -43.9330,
      preco = 50.0,
      secoes = List.generate(3, (i) {
        String letra = String.fromCharCode(65 + i);
        int qtdVagas = 10;

        List<Vaga> vagas = List.generate(qtdVagas, (j) {
          bool ocupada = Random().nextBool();

          return Vaga(
            idVaga: j + 1,
            vagaOcupada: ocupada,
            carro: ocupada ? Carro.defaultValues() : null,
            codigoVaga: "$letra${j + 1}",
            data: ocupada ? "01/04/2026" : "",
            inicio: ocupada ? "14:00" : "",
            donoCarro: ocupada ? "Cliente VIP" : "",

            vagaPreferencial: true,
            temCadastro: true,
            valorHora: 10.0,
          );
        });
//Revisar aqui depois, talvez seja necessário passar o id do estacionamento para a seção

        return Secao(0, letra, qtdVagas, qtdVagas ~/ 2,  1005, vagas: vagas);
      });

  Estacionamento.pucMinas()
    : id = 1006,
      //dados via api
      cep = "via api cep",
      rua = "via api cep",
      bairro = "via api cep",
      cidade = "via api cep",
      numero = "via api cep",

      cnpjProprietario = "XXXXXXXXX/XXXX",
      nome = "PUC Minas - Coração Eucarístico",
      nomeDono = "PUC Minas",
      logoEstacionamento =
          "https://upload.wikimedia.org/wikipedia/commons/thumb/3/34/Brasao-pucminas-versao-2025.png/500px-Brasao-pucminas-versao-2025.png",
      latitude = -19.9227,
      longitude = -43.9923,
      preco = 0.00,
      secoes = List.generate(5, (i) {
        String letra = String.fromCharCode(65 + i); // A, B, C...
        int qtdVagas = 30 + Random().nextInt(40);
        int vagasOcupadas = Random().nextInt(qtdVagas);

        List<Vaga> vagas = List.generate(qtdVagas, (j) {
          bool ocupada = Random().nextBool();

          return Vaga(
            idVaga: j + 1,
            vagaOcupada: ocupada,
            carro: ocupada ? Carro.defaultValues() : null,
            codigoVaga: "$letra${j + 1}",
            data: ocupada ? "23/04/2026" : "",
            inicio: ocupada
                ? "${7 + Random().nextInt(12)}:${Random().nextInt(59).toString().padLeft(2, '0')}"
                : "",
            donoCarro: ocupada
                ? ["Aluno", "Professor", "Visitante", "Funcionário"][Random()
                      .nextInt(4)]
                : "",
            vagaPreferencial: Random().nextInt(10) < 2, // ~20%
            temCadastro: ocupada ? Random().nextBool() : false,
            valorHora: 4.5,
          );
        });
//Revisar aqui depois, talvez seja necessário passar o id do estacionamento para a seção

        return Secao(0, letra, qtdVagas, vagasOcupadas,  1006, vagas: vagas);
      });

}
