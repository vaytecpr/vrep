import 'package:material_ui/material_ui.dart';
import 'package:repsystem/pos/pos_service.dart';
import 'package:repsystem/pos/pos_checkout_screen.dart';
import 'package:repsystem/pos/pos_top_up_screen.dart';
import 'package:repsystem/pos/pos_history_screen.dart';

class POSScreen extends StatefulWidget {
  const POSScreen({super.key});

  @override
  State<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends State<POSScreen> {
  final POSService _posService = POSService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _filteredProducts = [];
  final List<Map<String, dynamic>> _cart = [];
  bool _isLoading = true;

  // Cliente seleccionado
  Map<String, dynamic>? _selectedClient;
  double _clientBalance = 0.0;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    final products = await _posService.getProducts();
    if (mounted) {
      setState(() {
        _products = products;
        _filteredProducts = products;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = List.from(_products);
      } else {
        _filteredProducts = _products.where((p) {
          final name = p['name']?.toString().toLowerCase() ?? '';
          final category = p['category']?.toString().toLowerCase() ?? '';
          final barcode = p['barcode']?.toString().toLowerCase() ?? '';
          return name.contains(query) ||
              category.contains(query) ||
              barcode.contains(query);
        }).toList();
      }
    });
  }

  void _addToCart(Map<String, dynamic> product) {
    setState(() {
      final existingIdx =
          _cart.indexWhere((item) => item['productId'] == product['productId']);
      if (existingIdx >= 0) {
        _cart[existingIdx]['quantity'] =
            (_cart[existingIdx]['quantity'] as int) + 1;
      } else {
        _cart.add({
          'productId': product['productId'],
          'name': product['name'],
          'price': double.tryParse(product['price'].toString()) ?? 0.0,
          'quantity': 1,
          'stock': int.tryParse(product['stock'].toString()) ?? 0,
        });
      }
    });
  }

  void _updateCartItemQuantity(int index, int delta) {
    setState(() {
      final newQty = (_cart[index]['quantity'] as int) + delta;
      if (newQty <= 0) {
        _cart.removeAt(index);
      } else {
        _cart[index]['quantity'] = newQty;
      }
    });
  }

  void _removeFromCart(int index) {
    setState(() {
      _cart.removeAt(index);
    });
  }

  double get _cartSubtotal {
    double total = 0;
    for (var item in _cart) {
      total += (item['price'] as double) * (item['quantity'] as int);
    }
    return total;
  }

  int get _cartItemCount {
    int count = 0;
    for (var item in _cart) {
      count += item['quantity'] as int;
    }
    return count;
  }

