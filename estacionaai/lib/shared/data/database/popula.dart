import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

Future<void> debugPopularBanco(Database db) async {

  // ── CLIENTES ─────────────────────────────────────────────────────────────────

  await db.rawInsert(
    'INSERT INTO cliente (email, senha, nome, dataNascimento, ehPreferencial, tipoPreferencial, telefone) VALUES (?, ?, ?, ?, ?, ?, ?)',
    ['joao.silva@email.com', '123456', 'João Silva', '1990-05-14', 0, '', '31991110001'],
  );

  await db.rawInsert(
    'INSERT INTO cliente (email, senha, nome, dataNascimento, ehPreferencial, tipoPreferencial, telefone) VALUES (?, ?, ?, ?, ?, ?, ?)',
    ['maria.souza@email.com', '123456', 'Maria Souza', '1985-08-22', 1, 'idoso', '31992220002'],
  );

  await db.rawInsert(
    'INSERT INTO cliente (email, senha, nome, dataNascimento, ehPreferencial, tipoPreferencial, telefone) VALUES (?, ?, ?, ?, ?, ?, ?)',
    ['carlos.lima@email.com', '123456', 'Carlos Lima', '2000-01-30', 1, 'deficiente', '31993330003'],
  );

  // ── CARROS ───────────────────────────────────────────────────────────────────

  await db.rawInsert(
    'INSERT INTO carro (placa, modelo, cor, ano, emailCliente) VALUES (?, ?, ?, ?, ?)',
    ['ABC1234', 'Fiat Uno', 'Branco', 2018, 'joao.silva@email.com'],
  );

  await db.rawInsert(
    'INSERT INTO carro (placa, modelo, cor, ano, emailCliente) VALUES (?, ?, ?, ?, ?)',
    ['DEF5678', 'Honda Civic', 'Prata', 2021, 'maria.souza@email.com'],
  );

  await db.rawInsert(
    'INSERT INTO carro (placa, modelo, cor, ano, emailCliente) VALUES (?, ?, ?, ?, ?)',
    ['GHI9012', 'VW Gol', 'Vermelho', 2019, 'carlos.lima@email.com'],
  );

  await db.rawInsert(
    'INSERT INTO carro (placa, modelo, cor, ano, emailCliente) VALUES (?, ?, ?, ?, ?)',
    ['JKL3456', 'Toyota Corolla', 'Preto', 2022, 'carlos.lima@email.com'],
  );

  await db.rawInsert(
    'INSERT INTO carro (placa, modelo, cor, ano, emailCliente) VALUES (?, ?, ?, ?, ?)',
    ['MNO7890', 'Chevrolet Onix', 'Cinza', 2023, 'carlos.lima@email.com'],
  );

  // ── CARTÕES ──────────────────────────────────────────────────────────────────

  await db.rawInsert(
    'INSERT INTO cartao (bandeira, numeroFinal, emailCliente) VALUES (?, ?, ?)',
    ['Visa', '1234', 'joao.silva@email.com'],
  );

  await db.rawInsert(
    'INSERT INTO cartao (bandeira, numeroFinal, emailCliente) VALUES (?, ?, ?)',
    ['Mastercard', '4372', 'carlos.lima@email.com'],
  );

  await db.rawInsert(
    'INSERT INTO cartao (bandeira, numeroFinal, emailCliente) VALUES (?, ?, ?)',
    ['Mastercard', '5678', 'maria.souza@email.com'],
  );

  // ── PROPRIETÁRIOS ────────────────────────────────────────────────────────────

  await db.rawInsert(
    'INSERT INTO proprietario (cnpj, nome, dataNascimento, email, telefone, senha) VALUES (?, ?, ?, ?, ?, ?)',
    ['12345678000195', 'Roberto Estacionamentos LTDA', '1975-03-10', 'roberto@estaciona.com', '3133334444', 'admin123'],
  );

  await db.rawInsert(
    'INSERT INTO proprietario (cnpj, nome, dataNascimento, email, telefone, senha) VALUES (?, ?, ?, ?, ?, ?)',
    ['98765432000188', 'Paula Park ME', '1980-11-05', 'paula@park.com', '3155556666', 'admin456'],
  );

  // ── ESTACIONAMENTOS ──────────────────────────────────────────────────────────

  await db.rawInsert(
    'INSERT INTO estacionamento (nome, cep, longitude, latitude, rua, bairro, cidade, numero, cnpjProprietario, preco, nomeDono, logoEstacionamento) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['Estaciona Center', '30130010', -43.9378, -19.9208, 'Av. Afonso Pena', 'Centro', 'Belo Horizonte', '1500', '12345678000195', 8.50, 'Roberto Estacionamentos LTDA', 'assets/logos/estaciona_center.png'],
  );

  await db.rawInsert(
    'INSERT INTO estacionamento (nome, cep, longitude, latitude, rua, bairro, cidade, numero, cnpjProprietario, preco, nomeDono, logoEstacionamento) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['Paula Park', '30140070', -43.9412, -19.9175, 'Rua da Bahia', 'Lourdes', 'Belo Horizonte', '320', '98765432000188', 6.00, 'Paula Park ME', 'assets/logos/paula_park.png'],
  );

  await db.rawInsert(
    'INSERT INTO estacionamento (nome, cep, longitude, latitude, rua, bairro, cidade, numero, cnpjProprietario, preco, nomeDono, logoEstacionamento) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['Roberto Park Savassi', '30130168', -43.9340, -19.9347, 'Rua Pernambuco', 'Savassi', 'Belo Horizonte', '870', '12345678000195', 10.00, 'Roberto Estacionamentos LTDA', 'assets/logos/estaciona_center.png'],
  );

  final todosEstacionamentos = await db.rawQuery('SELECT id FROM estacionamento ORDER BY id');
  final idEst1 = todosEstacionamentos[0]['id'] as int; // Estaciona Center
  final idEst2 = todosEstacionamentos[1]['id'] as int; // Paula Park
  final idEst3 = todosEstacionamentos[2]['id'] as int; // Roberto Park Savassi

  // ── SEÇÕES ───────────────────────────────────────────────────────────────────

  // Estaciona Center (idEst1) — 4 seções
  await db.rawInsert('INSERT INTO secao (nome, qtdVagas, vagasOcupadas, idEstacionamento) VALUES (?, ?, ?, ?)', ['A', 10, 3, idEst1]);
  await db.rawInsert('INSERT INTO secao (nome, qtdVagas, vagasOcupadas, idEstacionamento) VALUES (?, ?, ?, ?)', ['B', 8,  8, idEst1]);
  await db.rawInsert('INSERT INTO secao (nome, qtdVagas, vagasOcupadas, idEstacionamento) VALUES (?, ?, ?, ?)', ['C', 12, 5, idEst1]);
  await db.rawInsert('INSERT INTO secao (nome, qtdVagas, vagasOcupadas, idEstacionamento) VALUES (?, ?, ?, ?)', ['D', 10, 0, idEst1]);

  // Paula Park (idEst2) — 1 seção
  await db.rawInsert('INSERT INTO secao (nome, qtdVagas, vagasOcupadas, idEstacionamento) VALUES (?, ?, ?, ?)', ['A', 6, 1, idEst2]);

  // Roberto Park Savassi (idEst3) — 2 seções
  await db.rawInsert('INSERT INTO secao (nome, qtdVagas, vagasOcupadas, idEstacionamento) VALUES (?, ?, ?, ?)', ['A', 15, 7, idEst3]);
  await db.rawInsert('INSERT INTO secao (nome, qtdVagas, vagasOcupadas, idEstacionamento) VALUES (?, ?, ?, ?)', ['B', 15, 2, idEst3]);

  final todasSecoes = await db.rawQuery('SELECT id FROM secao ORDER BY id');
  final idSec1 = todasSecoes[0]['id'] as int; // Est1 - Seção A
  final idSec2 = todasSecoes[1]['id'] as int; // Est1 - Seção B
  final idSec3 = todasSecoes[2]['id'] as int; // Est1 - Seção C
  final idSec4 = todasSecoes[3]['id'] as int; // Est1 - Seção D
  final idSec5 = todasSecoes[4]['id'] as int; // Est2 - Seção A
  final idSec6 = todasSecoes[5]['id'] as int; // Est3 - Seção A
  final idSec7 = todasSecoes[6]['id'] as int; // Est3 - Seção B

  // ── VAGAS — Est1 Seção A (idSec1) — 10 vagas, 3 ocupadas ────────────────────
  // Padrão: A1, A2, A3, ... A10

  final idVagaEst1SecA1 = await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A1', 1, 0, idSec1, '10/05/2025', '08:00', 'João Silva', 1, 8.50, 'ABC1234'],
  );

  final idVagaEst1SecA2 = await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A2', 1, 0, idSec1, '15/05/2025', '10:00', 'Carlos Lima', 1, 8.50, 'JKL3456'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A3', 1, 1, idSec1, '13/05/2025', '11:00', 'João Silva', 1, 8.50, 'ABC1234'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A4', 0, 1, idSec1, '', '', '', 0, 8.50, null],
  );

  for (int i = 5; i <= 10; i++) {
    await db.rawInsert(
      'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      ['A$i', 0, 0, idSec1, '', '', '', 0, 8.50, null],
    );
  }

  // ── VAGAS — Est1 Seção B (idSec2) — 8 vagas, 8 ocupadas (lotada) ────────────
  // Padrão: B1, B2, B3, ... B8

  final idVagaEst1SecB1 = await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B1', 1, 0, idSec2, '11/05/2025', '14:00', 'Maria Souza', 1, 8.50, 'DEF5678'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B2', 1, 0, idSec2, '13/05/2025', '07:30', 'Carlos Lima', 1, 8.50, 'MNO7890'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B3', 1, 0, idSec2, '13/05/2025', '09:15', 'Visitante Avulso', 0, 8.50, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B4', 1, 1, idSec2, '13/05/2025', '10:00', 'Carlos Lima', 1, 8.50, 'GHI9012'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B5', 1, 0, idSec2, '13/05/2025', '11:00', 'João Silva', 1, 8.50, 'ABC1234'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B6', 1, 0, idSec2, '13/05/2025', '12:30', 'Visitante Avulso', 0, 8.50, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B7', 1, 0, idSec2, '13/05/2025', '13:45', 'Carlos Lima', 1, 8.50, 'GHI9012'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B8', 1, 0, idSec2, '13/05/2025', '15:00', 'Visitante Avulso', 0, 8.50, null],
  );

  // ── VAGAS — Est1 Seção C (idSec3) — 12 vagas, 5 ocupadas ────────────────────
  // Padrão: C1, C2, C3, ... C12

  final idVagaEst1SecC1 = await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['C1', 1, 1, idSec3, '12/05/2025', '09:30', 'Carlos Lima', 1, 8.50, 'GHI9012'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['C2', 1, 0, idSec3, '14/05/2025', '11:00', 'João Silva', 1, 8.50, 'ABC1234'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['C3', 1, 0, idSec3, '14/05/2025', '13:45', 'Visitante Avulso', 0, 8.50, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['C4', 1, 1, idSec3, '14/05/2025', '08:00', 'Maria Souza', 1, 8.50, 'DEF5678'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['C5', 1, 0, idSec3, '14/05/2025', '09:00', 'Carlos Lima', 1, 8.50, 'JKL3456'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['C6', 0, 1, idSec3, '', '', '', 0, 8.50, null],
  );

  for (int i = 7; i <= 12; i++) {
    await db.rawInsert(
      'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      ['C$i', 0, 0, idSec3, '', '', '', 0, 8.50, null],
    );
  }

  // ── VAGAS — Est1 Seção D (idSec4) — 10 vagas, completamente vazia ────────────
  // Padrão: D1, D2, D3, ... D10

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['D1', 0, 1, idSec4, '', '', '', 0, 8.50, null],
  );

  for (int i = 2; i <= 10; i++) {
    await db.rawInsert(
      'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      ['D$i', 0, 0, idSec4, '', '', '', 0, 8.50, null],
    );
  }

  // ── VAGAS — Est2 Seção A — Paula Park (idSec5) — 6 vagas, 1 ocupada ─────────
  // Padrão: A1, A2, A3, ... A6

  final idVagaEst2SecA1 = await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A1', 1, 1, idSec5, '12/05/2025', '09:30', 'Carlos Lima', 1, 6.00, 'GHI9012'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A2', 0, 0, idSec5, '', '', '', 0, 6.00, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A3', 0, 1, idSec5, '', '', '', 0, 6.00, null],
  );

  for (int i = 4; i <= 6; i++) {
    await db.rawInsert(
      'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      ['A$i', 0, 0, idSec5, '', '', '', 0, 6.00, null],
    );
  }

  // ── VAGAS — Est3 Seção A — Roberto Park Savassi (idSec6) — 15 vagas, 7 ocupadas
  // Padrão: A1, A2, A3, ... A15

  final idVagaEst3SecA1 = await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A1', 1, 0, idSec6, '16/05/2025', '08:00', 'João Silva', 1, 10.00, 'ABC1234'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A2', 1, 0, idSec6, '16/05/2025', '08:00', 'Carlos Lima', 1, 10.00, 'GHI9012'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A3', 1, 1, idSec6, '16/05/2025', '08:00', 'Maria Souza', 1, 10.00, 'DEF5678'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A4', 1, 0, idSec6, '16/05/2025', '08:00', 'Visitante Avulso', 0, 10.00, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A5', 1, 0, idSec6, '16/05/2025', '08:00', 'Visitante Avulso', 0, 10.00, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A6', 1, 0, idSec6, '16/05/2025', '08:00', 'Carlos Lima', 1, 10.00, 'JKL3456'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A7', 1, 0, idSec6, '16/05/2025', '08:00', 'Visitante Avulso', 0, 10.00, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A8', 0, 0, idSec6, '', '', '', 0, 10.00, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['A9', 0, 1, idSec6, '', '', '', 0, 10.00, null],
  );

  for (int i = 10; i <= 15; i++) {
    await db.rawInsert(
      'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      ['A$i', 0, i == 14 ? 1 : 0, idSec6, '', '', '', 0, 10.00, null],
    );
  }

  // ── VAGAS — Est3 Seção B — Roberto Park Savassi (idSec7) — 15 vagas, 2 ocupadas
  // Padrão: B1, B2, B3, ... B15

  final idVagaEst3SecB1 = await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B1', 1, 0, idSec7, '17/05/2025', '10:30', 'Carlos Lima', 1, 10.00, 'MNO7890'],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B2', 1, 0, idSec7, '17/05/2025', '10:30', 'Visitante Avulso', 0, 10.00, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B3', 0, 0, idSec7, '', '', '', 0, 10.00, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B4', 0, 0, idSec7, '', '', '', 0, 10.00, null],
  );

  await db.rawInsert(
    'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['B5', 0, 1, idSec7, '', '', '', 0, 10.00, null],
  );

  for (int i = 6; i <= 15; i++) {
    await db.rawInsert(
      'INSERT INTO vaga (codigoVaga, vagaOcupada, vagaPreferencial, idSecao, data, inicio, donoCarro, temCadastro, valorHora, placaCarro) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      ['B$i', 0, 0, idSec7, '', '', '', 0, 10.00, null],
    );
  }

  // ── ESTADIAS ─────────────────────────────────────────────────────────────────

  // João Silva — ABC1234
  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-001', 'ABC1234', idVagaEst1SecA1, idEst1, 17.00, 'cartao', '08:00', '10:00', '2025-05-10', '2025-05-10', 1],
  );

  // Maria Souza — DEF5678
  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-002', 'DEF5678', idVagaEst1SecB1, idEst1, 12.00, 'pix', '14:00', null, '2025-05-11', null, 1],
  );

  // Carlos Lima — GHI9012 — histórico
  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-003', 'GHI9012', idVagaEst1SecA1, idEst1, 17.00, 'cartao', '09:00', '11:00', '2025-03-05', '2025-03-05', 1],
  );

  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-004', 'GHI9012', idVagaEst1SecC1, idEst1, 6.00, 'dinheiro', '09:30', '10:30', '2025-03-20', '2025-03-20', 1],
  );

  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-005', 'GHI9012', idVagaEst1SecA2, idEst1, 25.50, 'cartao', '07:30', '10:30', '2025-04-10', '2025-04-10', 1],
  );

  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-006', 'GHI9012', idVagaEst1SecC1, idEst1, 12.00, 'pix', '13:00', '15:00', '2025-04-28', '2025-04-28', 1],
  );

  // Carlos Lima — GHI9012 — futuras
  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-007', 'GHI9012', idVagaEst1SecA2, idEst1, 0.00, 'cartao', '08:00', null, '2026-05-25', null, 1],
  );

  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-008', 'GHI9012', idVagaEst1SecC1, idEst1, 0.00, 'pix', '14:00', null, '2026-06-03', null, 1],
  );

  // Carlos Lima — JKL3456 — histórico
  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-009', 'JKL3456', idVagaEst1SecB1, idEst1, 34.00, 'cartao', '06:00', '10:00', '2025-02-14', '2025-02-14', 1],
  );

  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-010', 'JKL3456', idVagaEst1SecA1, idEst1, 17.00, 'pix', '12:00', '14:00', '2025-03-30', '2025-03-30', 1],
  );

  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-011', 'JKL3456', idVagaEst1SecC1, idEst1, 18.00, 'dinheiro', '08:00', '11:00', '2025-05-02', '2025-05-02', 1],
  );

  // Carlos Lima — JKL3456 — futuras
  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-012', 'JKL3456', idVagaEst1SecA1, idEst1, 0.00, 'cartao', '07:00', null, '2026-05-22', null, 1],
  );

  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-013', 'JKL3456', idVagaEst1SecB1, idEst1, 0.00, 'pix', '09:00', null, '2026-07-10', null, 1],
  );

  // Carlos Lima — MNO7890 — histórico
  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-014', 'MNO7890', idVagaEst1SecA2, idEst1, 8.50, 'pix', '11:00', '12:00', '2025-04-05', '2025-04-05', 1],
  );

  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-015', 'MNO7890', idVagaEst1SecC1, idEst1, 12.00, 'cartao', '15:00', '17:00', '2025-05-08', '2025-05-08', 1],
  );

  // Carlos Lima — MNO7890 — futura
  await db.rawInsert(
    'INSERT INTO estadia (id, placaCarro, idVaga, idEstacionamento, valor, formaPagamento, horarioEntrada, horarioSaida, dataEntrada, dataSaida, clienteCadastrado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    ['EST-016', 'MNO7890', idVagaEst1SecA1, idEst1, 0.00, 'dinheiro', '10:00', null, '2026-06-15', null, 1],
  );

  // ── FUNCIONÁRIOS ─────────────────────────────────────────────────────────────

  await db.rawInsert(
    'INSERT INTO funcionario (cpf, nome, email, cnpjContratante, idEstacionamento, senha, telefone) VALUES (?, ?, ?, ?, ?, ?, ?)',
    ['11122233344', 'Ana Ferreira',   'ana@estaciona.com',     '12345678000195', idEst1, 'func123', '31977778888'],
  );

  await db.rawInsert(
    'INSERT INTO funcionario (cpf, nome, email, cnpjContratante, idEstacionamento, senha, telefone) VALUES (?, ?, ?, ?, ?, ?, ?)',
    ['55566677788', 'Pedro Nunes',    'pedro@park.com',         '98765432000188', idEst2, 'func456', '31966669999'],
  );

  await db.rawInsert(
    'INSERT INTO funcionario (cpf, nome, email, cnpjContratante, idEstacionamento, senha, telefone) VALUES (?, ?, ?, ?, ?, ?, ?)',
    ['99988877766', 'Lucas Martins',  'lucas@estaciona.com',   '12345678000195', idEst1, 'func789', '31944445555'],
  );

  await db.rawInsert(
    'INSERT INTO funcionario (cpf, nome, email, cnpjContratante, idEstacionamento, senha, telefone) VALUES (?, ?, ?, ?, ?, ?, ?)',
    ['33344455566', 'Fernanda Costa', 'fernanda@estaciona.com', '12345678000195', idEst3, 'func321', '31933332222'],
  );

  debugPrint('✅ Banco populado com sucesso!');
}