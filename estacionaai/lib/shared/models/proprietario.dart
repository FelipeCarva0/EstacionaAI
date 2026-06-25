class Proprietario {
  String cnpj; //credencial de login
  String nome;
  DateTime dataNascimento;
  String email; 
  String telefone;
  String senha; //credencial de login

  List<int>? idEstacionamentos;
  
  Proprietario({
    required this.cnpj,
    required this.nome,
    required this.dataNascimento,
    required this.email,
    required this.telefone,
    required this.senha,
    this.idEstacionamentos,
  });

  Proprietario copyWith({
    String? cnpj,
    String? nome,
    DateTime? dataNascimento,
    String? email,
    String? telefone,
    String? senha,
    List<int>? idEstacionamentos,
  }) {
    return Proprietario(
      cnpj: cnpj ?? this.cnpj,
      nome: nome ?? this.nome,
      dataNascimento: dataNascimento ?? this.dataNascimento,
      email: email ?? this.email,
      telefone: telefone ?? this.telefone,
      senha: senha ?? this.senha,
      idEstacionamentos: idEstacionamentos ?? this.idEstacionamentos,
    );
  }
}
