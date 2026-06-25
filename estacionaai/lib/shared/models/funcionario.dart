class Funcionario {
  String cpf; //credencial de login
  String nome;
  String email;
  String cnpjContratante;
  int idEstacionamento;
  String senha; //credencial de login
  String telefone;

  Funcionario({
    required this.cpf,
    required this.nome,
    required this.email,
    required this.cnpjContratante,
    required this.idEstacionamento,
    required this.senha,
    this.telefone = '',
  });

  Funcionario copyWith({
    String? cpf,
    String? nome,
    String? email,
    String? cnpjContratante,
    int? idEstacionamento,
    String? senha,
    String? telefone,
  }) {
    return Funcionario(
      cpf: cpf ?? this.cpf,
      nome: nome ?? this.nome,
      email: email ?? this.email,
      cnpjContratante: cnpjContratante ?? this.cnpjContratante,
      idEstacionamento: idEstacionamento ?? this.idEstacionamento,
      senha: senha ?? this.senha,
      telefone: telefone ?? this.telefone,
    );
  }
}
