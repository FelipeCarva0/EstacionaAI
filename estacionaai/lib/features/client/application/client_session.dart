import 'dart:convert';
import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:estacionaai/features/auth/session/cliente_session.dart';
import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';
import 'package:estacionaai/shared/models/carro.dart';
import 'package:estacionaai/shared/models/cliente.dart';

class ClientSession {
  ClientSession._();

  static const _clientsDataKey = 'clients_data';
  static const _activeEmailKey = 'logged_in_email';

  static final ValueNotifier<Cliente?> profileNotifier =
      ValueNotifier<Cliente?>(null);

  static bool _loaded = false;

  static bool get isLoggedIn => profileNotifier.value != null;

  static Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;

    final prefs = await SharedPreferences.getInstance();
    final activeEmail = prefs.getString(_activeEmailKey);

    if (activeEmail != null && activeEmail.isNotEmpty) {
      // Tenta recuperar o perfil do SQLite/Firebase
      final cliente = await readProfile(activeEmail);

      if (cliente != null) {
        profileNotifier.value = cliente;

        // Restaura a sessão do usuário para uso em UserSession.current
        UserSession.set(
          ClienteSession(
            nome: cliente.nome,
            email: cliente.email,
            telefone: cliente.telefone,
            senha: cliente.senha,
            dataNascimento: cliente.dataNascimento,
            ehPreferencial: cliente.ehPreferencial,
            tipoPreferencial: cliente.tipoPreferencial,
            carros: cliente.carros,
          ),
        );
      } else {
        profileNotifier.value = null;
      }
    } else {
      profileNotifier.value = null;
    }

    _loaded = true;
  }

