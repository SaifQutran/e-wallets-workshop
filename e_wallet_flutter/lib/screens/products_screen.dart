import 'package:flutter/material.dart';
import '../data/database/sqlite_helper.dart';
import '../core/cart_manager.dart';
import 'cart_checkout_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({Key? key}) : super(key: key);

  @override
  _ProductsScreenState createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _products = [];
  bool _isGridView = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  void _loadProducts() async {
    final products = await _dbHelper.getProducts(query: _searchQuery);
    setState(() {
      _products = products;
    });
  }

  void _onSearchChanged(String query) {
    _searchQuery = query;
    _loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المنتجات'),
        actions: [
          IconButton(
            icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
            onPressed: () {
              setState(() => _isGridView = !_isGridView);
            },
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartCheckoutScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'ابحث عن منتج...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          Expanded(
            child: _products.isEmpty
                ? const Center(child: Text('لا توجد منتجات مطابقة'))
                : _isGridView
                    ? _buildGridView()
                    : _buildListView(),
          ),
        ],
      ),
    );
  }

  Widget _buildGridView() {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: _products.length,
      itemBuilder: (context, index) {
        final product = _products[index];
        return Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Image.network(
                  product['image'],
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.image_not_supported, size: 50),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    Text(product['name'], style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('${product['price']} ريال', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                    ElevatedButton(
                      onPressed: () {
                        CartManager.addItem(product);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('تمت إضافة ${product['name']} إلى السلة'), duration: const Duration(seconds: 1)),
                        );
                      },
                      child: const Text('أضف للسلة'),
                    )
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildListView() {
    return ListView.builder(
      itemCount: _products.length,
      itemBuilder: (context, index) {
        final product = _products[index];
        return ListTile(
          leading: Image.network(
            product['image'],
            width: 50,
            errorBuilder: (context, error, stackTrace) => const Icon(Icons.image),
          ),
          title: Text(product['name']),
          subtitle: Text('${product['price']} ريال\n${product['description']}'),
          isThreeLine: true,
          trailing: IconButton(
            icon: const Icon(Icons.add_shopping_cart, color: Colors.teal),
            onPressed: () {
              CartManager.addItem(product);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('تمت إضافة ${product['name']} إلى السلة'), duration: const Duration(seconds: 1)),
              );
            },
          ),
        );
      },
    );
  }
}
