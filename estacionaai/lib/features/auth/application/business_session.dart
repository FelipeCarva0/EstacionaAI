import 'package:estacionaai/core/variables/app_globals.dart';
import 'package:estacionaai/features/auth/session/funcionario_session.dart';
import 'package:estacionaai/features/auth/session/proprietario.session.dart';
import 'package:estacionaai/features/auth/session/user_session.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estacionaai/shared/data/firebase/sync_firebase.dart';
import 'package:estacionaai/shared/models/funcionario.dart';
import 'package:estacionaai/shared/models/proprietario.dart';

typedef _BasicInfo = ({String nome, String email, String telefone});

class BusinessSession {
  BusinessSession._();

  static const funcionario = 'Funcionário';
  static const proprietario = 'Proprietário';

  static const _loggedInKey = 'business_logged_in';
  static const _emailKey = 'business_email';
  static const _nameKey = 'business_name';
  static const _phoneKey = 'business_phone';
  static const _accessTypeKey = 'business_access_type';
  static const _cnpjKey = 'business_cnpj';
  static const _birthDateKey = 'business_birth_date';
  // Persiste os IDs de estacionamento para restaurar a sessão sem nova query
  static const _estacionamentosKey = 'business_estacionamento_ids';

  static final ValueNotifier<Object?> profileNotifier =
      ValueNotifier<Object?>(null);

  static bool _loaded = false;

  static bool get isLoggedIn => profileNotifier.value != null;

  static Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;

    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(_loggedInKey) ?? false;

    if (isLoggedIn) {
      final profile = _profileFromPrefs(prefs);
      profileNotifier.value = profile;

      try {
        if (profile is Proprietario) {
          // Recupera IDs salvos no SharedPreferences
          final savedIds = prefs.getStringList(_estacionamentosKey) ?? [];
          final ids = savedIds.map((e) => int.tryParse(e) ?? 0).toList();

          UserSession.set(ProprietarioSession(
            nome: profile.nome,
            email: profile.email,
            telefone: profile.telefone,
            senha: profile.senha,
            dataNascimento: profile.dataNascimento,
            idEstacionamento: ids,
            cnpj: profile.cnpj,
          ));
        } else if (profile is Funcionario) {
          UserSession.set(FuncionarioSession(
            nome: profile.nome,
            email: profile.email,
            telefone: profile.telefone,
            senha: profile.senha,
            cnpjContratante: profile.cnpjContratante,
            idEstacionamento: profile.idEstacionamento,
            cpf: profile.cpf,
          ));
        }
      } catch (e) {
        // Em casos onde não há dados completos no prefs, apenas ignore
      }
    } else {
      profileNotifier.value = null;
    }

