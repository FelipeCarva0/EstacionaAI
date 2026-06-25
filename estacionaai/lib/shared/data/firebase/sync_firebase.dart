import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sqflite/sqflite.dart';

class SyncFirebase {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  // =========================
  // SINCRONIZAR TODOS (fallback no open())
  // =========================
  Future<void> sincronizarProprietarios(Database db) async {
    try {
      final proprietarios = await db.query('proprietario');
      if (proprietarios.isEmpty) {
        print('Nenhum proprietário para sincronizar.');
        return;
      }
      for (final proprietario in proprietarios) {
        await firestore
            .collection('proprietarios')
            .doc(proprietario['cnpj'].toString())
            .set(Map<String, dynamic>.from(proprietario));
        print('Proprietário ${proprietario['cnpj']} enviado!');
      }
      print('✅ Sincronização concluída!');
    } catch (e) {
      print('❌ Erro ao sincronizar: $e');
    }
  }

  // ==========================================
  // PROPRIETARIO — chave: cnpj
  // ==========================================
  Future<void> insertProprietario(Map<String, dynamic> data) async {
    await firestore
        .collection('proprietarios')
        .doc(data['cnpj'].toString())
        .set(data);
    print('✅ Proprietário ${data['cnpj']} inserido!');
  }

  Future<void> updateProprietario(Map<String, dynamic> data) async {
    await firestore
        .collection('proprietarios')
        .doc(data['cnpj'].toString())
        .update(data);
    print('✅ Proprietário ${data['cnpj']} atualizado!');
  }

  Future<void> deleteProprietario(String cnpj) async {
    await firestore.collection('proprietarios').doc(cnpj).delete();
    print('✅ Proprietário $cnpj deletado!');
  }

  Future<Map<String, dynamic>?> getProprietario(String cnpj) async {
    final doc = await firestore.collection('proprietarios').doc(cnpj).get();
    return doc.exists ? doc.data() : null;
  }

