class Cartao {
  final int? id; // nullable pois é AUTOINCREMENT — null ao criar, preenchido após insert
  final String bandeira;
  final String numeroFinal;
  final String emailCliente;

  const Cartao({
    this.id,
    required this.bandeira,
    required this.numeroFinal,
    required this.emailCliente,
  });

  Cartao copyWith({
    int? id,
    String? bandeira,
    String? numeroFinal,
    String? emailCliente,
  }) {
    return Cartao(
      id: id ?? this.id,
      bandeira: bandeira ?? this.bandeira,
      numeroFinal: numeroFinal ?? this.numeroFinal,
      emailCliente: emailCliente ?? this.emailCliente,
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id, // não inclui id no insert (AUTOINCREMENT)
    'bandeira': bandeira,
    'numeroFinal': numeroFinal,
    'emailCliente': emailCliente,
  };

  factory Cartao.fromMap(Map<dynamic, dynamic> map) {
    return Cartao(
      id: map['id'] as int?,
      bandeira: map['bandeira']?.toString() ?? '',
      numeroFinal: map['numeroFinal']?.toString() ?? '',
      emailCliente: map['emailCliente']?.toString() ?? '',
    );
  }
}