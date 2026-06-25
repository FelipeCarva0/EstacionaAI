import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';

class OwnerEstacionamentosStore extends ChangeNotifier {
  OwnerEstacionamentosStore._();

  static final OwnerEstacionamentosStore instance =
      OwnerEstacionamentosStore._();

  // Inicialmente vazio — dados devem vir do repositório/Firestore
  final List<Estacionamento> _estacionamentos = [];

  UnmodifiableListView<Estacionamento> get estacionamentos =>
      UnmodifiableListView(_estacionamentos);

  void add(Estacionamento estacionamento) {
    _estacionamentos.add(estacionamento);
    notifyListeners();
  }

  void update(int index, Estacionamento estacionamento) {
    _estacionamentos[index] = estacionamento;
    notifyListeners();
  }

  void removeAt(int index) {
    _estacionamentos.removeAt(index);
    notifyListeners();
  }

  void setAll(List<Estacionamento> lista) {
  _estacionamentos.clear();
  _estacionamentos.addAll(lista);
  notifyListeners();
}

}