  Future<void> _selectClient() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => _ClientSearchDialog(posService: _posService),
    );
    if (result != null) {
      setState(() {
        _selectedClient = result;
      });
      _loadClientBalance();
    }
  }

  Future<void> _loadClientBalance() async {
    if (_selectedClient == null) return;
    final balance =
        await _posService.getClientBalance(_selectedClient!['clientId']);
    if (mounted) {
      setState(() => _clientBalance = balance);
    }
  }

  void _clearClient() {
    setState(() {
      _selectedClient = null;
      _clientBalance = 0.0;
    });
  }

  void _goToCheckout() {
    if (_cart.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => POSCheckoutScreen(
          cartItems: List.from(_cart),
          subtotal: _cartSubtotal,
          selectedClient: _selectedClient,
          clientBalance: _clientBalance,
        ),
      ),
    ).then((_) {
      // Recargar productos y balance al volver
      _loadProducts();
      if (_selectedClient != null) _loadClientBalance();
    });
  }

  void _goToTopUp() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const POSTopUpScreen()),
    );
  }

  void _goToHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const POSHistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text('Punto de Venta (POS)'),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black87),
        titleTextStyle: const TextStyle(
            color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
        actions: [
          // Botón Recargas
          IconButton(
            icon: const Icon(Icons.wallet_giftcard, color: Color(0xFF10B981)),
            tooltip: 'Recargas de Saldo',
            onPressed: _goToTopUp,
          ),
          // Botón Historial
          IconButton(
            icon: const Icon(Icons.history, color: Color(0xFF6366F1)),
            tooltip: 'Historial de Ventas',
            onPressed: _goToHistory,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: isWide ? _buildWideLayout() : _buildNarrowLayout(),
    );
  }

  Widget _buildWideLayout() {
    return Row(
      children: [
        // Panel izquierdo: Productos (70%)
        Expanded(
          flex: 7,
          child: _buildProductsPanel(),
        ),
        // Panel derecho: Carrito (30%)
        SizedBox(
          width: 380,
          child: _buildCartPanel(),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout() {
    return Column(
      children: [
        // Productos
        Expanded(
          flex: 5,
          child: _buildProductsPanel(),
        ),
        // Carrito (parte inferior)
        Expanded(
          flex: 4,
          child: _buildCartPanel(),
        ),
      ],
    );
  }

  Widget _buildProductsPanel() {
    return Column(
      children: [
        // Barra de búsqueda
        Container(
          padding: const EdgeInsets.all(12),
          color: Colors.white,
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Buscar producto por nombre, categoría o código...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: const Color(0xFFF0F2F5),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
        // Grid de productos
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.indigo))
              : _filteredProducts.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inventory_2_outlined,
                              size: 64, color: Color(0xFFBDBDBD)),
                          SizedBox(height: 16),
                          Text('No hay productos disponibles',
                              style: TextStyle(
                                  color: Color(0xFF9E9E9E), fontSize: 16)),
                          SizedBox(height: 8),
                          Text(
                              'Configure productos en el panel de administración',
                              style: TextStyle(
                                  color: Color(0xFFBDBDBD), fontSize: 13)),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            MediaQuery.of(context).size.width > 600 ? 5 : 3,
                        childAspectRatio: 0.85,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: _filteredProducts.length,
                      itemBuilder: (context, index) {
                        final product = _filteredProducts[index];
                        return _buildProductCard(product);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    final name = product['name']?.toString() ?? '';
    final price = double.tryParse(product['price'].toString()) ?? 0.0;
    final category = product['category']?.toString() ?? '';
    final stock = int.tryParse(product['stock'].toString()) ?? 0;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: stock > 0 ? () => _addToCart(product) : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: stock <= 0
                ? Border.all(color: Colors.red.shade200, width: 1.5)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  category.toLowerCase().contains('service')
                      ? Icons.build_circle_outlined
                      : Icons.shopping_bag_outlined,
                  size: 28,
                  color:
                      stock > 0 ? const Color(0xFF6366F1) : Colors.red.shade300,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '\$${price.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF059669),
                ),
              ),
              if (stock <= 0)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Sin stock',
                    style: TextStyle(
                        fontSize: 10,
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.w500),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartPanel() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(-2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Encabezado del carrito
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: Row(
              children: [
                const Icon(Icons.shopping_cart,
                    size: 20, color: Color(0xFF6366F1)),
                const SizedBox(width: 8),
                const Text(
                  'Carrito',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$_cartItemCount',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          // Cliente seleccionado
          _buildClientBar(),
          // Lista de items
          Expanded(
            child: _cart.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_shopping_cart_outlined,
                            size: 48, color: Color(0xFFBDBDBD)),
                        SizedBox(height: 12),
                        Text('Carrito vacío',
                            style: TextStyle(
                                color: Color(0xFF9E9E9E), fontSize: 16)),
                        SizedBox(height: 4),
                        Text('Seleccione productos',
                            style: TextStyle(
                                color: Color(0xFFBDBDBD), fontSize: 13)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: _cart.length,
                    itemBuilder: (context, index) {
                      final item = _cart[index];
                      return _buildCartItem(item, index);
                    },
                  ),
          ),
          // Total y botón cobrar
          if (_cart.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total:',
                          style: TextStyle(
                              fontSize: 14, color: Color(0xFF6B7280))),
                      Text(
                        '\$${_cartSubtotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF059669),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _goToCheckout,
                      icon: const Icon(Icons.payment),
                      label:
                          const Text('Cobrar', style: TextStyle(fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildClientBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: InkWell(
        onTap: _selectClient,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE5E7EB)),
            borderRadius: BorderRadius.circular(8),
            color: _selectedClient != null ? const Color(0xFFF0FDF4) : null,
          ),
          child: Row(
            children: [
              Icon(
                _selectedClient != null ? Icons.person : Icons.person_add_alt_1,
                size: 18,
                color: _selectedClient != null
                    ? const Color(0xFF059669)
                    : const Color(0xFF9E9E9E),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _selectedClient != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_selectedClient!['firstName']} ${_selectedClient!['lastName']}',
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Saldo: \$${_clientBalance.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: _clientBalance > 0
                                  ? const Color(0xFF059669)
                                  : const Color(0xFF9E9E9E),
                            ),
                          ),
                        ],
                      )
                    : const Text(
                        'Seleccionar Cliente (opcional)',
                        style:
                            TextStyle(fontSize: 13, color: Color(0xFF9E9E9E)),
                      ),
              ),
              if (_selectedClient != null)
                GestureDetector(
                  onTap: _clearClient,
                  child: const Icon(Icons.close,
                      size: 16, color: Color(0xFF9E9E9E)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartItem(Map<String, dynamic> item, int index) {
    final name = item['name']?.toString() ?? '';
    final price = item['price'] as double;
    final qty = item['quantity'] as int;
    final total = price * qty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(
                      '\$${price.toStringAsFixed(2)} c/u',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
              Text(
                '\$${total.toStringAsFixed(2)}',
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => _updateCartItemQuantity(index, -1),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(Icons.remove,
                            size: 16, color: Color(0xFFEF4444)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('$qty',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                    InkWell(
                      onTap: () => _updateCartItemQuantity(index, 1),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child:
                            Icon(Icons.add, size: 16, color: Color(0xFF059669)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => _removeFromCart(index),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.delete_outline,
                      size: 18, color: Color(0xFFEF4444)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// DIÁLOGO DE BÚSQUEDA DE CLIENTES
// ============================================================
class _ClientSearchDialog extends StatefulWidget {
  final POSService posService;
  const _ClientSearchDialog({required this.posService});

  @override
  State<_ClientSearchDialog> createState() => _ClientSearchDialogState();
}

class _ClientSearchDialogState extends State<_ClientSearchDialog> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  List<Map<String, dynamic>> _results = [];
  bool _isSearching = false;
  bool _showCreateForm = false;
  bool _isCreating = false;

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _isSearching = true);
    final results = await widget.posService.searchClients(query);
    if (mounted) {
      setState(() {
        _results = results;
        _isSearching = false;
      });
    }
  }

  Future<void> _createClient() async {
    if (_nameController.text.isEmpty ||
        _lastNameController.text.isEmpty ||
        _phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Nombre, apellido y teléfono son obligatorios')),
      );
      return;
    }
    setState(() => _isCreating = true);
    final client = await widget.posService.createClient(
      firstName: _nameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
      primaryPhone: _phoneController.text.trim(),
    );
    if (mounted && client != null) {
      Navigator.pop(context, client);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al crear cliente')),
      );
      setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 400,
        constraints: const BoxConstraints(maxHeight: 500),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.person_search, color: Color(0xFF6366F1)),
                const SizedBox(width: 8),
                const Text('Seleccionar Cliente',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!_showCreateForm) ...[
              // Búsqueda
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, teléfono o email...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF0F2F5),
                ),
                onChanged: _search,
              ),
              const SizedBox(height: 8),
              // Botón crear nuevo
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => setState(() => _showCreateForm = true),
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Crear nuevo cliente'),
                ),
              ),
              const SizedBox(height: 8),
              // Resultados
              Expanded(
                child: _isSearching
                    ? const Center(child: CircularProgressIndicator())
                    : _results.isEmpty
                        ? const Center(
                            child: Text('No se encontraron clientes',
                                style: TextStyle(color: Color(0xFF9E9E9E))))
                        : ListView.builder(
                            itemCount: _results.length,
                            itemBuilder: (context, index) {
                              final client = _results[index];
                              return ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  backgroundColor: const Color(0xFFEEF2FF),
                                  child: Text(
                                    '${(client['firstName']?.toString() ?? '?')[0]}${(client['lastName']?.toString() ?? '?')[0]}',
                                    style: const TextStyle(
                                        color: Color(0xFF6366F1),
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                                title: Text(
                                    '${client['firstName']} ${client['lastName']}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w500)),
                                subtitle: Text(
                                    client['primaryPhone']?.toString() ?? ''),
                                onTap: () => Navigator.pop(context, client),
                              );
                            },
                          ),
              ),
            ] else ...[
              // Formulario de creación
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _lastNameController,
                        decoration: const InputDecoration(
                          labelText: 'Apellido *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email (opcional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => setState(() => _showCreateForm = false),
                    child: const Text('Buscar cliente'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isCreating ? null : _createClient,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                    ),
                    child: _isCreating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('Crear y seleccionar'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
