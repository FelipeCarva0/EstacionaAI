import 'package:estacionaai/shared/models/carro.dart';

class Vaga {
  int idVaga;
  String codigoVaga;
  Carro? carro;
  String status;
  bool vagaOcupada;
  bool vagaPreferencial;
  String? idEstadiaAtiva;

  String data;
  String inicio;
  String donoCarro;
  bool temCadastro;
  double valorHora;
  int idSecao; //chave estrangeira para associar a vaga à seção

  // Construtor principal
  Vaga({
    required this.idVaga,
    this.status = '',
    required this.vagaOcupada,
    this.carro,
    required this.codigoVaga,
    required this.data,
    this.idEstadiaAtiva,
    required this.inicio,
    required this.donoCarro,
    this.vagaPreferencial = false,
    this.temCadastro = false,
    this.valorHora = 5.0,
    this.idSecao = 0,
  });

  // Construtor sem parâmetros (valores default)
  Vaga.defaultValues()
      : idVaga = 0,
        status = '',
        vagaOcupada = true,
        carro = Carro.defaultValues(),
        codigoVaga = 'A1',
        data = '31/03/2026',
        inicio = '13:08',
        donoCarro = 'João Silva',
        vagaPreferencial = false,
        temCadastro = true,
        valorHora = 5.0,
        idSecao = 0;

  Vaga copyWith({
    int? idVaga,
    String? codigoVaga,
    Carro? carro,
    String? status,
    bool? vagaOcupada,
    bool? vagaPreferencial,
    //String? data,
    String? data,
    String? inicio,
    String? donoCarro,
    bool? temCadastro,
    double? valorHora,
    int? idSecao,
    String? idEstadiaAtiva,
  }) {
    return Vaga(
      idVaga: idVaga ?? this.idVaga,
      codigoVaga: codigoVaga ?? this.codigoVaga,
      carro: carro ?? this.carro,
      status: status ?? this.status,
      vagaOcupada: vagaOcupada ?? this.vagaOcupada,
      vagaPreferencial: vagaPreferencial ?? this.vagaPreferencial,
      data: data ?? this.data,
      inicio: inicio ?? this.inicio,
      donoCarro: donoCarro ?? this.donoCarro,
      temCadastro: temCadastro ?? this.temCadastro,
      valorHora: valorHora ?? this.valorHora,
      idSecao: idSecao ?? this.idSecao,
      idEstadiaAtiva: idEstadiaAtiva ?? this.idEstadiaAtiva,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idVaga': idVaga,
      'codigoVaga': codigoVaga,
      'carro': carro?.toJson(),
      'status': status,
      'vagaOcupada': vagaOcupada,
      'vagaPreferencial': vagaPreferencial,
      'data': data,
      'inicio': inicio,
      'donoCarro': donoCarro,
      'temCadastro': temCadastro,
      'idEstadiaAtiva': idEstadiaAtiva,
      'valorHora': valorHora,
      'idSecao': idSecao,
    };
  }

  factory Vaga.fromJson(Map<String, dynamic> json) {
    return Vaga(
      idVaga: json['idVaga'] as int? ?? 0,
      codigoVaga: _stringFromJson(json['codigoVaga']),
      carro: json['carro'] != null
          ? Carro.fromJson(json['carro'] as Map<String, dynamic>)
          : null,
      status: _stringFromJson(json['status']),
      vagaOcupada: _boolFromJson(json['vagaOcupada'], false),
      vagaPreferencial: _boolFromJson(json['vagaPreferencial'], false),
      data: _stringFromJson(json['data']),
      inicio: _stringFromJson(json['inicio']),
      donoCarro: _stringFromJson(json['donoCarro']),
      temCadastro: _boolFromJson(json['temCadastro'], false),
      valorHora: _doubleFromJson(json['valorHora'], 5.0),
      idSecao: json['idSecao'] as int? ?? 0,
      idEstadiaAtiva: json['idEstadiaAtiva']?.toString(),
    );
  }

  // ──────────────────────────────────────────
  // Helpers de parsing (mesmo padrão do Carro)
  // ──────────────────────────────────────────

  static String _stringFromJson(dynamic value) {
    return value?.toString().trim() ?? '';
  }

  static bool _boolFromJson(dynamic value, bool fallback) {
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) return value.toLowerCase() == 'true';
    return fallback;
  }

  static double _doubleFromJson(dynamic value, double fallback) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? fallback;
    return fallback;
  }
}