    _loaded = true;
  }

  static Future<Object> login({
    required Object perfil,
    required String tipoAcesso,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String email;

      String queryConsulta;
      List<Map> user;

      if (perfil is Proprietario) {
        email = perfil.email;
        queryConsulta =
            "SELECT * FROM proprietario WHERE proprietario.email = ? AND proprietario.senha = ?";
      } else if (perfil is Funcionario) {
        email = perfil.email;
        queryConsulta =
            "SELECT * FROM funcionario WHERE funcionario.email = ? AND funcionario.senha = ?";
      } else {
        throw ArgumentError('Tipo de perfil inválido');
      }

      if (perfil is Proprietario) {
        user = await database.db.rawQuery(queryConsulta, [
          perfil.email,
          perfil.senha,
        ]);

        final cnpj = user.first['cnpj'].toString();

        // ── Busca os IDs de estacionamento do proprietário ──────────────────
        // 1. Tenta localmente primeiro (mais rápido e funciona offline)
        final estRows = await database.db.rawQuery(
          'SELECT id FROM estacionamento WHERE cnpjProprietario = ?',
          [cnpj],
        );

        List<int> ids = estRows
            .map((e) => (e['id'] as int?) ?? 0)
            .where((id) => id != 0)
            .toList();

        // 2. Fallback: busca no Firebase se não encontrou nada localmente
        if (ids.isEmpty) {
          try {
            final remotos =
                await SyncFirebase().getEstacionamentosByCnpj(cnpj);
            ids = remotos
                .map((e) => int.tryParse(e['id']?.toString() ?? '') ?? 0)
                .where((id) => id != 0)
                .toList();
          } catch (e) {
            debugPrint('Erro ao buscar estacionamentos no Firebase: $e');
          }
        }

        debugPrint('✅ IDs de estacionamento do proprietário $cnpj: $ids');

        // Persiste os IDs para restaurar a sessão sem nova query no próximo load()
        await prefs.setStringList(
          _estacionamentosKey,
          ids.map((e) => e.toString()).toList(),
        );

        UserSession.set(ProprietarioSession(
          nome: user.first['nome'],
          email: user.first['email'],
          telefone: user.first['telefone'],
          senha: user.first['senha'],
          dataNascimento:
              DateTime.tryParse(user.first['dataNascimento'] ?? '') ??
                  DateTime(2000),
          idEstacionamento: ids, // ← lista preenchida corretamente
          cnpj: cnpj,
        ));
      } else if (perfil is Funcionario) {
        user = await database.db.rawQuery(queryConsulta, [
          perfil.email,
          perfil.senha,
        ]);

        UserSession.set(FuncionarioSession(
          nome: user.first['nome'],
          email: user.first['email'],
          telefone: user.first['telefone'],
          senha: user.first['senha'],
          cnpjContratante: user.first['cnpjContratante'],
          idEstacionamento: user.first['idEstacionamento'],
          cpf: user.first['cpf'],
        ));
      }

      final normalizedEmail = _normalizeEmail(email, tipoAcesso);
      final previousEmail = prefs.getString(_emailKey);
      final previousAccessType = prefs.getString(_accessTypeKey);
      // ignore: unused_local_variable
      final shouldKeepProfileData =
          previousEmail == normalizedEmail && previousAccessType == tipoAcesso;

      await _saveProfile(prefs, perfil);
      await prefs.setBool(_loggedInKey, true);

      profileNotifier.value = perfil;
      _loaded = true;
    } catch (e) {
      debugPrint('\n\n\n\nErro: $e\n\n\n\n');
    }

    return perfil;
  }

  static Future<Proprietario> registerOwner({
    required String nome,
    required String email,
    required String senha,
    required String telefone,
    required String cnpj,
    required DateTime dataNascimento,
  }) async {
    final profile = Proprietario(
      nome: nome.trim(),
      email: _normalizeEmail(email, proprietario),
      senha: senha,
      cnpj: cnpj.trim(),
      dataNascimento: dataNascimento,
      telefone: telefone.trim(),
    );

    await updateProfile(profile);

    return profile;
  }

  static Future<Proprietario?> readProprietario(String cnpj) async {
    final normalizedCnpj = cnpj.trim();
    final rows = await database.db.rawQuery(
      "SELECT * FROM proprietario WHERE cnpj = ?",
      [normalizedCnpj],
    );

    if (rows.isNotEmpty) {
      return _proprietarioFromMap(rows.first);
    }

    final data = await SyncFirebase().getProprietario(normalizedCnpj);
    if (data == null) return null;

    return _proprietarioFromMap(data);
  }

  static Future<Proprietario?> readProprietarioFromFirebase(
      String cnpj) async {
    final data = await SyncFirebase().getProprietario(cnpj.trim());
    if (data == null) return null;

    return _proprietarioFromMap(data);
  }

  static Future<void> updateProfile(Object profile) async {
    await _updateProfileSqlite(profile);

    final prefs = await SharedPreferences.getInstance();
    await _saveProfile(prefs, profile);
    await prefs.setBool(_loggedInKey, true);

    profileNotifier.value = profile;
    _loaded = true;
    _syncCurrentUserSession(profile);
  }

  static Future<void> deleteProfile(Object profile) async {
    if (profile is Proprietario) {
      await database.db.rawDelete(
        "DELETE FROM proprietario WHERE cnpj = ?",
        [profile.cnpj],
      );

      await SyncFirebase().deleteProprietario(profile.cnpj);

      if (UserSession.current is ProprietarioSession &&
          (UserSession.current as ProprietarioSession).cnpj == profile.cnpj) {
        UserSession.clear();
      }
    }

    await logout();
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_loggedInKey, false);
    await prefs.remove(_estacionamentosKey); // limpa IDs ao sair

    profileNotifier.value = null;
    _loaded = true;
  }

  static Object copyWith(Object profile, {String? nome, String? telefone}) {
    if (profile is Proprietario) {
      return profile.copyWith(nome: nome, telefone: telefone);
    }

    if (profile is Funcionario) {
      return profile.copyWith(nome: nome, telefone: telefone);
    }

    throw ArgumentError('Tipo de perfil business inválido.');
  }

  static String nome(Object profile) => _getBasicInfo(profile).nome;

  static String email(Object profile) => _getBasicInfo(profile).email;

  static String telefone(Object profile) => _getBasicInfo(profile).telefone;

  static String cnpj(Object profile) {
    if (profile is Proprietario) return profile.cnpj;
    return '';
  }

  static String tipoAcesso(Object profile) {
    return profile is Proprietario ? proprietario : funcionario;
  }

  static Future<void> _saveProfile(
    SharedPreferences prefs,
    Object profile,
  ) async {
    final info = _getBasicInfo(profile);

    await prefs.setString(_emailKey, info.email);
    await prefs.setString(_nameKey, info.nome);
    await prefs.setString(_phoneKey, info.telefone);
    await prefs.setString(_accessTypeKey, tipoAcesso(profile));

    if (profile is Proprietario) {
      await prefs.setString(_cnpjKey, profile.cnpj);
      await prefs.setString(
        _birthDateKey,
        profile.dataNascimento.toIso8601String(),
      );
    }
  }

  static Proprietario _proprietarioFromMap(Map<dynamic, dynamic> data) {
    return Proprietario(
      cnpj: data['cnpj']?.toString() ?? '',
      nome: data['nome']?.toString() ?? '',
      dataNascimento: DateTime.tryParse(
                data['dataNascimento']?.toString() ?? '',
              ) ??
          DateTime(2000),
      email: data['email']?.toString() ?? '',
      telefone: data['telefone']?.toString() ?? '',
      senha: data['senha']?.toString() ?? '',
    );
  }

  static Future<void> _updateProfileSqlite(Object profile) async {
    if (profile is Proprietario) {
      final email = profile.email.trim();
      final senha = profile.senha;

      await database.db.rawUpdate(
        '''UPDATE proprietario
           SET nome = ?,
               dataNascimento = ?,
               email = CASE WHEN ? = '' THEN email ELSE ? END,
               telefone = ?,
               senha = CASE WHEN ? = '' THEN senha ELSE ? END
           WHERE cnpj = ?''',
        [
          profile.nome.trim(),
          profile.dataNascimento.toIso8601String(),
          email,
          email,
          profile.telefone.trim(),
          senha,
          senha,
          profile.cnpj,
        ],
      );

      final data = {
        'cnpj': profile.cnpj,
        'nome': profile.nome.trim(),
        'dataNascimento': profile.dataNascimento.toIso8601String(),
        'email': email,
        'telefone': profile.telefone.trim(),
      };

      if (senha.isNotEmpty) {
        data['senha'] = senha;
      }

      await SyncFirebase().updateProprietario(data);
      return;
    }

    if (profile is Funcionario) {
      final email = profile.email.trim();
      final senha = profile.senha;

      await database.db.rawUpdate(
        '''UPDATE funcionario
           SET nome = ?,
               email = CASE WHEN ? = '' THEN email ELSE ? END,
               telefone = ?,
               senha = CASE WHEN ? = '' THEN senha ELSE ? END
           WHERE cpf = ?''',
        [
          profile.nome.trim(),
          email,
          email,
          profile.telefone.trim(),
          senha,
          senha,
          profile.cpf,
        ],
      );
    }
  }

  static void _syncCurrentUserSession(Object profile) {
    final current = UserSession.current;

    if (profile is Proprietario &&
        current is ProprietarioSession &&
        current.cnpj == profile.cnpj) {
      current.nome = profile.nome;
      current.email = profile.email.isEmpty ? current.email : profile.email;
      current.telefone = profile.telefone;
      if (profile.senha.isNotEmpty) {
        current.senha = profile.senha;
      }
      current.notify();
      return;
    }

    if (profile is Funcionario &&
        current is FuncionarioSession &&
        current.cpf == profile.cpf) {
      current.nome = profile.nome;
      current.email = profile.email.isEmpty ? current.email : profile.email;
      current.telefone = profile.telefone;
      if (profile.senha.isNotEmpty) {
        current.senha = profile.senha;
      }
      current.notify();
    }
  }

  static _BasicInfo _getBasicInfo(Object profile) {
    return switch (profile) {
      Proprietario(:final nome, :final email, :final telefone) => (
          nome: nome,
          email: email,
          telefone: telefone,
        ),
      Funcionario(:final nome, :final email, :final telefone) => (
          nome: nome,
          email: email,
          telefone: telefone,
        ),
      _ => (nome: '', email: '', telefone: ''),
    };
  }

  static Object _profileFromPrefs(SharedPreferences prefs) {
    final tipoAcesso = prefs.getString(_accessTypeKey) ?? funcionario;
    final email = prefs.getString(_emailKey) ?? _defaultEmail(tipoAcesso);
    final nome = prefs.getString(_nameKey) ?? _buildNameFromEmail(email);

    return _createProfile(
      tipoAcesso: tipoAcesso,
      nome: nome,
      email: email,
      telefone: prefs.getString(_phoneKey) ?? '',
      cnpj: prefs.getString(_cnpjKey) ?? '',
      dataNascimento: _birthDateFromPrefs(prefs),
    );
  }

  static Object _createProfile({
    required String tipoAcesso,
    required String nome,
    required String email,
    required String telefone,
    String cnpj = '',
    DateTime? dataNascimento,
  }) {
    if (tipoAcesso == proprietario) {
      return Proprietario(
        nome: nome,
        email: email,
        senha: '',
        cnpj: cnpj,
        dataNascimento: dataNascimento ?? _defaultBirthDate(),
        telefone: telefone,
      );
    }

    return Funcionario(
      nome: nome,
      email: email,
      senha: '',
      telefone: telefone,
      idEstacionamento: 0,
      cpf: "",
      cnpjContratante: "",
    );
  }

  static String _normalizeEmail(String email, String tipoAcesso) {
    final trimmedEmail = email.trim();
    return trimmedEmail.isEmpty ? _defaultEmail(tipoAcesso) : trimmedEmail;
  }

  static String _defaultEmail(String tipoAcesso) {
    return tipoAcesso == proprietario
        ? 'proprietario@estacionaai.com'
        : 'funcionario@estacionaai.com';
  }

  static DateTime _birthDateFromPrefs(SharedPreferences prefs) {
    final rawBirthDate = prefs.getString(_birthDateKey);
    if (rawBirthDate == null || rawBirthDate.isEmpty) {
      return _defaultBirthDate();
    }

    return DateTime.tryParse(rawBirthDate) ?? _defaultBirthDate();
  }

  static DateTime _defaultBirthDate() => DateTime(2000);

  static String _buildNameFromEmail(String email) {
    final localPart = email.split('@').first.trim();
    final readableName = localPart
        .replaceAll(RegExp(r'[._-]+'), ' ')
        .split(' ')
        .where((part) => part.trim().isNotEmpty)
        .map(_capitalize)
        .join(' ');

    return readableName.isEmpty ? 'Usuário' : readableName;
  }

  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }
}