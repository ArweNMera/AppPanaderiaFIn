import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pandelicia/models/coupon_model.dart';

class CouponFormScreen extends StatefulWidget {
  final Coupon? coupon; // Si es nulo, es 'Crear'. Si no, es 'Editar'.

  const CouponFormScreen({super.key, this.coupon});

  @override
  State<CouponFormScreen> createState() => _CouponFormScreenState();
}

class _CouponFormScreenState extends State<CouponFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _idController;
  late TextEditingController _valorController;
  String _tipo = 'fijo';
  bool _activo = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController(text: widget.coupon?.id ?? '');
    _valorController = TextEditingController(text: widget.coupon?.valor.toString() ?? '');
    _tipo = widget.coupon?.tipo ?? 'fijo';
    _activo = widget.coupon?.activo ?? true;
  }

  @override
  void dispose() {
    _idController.dispose();
    _valorController.dispose();
    super.dispose();
  }

  Future<void> _guardarCupon() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final String id = _idController.text.toUpperCase().trim();
      final double valor = double.parse(_valorController.text);
      
      final couponData = {
        'tipo': _tipo,
        'valor': valor,
        'activo': _activo,
      };

      // Usamos el ID como documento para fácil búsqueda
      await FirebaseFirestore.instance.collection('cupones').doc(id).set(couponData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Cupón guardado!'), backgroundColor: Colors.green),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.coupon == null ? 'Crear Cupón' : 'Editar Cupón'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isLoading ? null : _guardarCupon,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _idController,
                      // El ID no se puede editar (solo crear)
                      readOnly: widget.coupon != null,
                      decoration: const InputDecoration(
                        labelText: 'Código del Cupón (ej. VERANO20)',
                        helperText: 'Este será el ID único. No se puede editar después.',
                      ),
                      validator: (value) => value!.isEmpty ? 'El código es obligatorio' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _tipo,
                      decoration: const InputDecoration(labelText: 'Tipo de Descuento'),
                      items: const [
                        DropdownMenuItem(value: 'fijo', child: Text('Monto Fijo (ej. S/ 10)')),
                        DropdownMenuItem(value: 'porcentaje', child: Text('Porcentaje (ej. 20%)')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _tipo = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _valorController,
                      decoration: InputDecoration(
                        labelText: _tipo == 'fijo' ? 'Valor (S/)' : 'Valor (%)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value!.isEmpty) return 'El valor es obligatorio';
                        if (double.tryParse(value) == null) return 'Debe ser un número';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Activo'),
                      subtitle: const Text('Los clientes pueden usar este cupón'),
                      value: _activo,
                      onChanged: (value) => setState(() => _activo = value),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
