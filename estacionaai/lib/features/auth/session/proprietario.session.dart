import 'package:estacionaai/features/auth/session/user_session.dart';

class ProprietarioSession extends UserSession {
  final String cnpj;
  final DateTime dataNascimento;
  final List<int>? idEstacionamento;

  ProprietarioSession({
    required super.nome,
    required super.email,
    required super.telefone,
    required super.senha,
    required this.dataNascimento,
    required this.idEstacionamento,
    required this.cnpj,
  });
}