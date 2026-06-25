import 'package:estacionaai/features/auth/session/user_session.dart';

class FuncionarioSession extends UserSession {
  final String cpf;
  final String cnpjContratante;
  final int idEstacionamento;

  FuncionarioSession({
    required super.nome,
    required super.email,
    required super.telefone,
    required super.senha,
    required this.cnpjContratante,
    required this.idEstacionamento,
    required this.cpf,
  });
}