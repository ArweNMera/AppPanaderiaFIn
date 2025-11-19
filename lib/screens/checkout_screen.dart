import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import '../models/pedido_model.dart';
import '../utils/constants.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _direccionController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _notasController = TextEditingController();
  late TextEditingController _emailController;

  bool _isLoading = false;
  bool _isLoadingLocation = false;
  int _deliveryMethodIndex = 0;

  // Costo de envío fijo
  static const double _costoEnvio = 5.00;

  @override
  void initState() {
    super.initState();
    _inicializarDatosUsuario();
  }

  void _inicializarDatosUsuario() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    _emailController = TextEditingController(
      text: authProvider.user?.email ?? ''
    );
    
    _nombreController.text = authProvider.userName ?? 
                           authProvider.user?.displayName ?? '';
    
    _telefonoController.text = authProvider.userPhone ?? '';
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _direccionController.dispose();
    _telefonoController.dispose();
    _emailController.dispose();
    _notasController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    if (!mounted) return;
    
    setState(() => _isLoadingLocation = true);
    
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Los servicios de ubicación están desactivados. Actívalos para usar esta función.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Los permisos de ubicación son necesarios para autocompletar tu dirección.');
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Los permisos de ubicación están denegados permanentemente. Actívalos manualmente en la configuración de tu dispositivo.');
      } 

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high
      );
      
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude, 
        position.longitude
      );

      if (placemarks.isNotEmpty) {
        Placemark placemark = placemarks.first;
        String address = [
          placemark.street,
          placemark.subLocality,
          placemark.locality,
        ].where((part) => part != null && part.isNotEmpty).join(', ');
        
        _direccionController.text = address.isNotEmpty 
            ? address 
            : 'Ubicación detectada (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})';
      } else {
        throw Exception('No se pudo encontrar una dirección desde tu ubicación.');
      }
    } catch (e) {
      _mostrarError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  void _mostrarError(String mensaje) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(mensaje)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _mostrarExito(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(mensaje)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String? _validarNombre(String? value) {
    if (value == null || value.isEmpty) {
      return 'Por favor, ingresa tu nombre completo';
    }
    if (value.length < 3) {
      return 'El nombre debe tener al menos 3 caracteres';
    }
    return null;
  }

  String? _validarTelefono(String? value) {
    if (value == null || value.isEmpty) {
      return 'Por favor, ingresa tu teléfono';
    }
    final regex = RegExp(r'^[0-9+]{9,15}$');
    if (!regex.hasMatch(value)) {
      return 'Ingresa un número de teléfono válido';
    }
    return null;
  }

  String? _validarDireccion(String? value) {
    final isDelivery = _deliveryMethodIndex == 0;
    if (isDelivery && (value == null || value.isEmpty)) {
      return 'Por favor, ingresa tu dirección de entrega';
    }
    if (value != null && value.length < 10) {
      return 'La dirección debe ser más específica';
    }
    return null;
  }

  Future<void> _realizarPedido() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    final isDelivery = _deliveryMethodIndex == 0;
    if (isDelivery && _direccionController.text.isEmpty) {
      _mostrarError('Por favor, ingresa tu dirección de entrega.');
      return;
    }

    if (!mounted) return;
    setState(() => _isLoading = true);
    
    final cart = Provider.of<CartProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.uid;

    if (userId == null) {
      _mostrarError('Error: Usuario no identificado. Inicia sesión nuevamente.');
      setState(() => _isLoading = false);
      return;
    }

    if (cart.items.isEmpty) {
      _mostrarError('Tu carrito está vacío.');
      setState(() => _isLoading = false);
      return;
    }

    try {
      // Calcular el total final incluyendo el costo de envío si es delivery
      final totalFinal = cart.totalPrice + (isDelivery ? _costoEnvio : 0);
      
      final nuevoPedido = Pedido(
        nombreCliente: _nombreController.text.trim(),
        telefonoCliente: _telefonoController.text.trim(),
        deliveryMethod: isDelivery ? 'delivery' : 'pickup',
        direccionCliente: isDelivery ? _direccionController.text.trim() : null,
        productos: cart.items.values.toList(),
        total: totalFinal,
        fecha: DateTime.now(),
        estado: 'Pendiente',
        clienteId: userId,
        couponCode: cart.appliedCoupon?.id,
        discount: cart.discount,
      );

      await FirebaseFirestore.instance
          .collection('pedidos')
          .add(nuevoPedido.toFirestore());
      
      cart.clearCart();

      if (mounted) {
        _mostrarExito('¡Pedido realizado con éxito! Te contactaremos pronto.');
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (error) {
      if (mounted) {
        _mostrarError('Error al realizar el pedido: $error');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildResumenPago(CartProvider cart) {
    final isDelivery = _deliveryMethodIndex == 0;
    final totalConEnvio = cart.totalPrice + (isDelivery ? _costoEnvio : 0);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildPriceRow(
              'Subtotal:', 
              'S/ ${cart.subtotal.toStringAsFixed(2)}'
            ),
            if (cart.appliedCoupon != null)
              _buildPriceRow(
                'Descuento (${cart.appliedCoupon!.id}):', 
                '- S/ ${(cart.discount ?? 0).toStringAsFixed(2)}',
                color: Colors.green
              ),
            if (isDelivery)
              _buildPriceRow(
                'Costo de envío:', 
                'S/ ${_costoEnvio.toStringAsFixed(2)}'
              ),
            const Divider(height: 20),
            _buildPriceRow(
              'Total a Pagar:', 
              'S/ ${totalConEnvio.toStringAsFixed(2)}',
              isTotal: true
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectorMetodoEntrega() {
    return Column(
      children: [
        // Botón para Delivery
        Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: Icon(
              Icons.delivery_dining,
              color: _deliveryMethodIndex == 0 
                  ? Theme.of(context).primaryColor 
                  : Colors.grey,
            ),
            title: const Text('Entrega a Domicilio'),
            subtitle: const Text('Recibe tu pedido en la comodidad de tu hogar'),
            trailing: _deliveryMethodIndex == 0 
                ? Icon(Icons.check_circle, color: Theme.of(context).primaryColor)
                : const Icon(Icons.radio_button_unchecked),
            onTap: () {
              setState(() {
                _deliveryMethodIndex = 0;
              });
            },
            tileColor: _deliveryMethodIndex == 0 
                ? Theme.of(context).primaryColor.withOpacity(0.1)
                : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        // Botón para Pickup
        Card(
          elevation: 1,
          child: ListTile(
            leading: Icon(
              Icons.storefront,
              color: _deliveryMethodIndex == 1 
                  ? Theme.of(context).primaryColor 
                  : Colors.grey,
            ),
            title: const Text('Recoger en Tienda'),
            subtitle: const Text('Recoge tu pedido en nuestra panadería'),
            trailing: _deliveryMethodIndex == 1 
                ? Icon(Icons.check_circle, color: Theme.of(context).primaryColor)
                : const Icon(Icons.radio_button_unchecked),
            onTap: () {
              setState(() {
                _deliveryMethodIndex = 1;
              });
            },
            tileColor: _deliveryMethodIndex == 1 
                ? Theme.of(context).primaryColor.withOpacity(0.1)
                : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeEstimateCard() {
    final isDelivery = _deliveryMethodIndex == 0;
    final tiempoMin = isDelivery ? 40 : 10;
    final tiempoMax = isDelivery ? 60 : 20;

    return Card(
      color: Colors.blue[50],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(Icons.timer, color: Colors.blue[800]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isDelivery ? 'Entrega estimada' : 'Recojo estimado',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[800],
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '$tiempoMin-$tiempoMax minutos',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormularioDatos() {
    return Form(
      key: _formKey,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  filled: true,
                ),
                enabled: false,
                style: TextStyle(color: Theme.of(context).hintColor),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre Completo *',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: _validarNombre,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _telefonoController,
                decoration: const InputDecoration(
                  labelText: 'Teléfono de Contacto *',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                keyboardType: TextInputType.phone,
                validator: _validarTelefono,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notasController,
                decoration: const InputDecoration(
                  labelText: 'Notas adicionales (opcional)',
                  prefixIcon: Icon(Icons.note_outlined),
                  alignLabelWithHint: true,
                ),
                maxLines: 2,
                textInputAction: TextInputAction.done,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeccionDireccion() {
    final isDelivery = _deliveryMethodIndex == 0;
    
    if (!isDelivery) {
      return _buildInformacionTienda();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Dirección de Entrega *'),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _direccionController,
                        decoration: const InputDecoration(
                          labelText: 'Dirección completa',
                          hintText: 'Ej: Av. Principal 123, Urbanización, Referencias...',
                          alignLabelWithHint: true,
                        ),
                        validator: _validarDireccion,
                        maxLines: 2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _isLoadingLocation 
                      ? const Padding(
                          padding: EdgeInsets.only(top: 12.0),
                          child: SizedBox(
                            width: 24, 
                            height: 24, 
                            child: CircularProgressIndicator(strokeWidth: 2)
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.my_location),
                          tooltip: 'Usar mi ubicación actual',
                          onPressed: _getCurrentLocation,
                        ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Asegúrate de incluir referencias para una entrega más rápida',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInformacionTienda() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Información de Recojo'),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(
                  Icons.storefront_outlined, 
                  color: Theme.of(context).primaryColor, 
                  size: 48
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kPanaderiaNombre,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(kPanaderiaDireccion),
                      Text(kPanaderiaHorario),
                      const SizedBox(height: 4),
                      Text(
                        'Tel: +51 123 456 789',
                        style: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title, 
        style: const TextStyle(
          fontSize: 18, 
          fontWeight: FontWeight.w600
        )
      ),
    );
  }

  Widget _buildPriceRow(
    String title, 
    String amount, 
    {bool isTotal = false, Color? color}
  ) {
    final style = TextStyle(
      fontSize: isTotal ? 18 : 16,
      fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
      color: color,
    );
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: style),
          Text(amount, style: style),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Finalizar Compra'),
        elevation: 0,
      ),
      body: _isLoading 
        ? const _LoadingIndicator()
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Resumen de Pago
                _buildSectionTitle('Resumen de Pago'),
                _buildResumenPago(cart),
                const SizedBox(height: 24),

                // 2. Método de Entrega
                _buildSectionTitle('Método de Entrega'),
                _buildSelectorMetodoEntrega(),
                const SizedBox(height: 16),
                _buildTimeEstimateCard(),
                const SizedBox(height: 24),

                // 3. Datos de Contacto
                _buildSectionTitle('Tus Datos'),
                _buildFormularioDatos(),
                const SizedBox(height: 24),

                // 4. Sección de Dirección o Tienda
                _buildSeccionDireccion(),
                const SizedBox(height: 32),

                // 5. Botón de Confirmar
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isLoading ? null : _realizarPedido,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : const Text(
                            'CONFIRMAR PEDIDO',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
    );
  }
}

class _LoadingIndicator extends StatelessWidget {
  const _LoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Procesando tu pedido...',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }
}