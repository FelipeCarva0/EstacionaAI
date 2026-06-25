import 'package:flutter/material.dart';

abstract class UserSession extends ChangeNotifier {
  static UserSession? _current;

  static UserSession? get current => _current;

  static void set(UserSession session) {
    _current = session;
  }

  static void clear() {
    _current = null;
  }

  static bool get isLoggedIn => _current != null;

  // Atributos comuns a todos
  String nome;
  String email;
  String telefone;
  String senha;

  UserSession({
    required this.nome,
    required this.email,
    required this.telefone,
    required this.senha,
  });

  void notify() => notifyListeners();

}