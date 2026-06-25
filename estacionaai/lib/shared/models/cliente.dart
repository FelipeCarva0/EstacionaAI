import 'package:estacionaai/shared/models/carro.dart';

class Cliente {
  String email; //credencial de login
  String senha; //credencial de login
  String nome;
  DateTime dataNascimento;
  bool ehPreferencial;
  String tipoPreferencial;
  String telefone;
  
  List<Carro>? carros;

  Cliente({
    required this.nome,
    required this.email,
    required this.senha,
    this.telefone = '',
    required this.dataNascimento,
    required this.ehPreferencial,
    required this.tipoPreferencial,
    this.carros,
  });

  Cliente copyWith({
    String? nome,
    String? email,
    String? senha,
    String? telefone,
    DateTime? dataNascimento,
    bool? ehPreferencial,
    String? tipoPreferencial,
    List<Carro>? carros,
  }) {
    return Cliente(
      nome: nome ?? this.nome,
      email: email ?? this.email,
      senha: senha ?? this.senha,
      telefone: telefone ?? this.telefone,
      dataNascimento: dataNascimento ?? this.dataNascimento,
      ehPreferencial: ehPreferencial ?? this.ehPreferencial,
      tipoPreferencial: tipoPreferencial ?? this.tipoPreferencial,
      carros: carros ?? this.carros,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'email': email,
      'senha': senha,
      'telefone': telefone,
      'dataNascimento': dataNascimento.toIso8601String(),
      'ehPreferencial': ehPreferencial,
      'tipoPreferencial': tipoPreferencial,
      'carros': carros?.map((c) => c.toJson()).toList(),
    };
  }

  factory Cliente.fromJson(Map<String, dynamic> json) {
    return Cliente(
      nome: json['nome'] ?? '',
      email: json['email'] ?? '',
      senha: json['senha'] ?? '',
      telefone: json['telefone'] ?? '',
      dataNascimento: json['dataNascimento'] != null 
          ? DateTime.tryParse(json['dataNascimento']) ?? DateTime(2000)
          : DateTime(2000),
      ehPreferencial: json['ehPreferencial'] ?? false,
      tipoPreferencial: json['tipoPreferencial'] ?? '',
      carros: json['carros'] != null
          ? (json['carros'] as List).map((c) => Carro.fromJson(c)).toList()
          : [],
    );
  }

  factory Cliente.fromMap(Map map){
    return Cliente(
      nome: map["nome"] ?? '',
      email: map["email"] ?? '',
      senha: map["senha"] ?? '',
      telefone: map["telefone"] ?? '',
      dataNascimento: map["dataNascimento"] ?? '',
      ehPreferencial: map["ehPreferencial"] ?? '',
      tipoPreferencial: map["tipoPreferencial"] ?? '',
      carros: map["carros"] ?? '',
    );
  }

}
