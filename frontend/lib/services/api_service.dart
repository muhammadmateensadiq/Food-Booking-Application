import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

class ApiService {
  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: 'http://127.0.0.1:8000/api/',
      headers: {'Content-Type': 'application/json'},
    ),
  );

  // LOGIN API
  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    final response = await dio.post(
      'accounts/login/',
      data: {'username': username, 'password': password},
    );

    return response.data;
  }

  // REGISTER API
  static Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {
    final response = await dio.post(
      'accounts/register/',
      data: {
        'username': username,
        'email': email,
        'phone': phone,
        'password': password,
        'role': role,
      },
    );

    return response.data;
  }

  // GET PROFILE API
  static Future<Map<String, dynamic>> getProfile(String accessToken) async {
    final response = await dio.get(
      'accounts/profile/',
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );

    return response.data;
  }

  // UPDATE CUSTOMER PROFILE
  static Future<Map<String, dynamic>> updateProfile({
    required String token,
    required String username,
    required String email,
    required String phone,
  }) async {
    final response = await dio.patch(
      'accounts/profile/',
      data: {'username': username, 'email': email, 'phone': phone},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    return Map<String, dynamic>.from(response.data['user']);
  }

  // GET ALL RESTAURANTS
  static Future<List<dynamic>> getRestaurants() async {
    final response = await dio.get('restaurants/');

    if (response.data is List) {
      return response.data;
    }

    if (response.data is Map && response.data['results'] is List) {
      return response.data['results'];
    }

    return [];
  }

  // GET ALL AVAILABLE FOOD ITEMS
  static Future<List<dynamic>> getFoods() async {
    final response = await dio.get('foods/');

    if (response.data is List) {
      return response.data;
    }

    if (response.data is Map && response.data['results'] is List) {
      return response.data['results'];
    }

    return [];
  }

  // GET CART
  static Future<Map<String, dynamic>> getCart(String token) async {
    final response = await dio.get(
      'cart/',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    return Map<String, dynamic>.from(response.data);
  }

  // ADD FOOD TO CART
  static Future<void> addToCart({
    required String token,
    required int foodId,
    required int quantity,
  }) async {
    await dio.post(
      'cart/add/',
      data: {'food': foodId, 'quantity': quantity},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }

  // UPDATE CART ITEM QUANTITY
  static Future<void> updateCartItem({
    required String token,
    required int itemId,
    required int quantity,
  }) async {
    await dio.patch(
      'cart/update/$itemId/',
      data: {'quantity': quantity},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }

  // REMOVE CART ITEM
  static Future<void> removeCartItem({
    required String token,
    required int itemId,
  }) async {
    await dio.delete(
      'cart/remove/$itemId/',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }

  // CLEAR CART
  static Future<void> clearCart(String token) async {
    await dio.delete(
      'cart/clear/',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }

  // CHECKOUT API
  static Future<Map<String, dynamic>> checkout({
    required String token,
    required String deliveryAddress,
  }) async {
    final response = await dio.post(
      'orders/checkout/',
      data: {'delivery_address': deliveryAddress, 'payment_method': 'COD'},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    return Map<String, dynamic>.from(response.data);
  }

  // GET CUSTOMER ORDER HISTORY
  static Future<List<dynamic>> getOrders(String token) async {
    final response = await dio.get(
      'orders/',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    if (response.data is List) {
      return response.data;
    }

    if (response.data is Map && response.data['results'] is List) {
      return response.data['results'];
    }

    return [];
  }

  // GET SINGLE ORDER DETAILS
  static Future<Map<String, dynamic>> getOrderDetails({
    required String token,
    required int orderId,
  }) async {
    final response = await dio.get(
      'orders/$orderId/',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    return Map<String, dynamic>.from(response.data);
  }

  // GET ORDERS FOR RESTAURANT OWNER
  static Future<List<dynamic>> getRestaurantOrders(String token) async {
    final response = await dio.get(
      'orders/restaurant/',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    if (response.data is List) {
      return response.data;
    }

    if (response.data is Map && response.data['results'] is List) {
      return response.data['results'];
    }

    return [];
  }

  // UPDATE ORDER STATUS
  static Future<void> updateOrderStatus({
    required String token,
    required int orderId,
    required String status,
  }) async {
    await dio.patch(
      'orders/$orderId/status/',
      data: {'status': status},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }

  // GET MY RESTAURANT
  static Future<Map<String, dynamic>?> getMyRestaurant(String token) async {
    try {
      final response = await dio.get(
        'restaurants/my/',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      return Map<String, dynamic>.from(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  // CREATE RESTAURANT WITH IMAGE
  static Future<Map<String, dynamic>> createRestaurant({
    required String token,
    required String name,
    required String description,
    required String address,
    required String phone,
    XFile? image,
  }) async {
    final data = FormData.fromMap({
      'name': name,
      'description': description,
      'address': address,
      'phone': phone,
      if (image != null)
        'image': MultipartFile.fromBytes(
          await image.readAsBytes(),
          filename: image.name,
        ),
    });

    final response = await dio.post(
      'restaurants/',
      data: data,
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
        contentType: 'multipart/form-data',
      ),
    );

    return Map<String, dynamic>.from(response.data);
  }

  // UPDATE RESTAURANT WITH IMAGE
  static Future<Map<String, dynamic>> updateRestaurant({
    required String token,
    required int restaurantId,
    required String name,
    required String description,
    required String address,
    required String phone,
    XFile? image,
  }) async {
    final data = FormData.fromMap({
      'name': name,
      'description': description,
      'address': address,
      'phone': phone,
      if (image != null)
        'image': MultipartFile.fromBytes(
          await image.readAsBytes(),
          filename: image.name,
        ),
    });

    final response = await dio.patch(
      'restaurants/$restaurantId/',
      data: data,
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
        contentType: 'multipart/form-data',
      ),
    );

    return Map<String, dynamic>.from(response.data);
  }

  // GET FOOD ITEMS FOR A RESTAURANT
  static Future<List<dynamic>> getOwnerFoods({
    required String token,
    required int restaurantId,
  }) async {
    final response = await dio.get(
      'foods/',
      queryParameters: {'restaurant': restaurantId},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );

    if (response.data is List) {
      return response.data;
    }

    if (response.data is Map && response.data['results'] is List) {
      return response.data['results'];
    }

    return [];
  }

  // ADD FOOD ITEM WITH IMAGE
  static Future<Map<String, dynamic>> addFood({
    required String token,
    required int restaurantId,
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required bool isAvailable,
    XFile? image,
  }) async {
    final data = FormData.fromMap({
      'restaurant': restaurantId,
      'category': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'is_available': isAvailable,
      if (image != null)
        'image': MultipartFile.fromBytes(
          await image.readAsBytes(),
          filename: image.name,
        ),
    });

    final response = await dio.post(
      'foods/',
      data: data,
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
        contentType: 'multipart/form-data',
      ),
    );

    return Map<String, dynamic>.from(response.data);
  }

  // UPDATE FOOD ITEM WITH IMAGE
  static Future<Map<String, dynamic>> updateFood({
    required String token,
    required int foodId,
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required bool isAvailable,
    XFile? image,
  }) async {
    final data = FormData.fromMap({
      'category': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'is_available': isAvailable,
      if (image != null)
        'image': MultipartFile.fromBytes(
          await image.readAsBytes(),
          filename: image.name,
        ),
    });

    final response = await dio.patch(
      'foods/$foodId/',
      data: data,
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
        contentType: 'multipart/form-data',
      ),
    );

    return Map<String, dynamic>.from(response.data);
  }

  // DELETE FOOD ITEM
  static Future<void> deleteFood({
    required String token,
    required int foodId,
  }) async {
    await dio.delete(
      'foods/$foodId/',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }

  // GET FOOD CATEGORIES
  static Future<List<dynamic>> getCategories() async {
    final response = await dio.get('categories/');

    if (response.data is List) {
      return response.data;
    }

    if (response.data is Map && response.data['results'] is List) {
      return response.data['results'];
    }

    return [];
  }
}
