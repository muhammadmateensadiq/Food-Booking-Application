
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../storage/token_storage.dart';
import 'my_restaurant_screen.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  Map<String, dynamic>? restaurant;

  List<dynamic> foods = [];
  List<dynamic> categories = [];
  List<dynamic> orders = [];

  bool isLoading = true;
  bool isSavingFood = false;
  String? errorMessage;

  int? get restaurantId =>
      restaurant == null ? null : int.tryParse(restaurant!['id'].toString());

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  // LOAD RESTAURANT, FOOD, CATEGORIES AND ORDERS
  Future<void> loadDashboard() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      final restaurantData = await ApiService.getMyRestaurant(token);

      List<dynamic> foodData = [];
      List<dynamic> orderData = [];
      List<dynamic> categoryData = [];

      if (restaurantData != null) {
        final id = int.parse(restaurantData['id'].toString());

        final results = await Future.wait([
          ApiService.getOwnerFoods(
            token: token,
            restaurantId: id,
          ),
          ApiService.getCategories(),
          ApiService.getRestaurantOrders(token),
        ]);

        foodData = results[0];
        categoryData = results[1];
        orderData = results[2];
      }

      if (!mounted) return;

      setState(() {
        restaurant = restaurantData;
        foods = foodData;
        categories = categoryData;
        orders = orderData;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  // OPEN RESTAURANT SETTINGS
  Future<void> openRestaurantSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const MyRestaurantScreen(),
      ),
    );

    if (!mounted) return;

    await loadDashboard();
  }

  // ADD OR EDIT FOOD FORM
  Future<void> showFoodForm({Map<String, dynamic>? food}) async {
    if (restaurantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create your restaurant first'),
        ),
      );
      return;
    }

    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No categories found. Add categories in Django Admin.'),
        ),
      );
      return;
    }

    final nameController = TextEditingController(
      text: food?['name']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: food?['description']?.toString() ?? '',
    );

    final priceController = TextEditingController(
      text: food?['price']?.toString() ?? '',
    );

    int? selectedCategory =
        int.tryParse(food?['category']?.toString() ?? '');

    selectedCategory ??= int.tryParse(
      categories.first['id'].toString(),
    );

    bool isAvailable = food?['is_available'] ?? true;
    XFile? selectedImage;
    bool saving = false;

    final formKey = GlobalKey<FormState>();

    try {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return AlertDialog(
                title: Text(
                  food == null ? 'Add Food Item' : 'Update Food Item',
                ),
                content: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Food Name',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter food name';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 12),

                        TextFormField(
                          controller: descriptionController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextFormField(
                          controller: priceController,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Price (Rs.)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final price = double.tryParse(value ?? '');

                            if (price == null || price <= 0) {
                              return 'Enter a valid price';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 12),

                        DropdownButtonFormField<int>(
                          initialValue: selectedCategory,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(),
                          ),
                          items: categories.map((category) {
                            return DropdownMenuItem<int>(
                              value: int.parse(
                                category['id'].toString(),
                              ),
                              child: Text(
                                category['name'].toString(),
                              ),
                            );
                          }).toList(),
                          onChanged: saving
                              ? null
                              : (value) {
                                  setDialogState(() {
                                    selectedCategory = value;
                                  });
                                },
                        ),

                        const SizedBox(height: 12),

                        OutlinedButton.icon(
                          onPressed: saving
                              ? null
                              : () async {
                                  final picker = ImagePicker();

                                  final picked = await picker.pickImage(
                                    source: ImageSource.gallery,
                                    imageQuality: 75,
                                  );

                                  if (picked != null &&
                                      dialogContext.mounted) {
                                    setDialogState(() {
                                      selectedImage = picked;
                                    });
                                  }
                                },
                          icon: const Icon(Icons.image),
                          label: const Text('Choose Food Image'),
                        ),

                        if (selectedImage != null)
                          Text('Selected: ${selectedImage!.name}')
                        else if (food?['image_url'] != null)
                          const Text('Existing image will be kept'),

                        const SizedBox(height: 10),

                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Food Available'),
                          value: isAvailable,
                          onChanged: saving
                              ? null
                              : (value) {
                                  setDialogState(() {
                                    isAvailable = value;
                                  });
                                },
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving
                        ? null
                        : () {
                            Navigator.of(dialogContext).pop();
                          },
                    child: const Text('Cancel'),
                  ),

                  ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            if (selectedCategory == null) {
                              return;
                            }

                            setDialogState(() {
                              saving = true;
                            });

                            final success = await saveFood(
                              food: food,
                              name: nameController.text.trim(),
                              description:
                                  descriptionController.text.trim(),
                              price: double.parse(
                                priceController.text.trim(),
                              ),
                              categoryId: selectedCategory!,
                              isAvailable: isAvailable,
                              image: selectedImage,
                            );

                            if (!dialogContext.mounted) return;

                            if (success) {
                              Navigator.of(dialogContext).pop();
                            } else {
                              setDialogState(() {
                                saving = false;
                              });
                            }
                          },
                    child: saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Save'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      nameController.dispose();
      descriptionController.dispose();
      priceController.dispose();
    }
  }

  // SAVE FOOD
  Future<bool> saveFood({
    Map<String, dynamic>? food,
    required String name,
    required String description,
    required double price,
    required int categoryId,
    required bool isAvailable,
    XFile? image,
  }) async {
    if (mounted) {
      setState(() {
        isSavingFood = true;
      });
    }

    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      if (food == null) {
        await ApiService.addFood(
          token: token,
          restaurantId: restaurantId!,
          categoryId: categoryId,
          name: name,
          description: description,
          price: price,
          image: image,
          isAvailable: isAvailable,
        );
      } else {
        await ApiService.updateFood(
          token: token,
          foodId: int.parse(food['id'].toString()),
          categoryId: categoryId,
          name: name,
          description: description,
          price: price,
          image: image,
          isAvailable: isAvailable,
        );
      }

      if (!mounted) return true;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            food == null
                ? 'Food added successfully'
                : 'Food updated successfully',
          ),
        ),
      );

      await loadDashboard();
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save food: $e')),
        );
      }

      return false;
    } finally {
      if (mounted) {
        setState(() {
          isSavingFood = false;
        });
      }
    }
  }

  // DELETE FOOD
  Future<void> deleteFood(int foodId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Food'),
        content: const Text(
          'Are you sure you want to delete this food item?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      await ApiService.deleteFood(
        token: token,
        foodId: foodId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food deleted successfully')),
      );

      await loadDashboard();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete food: $e')),
      );
    }
  }

  // UPDATE ORDER STATUS
  Future<void> changeStatus(int orderId, String status) async {
    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      await ApiService.updateOrderStatus(
        token: token,
        orderId: orderId,
        status: status,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order $status successfully'),
        ),
      );

      await loadDashboard();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update order: $e'),
        ),
      );
    }
  }

  // FOOD ITEM CARD
  Widget buildFoodCard(dynamic food) {
    final id = int.tryParse(food['id'].toString());
    final available = food['is_available'] == true;
    final imageUrl = food['image_url']?.toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      width: 75,
                      height: 75,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const SizedBox(
                          width: 75,
                          height: 75,
                          child: Icon(Icons.fastfood, size: 35),
                        );
                      },
                    )
                  : Container(
                      width: 75,
                      height: 75,
                      color: Colors.orange.shade50,
                      child: const Icon(
                        Icons.fastfood,
                        size: 35,
                        color: Colors.deepOrange,
                      ),
                    ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food['name']?.toString() ?? 'Food',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text('Rs. ${food['price']}'),
                  const SizedBox(height: 5),
                  Text(
                    available ? 'Available' : 'Unavailable',
                    style: TextStyle(
                      color: available ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  showFoodForm(
                    food: Map<String, dynamic>.from(food),
                  );
                } else if (value == 'delete' && id != null) {
                  deleteFood(id);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ORDER CARD
  Widget buildOrderCard(dynamic order) {
    final id = int.tryParse(order['id'].toString());
    final status = order['status']?.toString() ?? 'pending';
    final total = order['total_amount'] ?? 0;
    final address = order['delivery_address'] ?? 'Not available';
    final restaurantName =
        order['restaurant_name']?.toString() ?? 'Restaurant';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order #${order['id']}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text('Restaurant: $restaurantName'),
            Text('Delivery address: $address'),
            Text('Total: Rs. $total'),
            const SizedBox(height: 8),
            Text(
              'Status: ${status.toUpperCase()}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            if (id != null && status == 'pending') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => changeStatus(id, 'accepted'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('ACCEPT'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => changeStatus(id, 'rejected'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('REJECT'),
                    ),
                  ),
                ],
              ),
            ],

            if (id != null && status == 'accepted') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => changeStatus(id, 'completed'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('MARK COMPLETED'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = orders.where((order) {
      return order['status']?.toString().toLowerCase() == 'pending';
    }).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Restaurant Dashboard'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loadDashboard,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Restaurant Settings',
            onPressed: openRestaurantSettings,
            icon: const Icon(Icons.settings),
          ),
        ],
      ),

      floatingActionButton: restaurantId == null
          ? null
          : FloatingActionButton.extended(
              onPressed: isSavingFood ? null : () => showFoodForm(),
              backgroundColor: Colors.deepOrange,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Add Food'),
            ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 10),
                        const Text('Could not load dashboard'),
                        const SizedBox(height: 8),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadDashboard,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadDashboard,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // RESTAURANT INFORMATION
                      if (restaurant == null)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.store,
                                  size: 45,
                                  color: Colors.deepOrange,
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Create Your Restaurant',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Create your restaurant before adding food.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: openRestaurantSettings,
                                  icon: const Icon(Icons.add_business),
                                  label: const Text('Create Restaurant'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.store,
                              color: Colors.deepOrange,
                              size: 35,
                            ),
                            title: Text(
                              restaurant!['name']?.toString() ??
                                  'My Restaurant',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              restaurant!['address']?.toString() ?? '',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: openRestaurantSettings,
                          ),
                        ),

                      const SizedBox(height: 16),

                      // ORDER STATISTICS
                      Row(
                        children: [
                          Expanded(
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    const Text('Total Orders'),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${orders.length}',
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.deepOrange,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    const Text('Pending Orders'),
                                    const SizedBox(height: 8),
                                    Text(
                                      '$pendingCount',
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.orange,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // FOOD SECTION
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'My Food Items',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (restaurantId != null)
                            TextButton.icon(
                              onPressed: () => showFoodForm(),
                              icon: const Icon(Icons.add),
                              label: const Text('Add Food'),
                            ),
                        ],
                      ),

                      if (restaurantId == null)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(18),
                            child: Text(
                              'Create your restaurant to start adding food.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else if (foods.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.fastfood,
                                  size: 48,
                                  color: Colors.deepOrange,
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'No food items yet.',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Add your first food item to offer it to customers.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: () => showFoodForm(),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add Your First Food'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.deepOrange,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ...foods.map(buildFoodCard),

                      const SizedBox(height: 20),

                      // CUSTOMER ORDERS
                      const Text(
                        'Customer Orders',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),

                      if (orders.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(18),
                            child: Center(
                              child: Text('No customer orders yet'),
                            ),
                          ),
                        )
                      else
                        ...orders.map(buildOrderCard),

                      const SizedBox(height: 80),
                    ],
                  ),
                ),
    );
  }
}
