import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pandelicia/models/coupon_model.dart';
import 'coupon_form_screen.dart';

class GestionarCuponesScreen extends StatelessWidget {
  const GestionarCuponesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestionar Cupones'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('cupones').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No has creado ningún cupón.'));
          }

          final cupones = snapshot.data!.docs
              .map((doc) => Coupon.fromFirestore(doc))
              .toList();

          return ListView.builder(
            itemCount: cupones.length,
            itemBuilder: (context, index) {
              final cupon = cupones[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: ListTile(
                  leading: Icon(
                    cupon.activo ? Icons.check_circle : Icons.cancel,
                    color: cupon.activo ? Colors.green : Colors.red,
                  ),
                  title: Text(cupon.id, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    cupon.tipo == 'porcentaje'
                      ? '${cupon.valor.toStringAsFixed(0)}% de descuento'
                      : 'S/ ${cupon.valor.toStringAsFixed(2)} de descuento',
                  ),
                  trailing: const Icon(Icons.edit),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => CouponFormScreen(coupon: cupon),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const CouponFormScreen(), // Crear cupón nuevo
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
