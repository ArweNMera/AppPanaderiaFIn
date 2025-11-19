import 'package:flutter/material.dart';
import '../../models/producto_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProductoFormScreen extends StatefulWidget {
  final Producto? producto;

  const ProductoFormScreen({super.key, this.producto});

  @override
  State<ProductoFormScreen> createState() => _ProductoFormScreenState();
}

class _ProductoFormScreenState extends State<ProductoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nombreController;
  late TextEditingController _descripcionController;
  late TextEditingController _precioController;
  late TextEditingController _unitController; // <-- CAMPO AÑADIDO
  String? _categoriaSeleccionada;
  bool _isLoading = false;
  late bool _isNew;
  late bool _isOnSale;
  List<TextEditingController> _imageControllers = [];
  final List<String> _categorias = ['Panes', 'Postres', 'Bebidas', 'Especialidades', 'General'];

  @override
  void initState() {
    super.initState();
    _nombreController = TextEditingController(text: widget.producto?.nombre ?? '');
    _descripcionController = TextEditingController(text: widget.producto?.descripcion ?? '');
    _precioController = TextEditingController(text: widget.producto?.precio.toString() ?? '');
    _unitController = TextEditingController(text: widget.producto?.unit ?? 'unidad'); // <-- CAMPO AÑADIDO
    _categoriaSeleccionada = widget.producto?.categoria ?? _categorias.first;
    _isNew = widget.producto?.isNew ?? false;
    _isOnSale = widget.producto?.isOnSale ?? false;

    if (widget.producto != null && widget.producto!.imageUrls.isNotEmpty) {
      for (var url in widget.producto!.imageUrls) {
        _imageControllers.add(TextEditingController(text: url));
      }
    } else {
      _imageControllers.add(TextEditingController());
    }

    if (!_categorias.contains(_categoriaSeleccionada)) {
      _categorias.add(_categoriaSeleccionada!);
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    _unitController.dispose(); // <-- CAMPO AÑADIDO
    for (var controller in _imageControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _guardarProducto() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final List<String> imageUrls = _imageControllers
          .map((controller) => controller.text.trim())
          .where((url) => url.isNotEmpty)
          .toList();

      final producto = Producto(
        id: widget.producto?.id,
        nombre: _nombreController.text,
        descripcion: _descripcionController.text,
        precio: double.tryParse(_precioController.text) ?? 0.0,
        imageUrls: imageUrls,
        categoria: _categoriaSeleccionada!,
        isNew: _isNew,
        isOnSale: _isOnSale,
        unit: _unitController.text.trim(), // <-- CAMPO AÑADIDO
      );

      try {
        if (widget.producto == null) {
          await FirebaseFirestore.instance.collection('productos').add(producto.toFirestore());
        } else {
          await FirebaseFirestore.instance.collection('productos').doc(producto.id).update(producto.toFirestore());
        }
        if (mounted) Navigator.of(context).pop();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al guardar el producto: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildImageUrlsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('URLs de Imágenes', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _imageControllers.length,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _imageControllers[index],
                      decoration: InputDecoration(labelText: 'URL de Imagen ${index + 1}'),
                      keyboardType: TextInputType.url,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.remove_circle),
                    color: Colors.red,
                    onPressed: () {
                      setState(() {
                        if (_imageControllers.length > 1) {
                          _imageControllers[index].dispose();
                          _imageControllers.removeAt(index);
                        } else {
                          _imageControllers[index].clear();
                        }
                      });
                    },
                  )
                ],
              ),
            );
          },
        ),
        TextButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Añadir otra imagen'),
          onPressed: () {
            setState(() {
              _imageControllers.add(TextEditingController());
            });
          },
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.producto == null ? 'Agregar Producto' : 'Editar Producto'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isLoading ? null : _guardarProducto,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nombreController,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                      validator: (value) => value!.isEmpty ? 'El nombre es obligatorio' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _categoriaSeleccionada,
                      decoration: const InputDecoration(labelText: 'Categoría'),
                      items: _categorias.toSet().toList().map((String valor) {
                        return DropdownMenuItem<String>(value: valor, child: Text(valor));
                      }).toList(),
                      onChanged: (String? nuevoValor) {
                        setState(() {
                          _categoriaSeleccionada = nuevoValor;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descripcionController,
                      decoration: const InputDecoration(labelText: 'Descripción'),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    // --- PRECIO Y UNIDAD JUNTOS ---
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _precioController,
                            decoration: const InputDecoration(labelText: 'Precio (S/)'),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Requerido';
                              if (double.tryParse(value) == null) return 'Nro. inválido';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 1,
                          child: TextFormField(
                            controller: _unitController, // <-- CAMPO AÑADIDO
                            decoration: const InputDecoration(
                              labelText: 'Unidad',
                              helperText: 'ej. "unidad", "750g"',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Requerido';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    _buildImageUrlsList(),
                    
                    const SizedBox(height: 24),
                    Text('Etiquetas de Producto', style: Theme.of(context).textTheme.titleMedium),
                    SwitchListTile(
                      title: const Text('Producto Nuevo'),
                      value: _isNew,
                      onChanged: (bool value) => setState(() => _isNew = value),
                    ),
                    SwitchListTile(
                      title: const Text('Producto en Oferta'),
                      value: _isOnSale,
                      onChanged: (bool value) => setState(() => _isOnSale = value),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}