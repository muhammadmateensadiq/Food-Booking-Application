
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../storage/token_storage.dart';
import 'food_management_screen.dart';

class MyRestaurantScreen extends StatefulWidget {
  const MyRestaurantScreen({super.key});

  @override
  State<MyRestaurantScreen> createState() => _MyRestaurantScreenState();
}

class _MyRestaurantScreenState extends State<MyRestaurantScreen> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final addressController = TextEditingController();
  final phoneController = TextEditingController();

  Map<String, dynamic>? restaurant;

  XFile? selectedImage;

  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadRestaurant();
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    addressController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> loadRestaurant() async {
    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      final data = await ApiService.getMyRestaurant(token);

      if (!mounted) return;

      setState(() {
        restaurant = data;

        if (data != null) {
          nameController.text = data['name'] ?? '';
          descriptionController.text = data['description'] ?? '';
          addressController.text = data['address'] ?? '';
          phoneController.text = data['phone'] ?? '';
        }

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

  Future<void> pickRestaurantImage() async {
    final picker = ImagePicker();

    final pickedImage = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );

    if (pickedImage != null && mounted) {
      setState(() {
        selectedImage = pickedImage;
      });
    }
  }

  Future<void> saveRestaurant() async {
    if (nameController.text.trim().isEmpty ||
        addressController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name, address and phone are required'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final token = await TokenStorage.getAccessToken();

      if (token == null) {
        throw Exception('Please login again');
      }

      Map<String, dynamic> result;

      if (restaurant == null) {
        result = await ApiService.createRestaurant(
          token: token,
          name: nameController.text.trim(),
          description: descriptionController.text.trim(),
          address: addressController.text.trim(),
          phone: phoneController.text.trim(),
          image: selectedImage,
        );
      } else {
        result = await ApiService.updateRestaurant(
          token: token,
          restaurantId: int.parse(restaurant!['id'].toString()),
          name: nameController.text.trim(),
          description: descriptionController.text.trim(),
          address: addressController.text.trim(),
          phone: phoneController.text.trim(),
          image: selectedImage,
        );
      }

      if (!mounted) return;

      setState(() {
        restaurant = result;
        selectedImage = null;
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Restaurant saved successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Widget buildField(
    String label,
    TextEditingController controller, {
    int lines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        maxLines: lines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget buildRestaurantImage() {
    final imageUrl = restaurant?['image_url'];

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: double.infinity,
            height: 190,
            child: selectedImage != null
                ? FutureBuilder(
                    future: selectedImage!.readAsBytes(),
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        return Image.memory(
                          snapshot.data!,
                          fit: BoxFit.cover,
                        );
                      }

                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    },
                  )
                : imageUrl != null && imageUrl.toString().isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.restaurant,
                            size: 70,
                            color: Colors.deepOrange,
                          );
                        },
                      )
                    : Container(
                        color: Colors.orange.shade50,
                        child: const Icon(
                          Icons.restaurant,
                          size: 70,
                          color: Colors.deepOrange,
                        ),
                      ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: isSaving ? null : pickRestaurantImage,
          icon: const Icon(Icons.image),
          label: Text(
            selectedImage != null
                ? 'Change Selected Image'
                : 'Choose Restaurant Image',
          ),
        ),
        const SizedBox(height: 15),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Restaurant'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Could not load restaurant'),
                      ElevatedButton(
                        onPressed: loadRestaurant,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        restaurant == null
                            ? 'Create Your Restaurant'
                            : 'Edit Your Restaurant',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),

                      buildRestaurantImage(),

                      buildField('Restaurant Name', nameController),
                      buildField(
                        'Description',
                        descriptionController,
                        lines: 3,
                      ),
                      buildField('Address', addressController),
                      buildField('Phone Number', phoneController),

                      const SizedBox(height: 10),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isSaving ? null : saveRestaurant,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(16),
                          ),
                          child: isSaving
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : Text(
                                  restaurant == null
                                      ? 'CREATE RESTAURANT'
                                      : 'UPDATE RESTAURANT',
                                ),
                        ),
                      ),

                      if (restaurant != null) ...[
                        const SizedBox(height: 15),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      FoodManagementScreen(
                                    restaurantId: int.parse(
                                      restaurant!['id'].toString(),
                                    ),
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.restaurant_menu),
                            label: const Text('MANAGE FOOD ITEMS'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
