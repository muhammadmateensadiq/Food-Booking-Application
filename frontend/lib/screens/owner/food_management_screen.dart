import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../storage/token_storage.dart';

import 'package:image_picker/image_picker.dart';

class FoodManagementScreen extends StatefulWidget {
  final int restaurantId;

  const FoodManagementScreen({super.key, required this.restaurantId});

  @override
  State<FoodManagementScreen> createState() => _FoodManagementScreenState();
}

class _FoodManagementScreenState extends State<FoodManagementScreen> {
  List<dynamic> foods = [];
  List<dynamic> categories = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      final results = await Future.wait([
        ApiService.getOwnerFoods(
          token: token,
          restaurantId: widget.restaurantId,
        ),
        ApiService.getCategories(),
      ]);

      if (!mounted) return;

      setState(() {
        foods = results[0];
        categories = results[1];
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> showFoodForm({Map<String, dynamic>? food}) async {
    final nameController = TextEditingController(
      text: food?['name']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: food?['description']?.toString() ?? '',
    );

    final priceController = TextEditingController(
      text: food?['price']?.toString() ?? '',
    );

    int? selectedCategory = int.tryParse(food?['category']?.toString() ?? '');

    bool isAvailable = food?['is_available'] ?? true;

    XFile? selectedImage;

    if (categories.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No categories found')));
      nameController.dispose();
      descriptionController.dispose();
      priceController.dispose();
      return;
    }

    selectedCategory ??= int.tryParse(categories.first['id'].toString());

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(food == null ? 'Add Food' : 'Edit Food'),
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
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Enter food name'
                            : null,
                      ),
                      TextFormField(
                        controller: descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                      ),
                      TextFormField(
                        controller: priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Price'),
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
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: categories.map((category) {
                          return DropdownMenuItem<int>(
                            value: int.parse(category['id'].toString()),
                            child: Text(category['name'].toString()),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setDialogState(() {
                            selectedCategory = value;
                          });
                        },
                      ),
                      const SizedBox(height: 15),

                      OutlinedButton.icon(
                        onPressed: () async {
                          final picker = ImagePicker();

                          final pickedImage = await picker.pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 75,
                          );

                          if (pickedImage != null) {
                            setDialogState(() {
                              selectedImage = pickedImage;
                            });
                          }
                        },
                        icon: const Icon(Icons.image),
                        label: const Text('Choose Food Image'),
                      ),

                      if (selectedImage != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text('Selected: ${selectedImage!.name}'),
                        )
                      else if (food?['image_url'] != null)
                        const Text(
                          'Current food image will be kept if no new image is selected',
                        ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Available'),
                        value: isAvailable,
                        onChanged: (value) {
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
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    if (selectedCategory == null) return;

                    final foodName = nameController.text.trim();
                    final foodDescription = descriptionController.text.trim();
                    final foodPrice = double.parse(priceController.text.trim());
                    final foodCategory = selectedCategory!;
                    final foodAvailability = isAvailable;
                    final foodImage = selectedImage;

                    // Save before closing the dialog.
                    await saveFood(
                      food: food,
                      name: foodName,
                      description: foodDescription,
                      price: foodPrice,
                      categoryId: foodCategory,
                      isAvailable: foodAvailability,
                      image: foodImage,
                    );

                    if (!dialogContext.mounted) return;

                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
  }

  Future<void> saveFood({
    Map<String, dynamic>? food,
    required String name,
    required String description,
    required double price,
    required int categoryId,
    required bool isAvailable,
    XFile? image,
  }) async {
    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      if (food == null) {
        await ApiService.addFood(
          token: token,
          restaurantId: widget.restaurantId,
          categoryId: categoryId,
          name: name,
          description: description,
          price: price,
          image: image,
          isAvailable: isAvailable,
        );

        // If the new food should be unavailable, update it separately.
        // The default created value is available.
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

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Food saved successfully')));

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> removeFood(int foodId) async {
    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      await ApiService.deleteFood(token: token, foodId: foodId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food deleted successfully')),
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not delete food: $e')));
    }
  }

  Future<void> confirmDelete(int foodId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Food'),
        content: const Text('Are you sure you want to delete this food item?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    await removeFood(foodId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Food Management'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: loadData, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        onPressed: () => showFoodForm(),
        child: const Icon(Icons.add),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load food items'),
                  ElevatedButton(
                    onPressed: loadData,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            )
          : foods.isEmpty
          ? const Center(child: Text('No food items yet. Add your first food!'))
          : RefreshIndicator(
              onRefresh: loadData,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: foods.length,
                itemBuilder: (context, index) {
                  final food = foods[index];
                  final id = int.parse(food['id'].toString());
                  final available = food['is_available'] == true;

                  return Card(
                    child: ListTile(
                      title: Text(food['name']?.toString() ?? ''),
                      subtitle: Text(
                        'Rs. ${food['price']}'
                        '\n${available ? 'Available' : 'Unavailable'}',
                      ),
                      isThreeLine: true,
                      leading: food['image_url'] != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                food['image_url'].toString(),
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(Icons.fastfood);
                                },
                              ),
                            )
                          : const Icon(Icons.fastfood),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            showFoodForm(food: food);
                          } else if (value == 'delete') {
                            confirmDelete(id);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
