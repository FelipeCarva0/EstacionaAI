import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:estacionaai/shared/models/carro.dart';

class ClienteSession extends UserSession {
  final DateTime dataNascimento;
  bool ehPreferencial;
  String tipoPreferencial;
  List<Carro>? carros;

  ClienteSession({
    required super.nome,
    required super.email,
    required super.telefone,
    required super.senha,
    required this.dataNascimento,
    required this.ehPreferencial,
    required this.tipoPreferencial,
    required this.carros,
  });

  static ClienteSession get current => UserSession.current as ClienteSession;

}