static Future<Cliente> login(Cliente profile) async {
  final emailNorm = _normalizeEmail(profile.email);

  // 1. Tenta SQLite primeiro
  var userRows = await database.db.rawQuery(
    "SELECT * FROM cliente WHERE email = ? AND senha = ?",
    [emailNorm, profile.senha],
  );

  // 2. ✅ Fallback: busca no Firebase se não achou localmente
  if (userRows.isEmpty) {
    final data = await SyncFirebase().getCliente(emailNorm);

    if (data == null || data['senha'] != profile.senha) {
      throw Exception('Credenciais inválidas');
    }

    // Salva localmente para próximos logins ficarem no cache
    await database.db.rawInsert(
      '''INSERT OR REPLACE INTO cliente 
         (email, senha, nome, dataNascimento, ehPreferencial, tipoPreferencial, telefone)
         VALUES (?, ?, ?, ?, ?, ?, ?)''',
      [
        data['email'],
        data['senha'],
        data['nome'] ?? '',
        data['dataNascimento'] ?? '',
        (data['ehPreferencial'] == true || data['ehPreferencial'] == 1) ? 1 : 0,
        data['tipoPreferencial'] ?? '',
        data['telefone'] ?? '',
      ],
    );

    // Rebusca para reutilizar o fluxo abaixo
    userRows = await database.db.rawQuery(
      "SELECT * FROM cliente WHERE email = ? AND senha = ?",
      [emailNorm, profile.senha],
    );
  }

  if (userRows.isEmpty) throw Exception('Credenciais inválidas');
    final userData = userRows.first;

    // 2. Busca carros pelo emailCliente
    final carRows = await database.db.rawQuery(
      "SELECT * FROM carro WHERE emailCliente = ?",
      [userData['email']],
    );

    final carros = carRows
        .map(
          (row) => Carro(
            placa: row['placa'].toString().toUpperCase(),
            modelo: row['modelo'].toString(),
            cor: row['cor']?.toString() ?? '',
            ano: int.tryParse(row['ano'].toString()) ?? 2020,
            emailCliente: row['emailCliente'].toString(),
          ),
        )
        .toList();

    // 3. Atenção: banco usa 'ehPreferencial' com P maiúsculo
    final bool ativo =
        userData['ehPreferencial'] == 1 || userData['ehPreferencial'] == '1';

    final clienteCompleto = Cliente(
      nome: userData['nome'].toString(),
      email: userData['email'].toString(),
      senha: userData['senha'].toString(),
      telefone: userData['telefone']?.toString() ?? '',
      dataNascimento:
          DateTime.tryParse(userData['dataNascimento']?.toString() ?? '') ??
          DateTime(2000),
      ehPreferencial: ativo,
      tipoPreferencial: userData['tipoPreferencial']?.toString() ?? '',
      carros: carros,
    );

    UserSession.set(
      ClienteSession(
        nome: clienteCompleto.nome,
        email: clienteCompleto.email,
        telefone: clienteCompleto.telefone,
        senha: clienteCompleto.senha,
        dataNascimento: clienteCompleto.dataNascimento,
        ehPreferencial: clienteCompleto.ehPreferencial,
        tipoPreferencial: clienteCompleto.tipoPreferencial,
        carros: carros,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _activeEmailKey,
      _normalizeEmail(clienteCompleto.email),
    );

    profileNotifier.value = clienteCompleto;
    _loaded = true;

    return clienteCompleto;
  }

  static Future<Cliente?> readProfile(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    final rows = await database.db.rawQuery(
      "SELECT * FROM cliente WHERE email = ?",
      [normalizedEmail],
    );

    if (rows.isNotEmpty) {
      return _clienteFromSqlite(rows.first);
    }

    final data = await SyncFirebase().getCliente(normalizedEmail);
    if (data == null) return null;

    return Cliente.fromJson(data);
  }

  static Future<void> updateProfile(Cliente profile) async {
    // Atualiza dados do cliente
    await database.db.rawUpdate(
      '''UPDATE cliente
       SET senha = ?,
           nome = ?,
           dataNascimento = ?,
           ehPreferencial = ?,
           tipoPreferencial = ?,
           telefone = ?
       WHERE email = ?''',
      [
        profile.senha,
        profile.nome.trim(),
        profile.dataNascimento.toIso8601String(),
        profile.ehPreferencial ? 1 : 0,
        profile.ehPreferencial ? profile.tipoPreferencial.trim() : '',
        profile.telefone.trim(),
        profile.email,
      ],
    );

    await SyncFirebase().updateCliente({
      'email': profile.email,
      'nome': profile.nome.trim(),
      'dataNascimento': profile.dataNascimento.toIso8601String(),
      'telefone': profile.telefone.trim(),
      'senha': profile.senha,
      'ehPreferencial': profile.ehPreferencial,
      'tipoPreferencial': profile.ehPreferencial
          ? profile.tipoPreferencial.trim()
          : '',
    });

    // Substitui todos os carros do cliente
    await database.db.rawDelete("DELETE FROM carro WHERE emailCliente = ?", [
      profile.email,
    ]);

    await SyncFirebase().deleteCarro(profile.email);

    for (final carro in profile.carros ?? []) {
      await database.db.rawInsert(
        '''INSERT OR REPLACE INTO carro (placa, modelo, cor, ano, emailCliente)
         VALUES (?, ?, ?, ?, ?)''',
        [
          carro.placa.toUpperCase(),
          carro.modelo,
          carro.cor,
          carro.ano,
          profile.email,
        ],
      );

      await SyncFirebase().insertCarro({
        'placa': carro.placa.toUpperCase(),
        'modelo': carro.modelo,
        'cor': carro.cor,
        'ano': carro.ano,
        'emailCliente': profile.email,
      });
    }

    profileNotifier.value = profile;
    final current = UserSession.current;
    if (current is ClienteSession && current.email == profile.email) {
      current.nome = profile.nome;
      current.telefone = profile.telefone;
      current.senha = profile.senha;
      current.ehPreferencial = profile.ehPreferencial;
      current.tipoPreferencial = profile.ehPreferencial
          ? profile.tipoPreferencial
          : '';
      current.carros = profile.carros;
      current.notify();
    } else {
      UserSession.current?.notify();
    }
  }

  static Future<void> deleteProfile(String email) async {
    final normalizedEmail = _normalizeEmail(email);

    await database.db.rawDelete("DELETE FROM cliente WHERE email = ?", [
      normalizedEmail,
    ]);

    await SyncFirebase().deleteCliente(normalizedEmail);

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_activeEmailKey) == normalizedEmail) {
      await prefs.remove(_activeEmailKey);
    }

    if (profileNotifier.value?.email == normalizedEmail) {
      profileNotifier.value = null;
    }

    if (UserSession.current is ClienteSession &&
        UserSession.current?.email == normalizedEmail) {
      UserSession.clear();
    }

    _loaded = true;
  }

  static Future<Cliente> register({
    required String nome,
    required String email,
    required String senha,
    required String telefone,
    required DateTime dataNascimento,
    required bool ehPreferencial,
    required String tipoPreferencial,
  }) async {
    final profile = Cliente(
      nome: nome.trim(),
      email: _normalizeEmail(email),
      senha: senha,
      telefone: telefone.trim(),
      dataNascimento: dataNascimento,
      ehPreferencial: ehPreferencial,
      tipoPreferencial: ehPreferencial ? tipoPreferencial.trim() : '',
      carros: const [],
    );

    await updateProfile(profile);

    // Após registrar, garanta que a sessão do usuário local seja criada
    // (updateProfile atualiza o perfil, mas pode não setar UserSession.current)
    UserSession.set(
      ClienteSession(
        nome: profile.nome,
        email: profile.email,
        telefone: profile.telefone,
        senha: profile.senha,
        dataNascimento: profile.dataNascimento,
        ehPreferencial: profile.ehPreferencial,
        tipoPreferencial: profile.tipoPreferencial,
        carros: profile.carros ?? [],
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _activeEmailKey,
      _normalizeEmail(profile.email),
    );

    profileNotifier.value = profile;
    _loaded = true;

    return profile;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeEmailKey);

    profileNotifier.value = null;
    _loaded = true;
  }

  static Map<String, Cliente> _loadAllClients(SharedPreferences prefs) {
    final rawData = prefs.getString(_clientsDataKey);
    if (rawData == null || rawData.isEmpty) return {};

    try {
      final decoded = jsonDecode(rawData) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, Cliente.fromJson(value)),
      );
    } catch (e) {
      return {};
    }
  }

  static Future<Cliente> _clienteFromSqlite(Map<String, Object?> row) async {
    final email = row['email'].toString();
    final carros = await _carrosByEmail(email);

    return Cliente(
      nome: row['nome']?.toString() ?? '',
      email: email,
      senha: row['senha']?.toString() ?? '',
      telefone: row['telefone']?.toString() ?? '',
      dataNascimento:
          DateTime.tryParse(row['dataNascimento']?.toString() ?? '') ??
          DateTime(2000),
      ehPreferencial:
          row['ehPreferencial'] == 1 || row['ehPreferencial'] == '1',
      tipoPreferencial: row['tipoPreferencial']?.toString() ?? '',
      carros: carros,
    );
  }

  static Future<List<Carro>> _carrosByEmail(String email) async {
    final rows = await database.db.rawQuery(
      "SELECT * FROM carro WHERE emailCliente = ?",
      [email],
    );

    if (rows.isEmpty) {
      // Firebase: busca na nuvem se não encontrou localmente
      final data = await SyncFirebase().getAllCarros();
      return data
          .where((c) => c['emailCliente'] == email)
          .map(
            (c) => Carro(
              placa: c['placa'].toString().toUpperCase(),
              modelo: c['modelo'].toString(),
              cor: c['cor']?.toString() ?? '',
              ano: int.tryParse(c['ano'].toString()) ?? 2020,
              emailCliente: c['emailCliente'].toString(),
            ),
          )
          .toList();
    }

    return rows
        .map(
          (row) => Carro(
            placa: row['placa'].toString().toUpperCase(),
            modelo: row['modelo'].toString(),
            cor: row['cor']?.toString() ?? '',
            ano: int.tryParse(row['ano'].toString()) ?? 2020,
            emailCliente: row['emailCliente'].toString(),
          ),
        )
        .toList();
  }

  static Future<void> _saveAllClients(
    SharedPreferences prefs,
    Map<String, Cliente> clients,
  ) async {
    final encoded = jsonEncode(
      clients.map((key, value) => MapEntry(key, value.toJson())),
    );
    await prefs.setString(_clientsDataKey, encoded);
  }

  static DateTime _defaultBirthDate() => DateTime(2000);

  static String _normalizeEmail(String email) {
    final trimmedEmail = email.trim();
    return trimmedEmail.isEmpty ? 'cliente@estacionaai.com' : trimmedEmail;
  }

  static String _buildNameFromEmail(String email) {
    final localPart = email.split('@').first.trim();
    final readableName = localPart
        .replaceAll(RegExp(r'[._-]+'), ' ')
        .split(' ')
        .where((part) => part.trim().isNotEmpty)
        .map(_capitalize)
        .join(' ');

    return readableName.isEmpty ? 'Cliente' : readableName;
  }

  static String _capitalize(String value) {
    if (value.isEmpty) return value;

    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }
}
