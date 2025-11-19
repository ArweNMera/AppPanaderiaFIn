import 'package:cloud_firestore/cloud_firestore.dart';

class Coupon {
  final String id; // El código del cupón (ej. "VERANO20")
  final String tipo; // "fijo" o "porcentaje"
  final double valor;
  final bool activo;

  Coupon({
    required this.id,
    required this.tipo,
    required this.valor,
    required this.activo,
  });

  factory Coupon.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Coupon(
      id: doc.id,
      tipo: data['tipo'] ?? 'fijo',
      valor: (data['valor'] ?? 0.0).toDouble(),
      activo: data['activo'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'tipo': tipo,
      'valor': valor,
      'activo': activo,
    };
  }
}
