import 'package:estacionaai/shared/data/database/db.dart';

final database = BancoSQLite();

Future<void> inicializarApp() async {
  await database.open();
}