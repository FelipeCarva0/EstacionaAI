import 'dart:math';

class Carro {
  String placa;
  String modelo;
  String cor;
  int ano;
  String emailCliente; //chave estrangeira para associar o carro ao cliente

  Carro({
    required this.placa,
    required this.modelo,
    this.cor = '',
    this.ano = 2020,
    required this.emailCliente,
  });

  Carro.fromString(
    String placa,
    String modelo,
    String cor,
    String ano,
    String emailCliente,
  ) : this.placa = placa.toUpperCase(),
      this.modelo = modelo,
      this.cor = cor,
      ano = int.parse(ano),
      this.emailCliente = emailCliente;

  Carro.defaultValues()
    : placa = "XYZ-${1000 + Random().nextInt(9000)}",
      modelo = 'Toyota Corolla',
      cor = 'Prata',
      ano = 2020,
      emailCliente = '';

  Carro copyWith({
    String? placa,
    String? modelo,
    String? cor,
    int? ano,
    String? emailCliente,
  }) {
    return Carro(
      placa: placa ?? this.placa,
      modelo: modelo ?? this.modelo,
      cor: cor ?? this.cor,
      ano: ano ?? this.ano,
      emailCliente: emailCliente ?? this.emailCliente,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'placa': placa,
      'modelo': modelo,
      'ano': ano,
      'cor': cor,
      'emailCliente': emailCliente,
    };
  }

  factory Carro.fromJson(Map<String, dynamic> json) {
    return Carro(
      placa: _stringFromJson(json['placa']).toUpperCase(),
      modelo: _stringFromJson(json['modelo']),
      ano: _intFromJson(json['ano'], 2020),
      cor: _stringFromJson(json['cor']),
      emailCliente: _stringFromJson(json['emailCliente']),
    );
  }

  static String _stringFromJson(dynamic value) {
    return value?.toString().trim() ?? '';
  }

  static int _intFromJson(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }
}