  Future<List<Map<String, dynamic>>> getAllProprietarios() async {
    final snapshot = await firestore.collection('proprietarios').get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  // ==========================================
  // CLIENTE — chave: email
  // ==========================================
  Future<void> insertCliente(Map<String, dynamic> data) async {
    await firestore
        .collection('clientes')
        .doc(data['email'].toString())
        .set(data);
    print('✅ Cliente ${data['email']} inserido!');
  }

  Future<void> updateCliente(Map<String, dynamic> data) async {
    await firestore
        .collection('clientes')
        .doc(data['email'].toString())
        .update(data);
    print('✅ Cliente ${data['email']} atualizado!');
  }

  Future<void> deleteCliente(String email) async {
    await firestore.collection('clientes').doc(email).delete();
    print('✅ Cliente $email deletado!');
  }

  Future<Map<String, dynamic>?> getCliente(String email) async {
    final doc = await firestore.collection('clientes').doc(email).get();
    return doc.exists ? doc.data() : null;
  }

  Future<List<Map<String, dynamic>>> getAllClientes() async {
    final snapshot = await firestore.collection('clientes').get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  // ==========================================
  // CARRO — chave: placa
  // ==========================================
  Future<void> insertCarro(Map<String, dynamic> data) async {
    await firestore
        .collection('carros')
        .doc(data['placa'].toString())
        .set(data);
    print('✅ Carro ${data['placa']} inserido!');
  }

  Future<void> updateCarro(Map<String, dynamic> data) async {
    await firestore
        .collection('carros')
        .doc(data['placa'].toString())
        .update(data);
    print('✅ Carro ${data['placa']} atualizado!');
  }

  Future<void> deleteCarro(String placa) async {
    await firestore.collection('carros').doc(placa).delete();
    print('✅ Carro $placa deletado!');
  }

  Future<Map<String, dynamic>?> getCarro(String placa) async {
    final doc = await firestore.collection('carros').doc(placa).get();
    return doc.exists ? doc.data() : null;
  }

  Future<List<Map<String, dynamic>>> getAllCarros() async {
    final snapshot = await firestore.collection('carros').get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  // ==========================================
  // CARTAO — chave: id
  // ==========================================
  Future<void> insertCartao(Map<String, dynamic> data) async {
    await firestore.collection('cartoes').doc(data['id'].toString()).set(data);
    print('✅ Cartão ${data['id']} inserido!');
  }

  Future<void> updateCartao(Map<String, dynamic> data) async {
    await firestore
        .collection('cartoes')
        .doc(data['id'].toString())
        .update(data);
    print('✅ Cartão ${data['id']} atualizado!');
  }

  Future<void> deleteCartao(String id) async {
    await firestore.collection('cartoes').doc(id).delete();
    print('✅ Cartão $id deletado!');
  }

  Future<Map<String, dynamic>?> getCartao(String id) async {
    final doc = await firestore.collection('cartoes').doc(id).get();
    return doc.exists ? doc.data() : null;
  }

  Future<List<Map<String, dynamic>>> getAllCartoes() async {
    final snapshot = await firestore.collection('cartoes').get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  // ==========================================
  // ESTACIONAMENTO — chave: id
  // ==========================================
  Future<void> insertEstacionamento(Map<String, dynamic> data) async {
    await firestore
        .collection('estacionamentos')
        .doc(data['id'].toString())
        .set(data);
    print('✅ Estacionamento ${data['id']} inserido!');
  }

  Future<void> updateEstacionamento(Map<String, dynamic> data) async {
    await firestore
        .collection('estacionamentos')
        .doc(data['id'].toString())
        .update(data);
    print('✅ Estacionamento ${data['id']} atualizado!');
  }

  Future<void> deleteEstacionamento(String id) async {
    await firestore.collection('estacionamentos').doc(id).delete();
    print('✅ Estacionamento $id deletado!');
  }

  Future<Map<String, dynamic>?> getEstacionamento(String id) async {
    final doc = await firestore.collection('estacionamentos').doc(id).get();
    return doc.exists ? doc.data() : null;
  }

  Future<List<Map<String, dynamic>>> getAllEstacionamentos() async {
    final snapshot = await firestore.collection('estacionamentos').get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  Future<List<Map<String, dynamic>>> getEstacionamentosByCnpj(
    String cnpj,
  ) async {
    final snapshot = await firestore
        .collection('estacionamentos')
        .where('cnpjProprietario', isEqualTo: cnpj)
        .get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  // ==========================================
  // SECAO — chave: id
  // ==========================================
  Future<void> insertSecao(Map<String, dynamic> data) async {
    await firestore.collection('secoes').doc(data['id'].toString()).set(data);
    print('✅ Seção ${data['id']} inserida!');
  }

  Future<void> updateSecao(Map<String, dynamic> data) async {
    await firestore
        .collection('secoes')
        .doc(data['id'].toString())
        .update(data);
    print('✅ Seção ${data['id']} atualizada!');
  }

  Future<void> deleteSecao(String id) async {
    await firestore.collection('secoes').doc(id).delete();
    print('✅ Seção $id deletada!');
  }

  Future<Map<String, dynamic>?> getSecao(String id) async {
    final doc = await firestore.collection('secoes').doc(id).get();
    return doc.exists ? doc.data() : null;
  }

  Future<List<Map<String, dynamic>>> getSecoesByEstacionamento(
    int idEstacionamento,
  ) async {
    final snapshot = await firestore
        .collection('secoes')
        .where('idEstacionamento', isEqualTo: idEstacionamento)
        .get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  // ==========================================
  // VAGA — chave: id
  // ==========================================
  Future<void> insertVaga(Map<String, dynamic> data) async {
    await firestore.collection('vagas').doc(data['id'].toString()).set(data);
    print('✅ Vaga ${data['id']} inserida!');
  }

  Future<void> updateVaga(Map<String, dynamic> data) async {
    await firestore.collection('vagas').doc(data['id'].toString()).update(data);
    print('✅ Vaga ${data['id']} atualizada!');
  }

  Future<void> setVaga(Map<String, dynamic> data) async {
    await firestore
        .collection('vagas')
        .doc(data['id'].toString())
        .set(data, SetOptions(merge: true));
    print('✅ Vaga ${data['id']} salva!');
  }

  Future<void> deleteVaga(String id) async {
    await firestore.collection('vagas').doc(id).delete();
    print('✅ Vaga $id deletada!');
  }

  Future<Map<String, dynamic>?> getVaga(String id) async {
    final doc = await firestore.collection('vagas').doc(id).get();
    return doc.exists ? doc.data() : null;
  }

  Future<List<Map<String, dynamic>>> getVagasBySecao(int idSecao) async {
    final snapshot = await firestore
        .collection('vagas')
        .where('idSecao', isEqualTo: idSecao)
        .get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  // ==========================================
  // ESTADIA — chave: id (TEXT)
  // ==========================================
  Future<void> insertEstadia(Map<String, dynamic> data) async {
    await firestore.collection('estadias').doc(data['id'].toString()).set(data);
    print('✅ Estadia ${data['id']} inserida!');
  }

  Future<void> updateEstadia(Map<String, dynamic> data) async {
    await firestore.collection('estadias').doc(data['id'].toString()).update(data);
    print('✅ Estadia ${data['id']} atualizada!');
  }

  Future<void> deleteEstadia(String id) async {
    await firestore.collection('estadias').doc(id).delete();
    print('✅ Estadia $id deletada!');
  }

  Future<Map<String, dynamic>?> getEstadia(String id) async {
    final doc = await firestore.collection('estadias').doc(id).get();
    return doc.exists ? doc.data() : null;
  }

  Future<List<Map<String, dynamic>>> getEstadiasbyPlaca(String placa) async {
    final snapshot = await firestore
        .collection('estadias')
        .where('placaCarro', isEqualTo: placa)
        .get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  // ==========================================
  // FUNCIONARIO — chave: cpf
  // ==========================================
  Future<void> insertFuncionario(Map<String, dynamic> data) async {
    await firestore
        .collection('funcionarios')
        .doc(data['cpf'].toString())
        .set(data);
    print('✅ Funcionário ${data['cpf']} inserido!');
  }

  Future<void> updateFuncionario(Map<String, dynamic> data) async {
    await firestore
        .collection('funcionarios')
        .doc(data['cpf'].toString())
        .update(data);
    print('✅ Funcionário ${data['cpf']} atualizado!');
  }

  Future<void> deleteFuncionario(String cpf) async {
    await firestore.collection('funcionarios').doc(cpf).delete();
    print('✅ Funcionário $cpf deletado!');
  }

  Future<Map<String, dynamic>?> getFuncionario(String cpf) async {
    final doc = await firestore.collection('funcionarios').doc(cpf).get();
    return doc.exists ? doc.data() : null;
  }

  Future<List<Map<String, dynamic>>> getFuncionariosByEstacionamento(
    int idEstacionamento,
  ) async {
    final snapshot = await firestore
        .collection('funcionarios')
        .where('idEstacionamento', isEqualTo: idEstacionamento)
        .get();
    return snapshot.docs.map((d) => d.data()).toList();
  }
}
