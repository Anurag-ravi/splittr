import 'package:splittr/core/errors/exceptions.dart';
import 'package:splittr/core/network/api_client.dart';
import 'package:splittr/features/auth/data/models/user_model.dart';

abstract interface class IAuthRemoteDatasource {
  Future<({UserModel user, bool isNewUser, String? token})> oauthLogin(
      String firebaseToken);
  Future<UserModel> register({
    required String name,
    required String countryCode,
    required String phone,
  });
  Future<UserModel> updateProfile({
    required String name,
    required String countryCode,
    required String phone,
  });
}

class AuthRemoteDatasource implements IAuthRemoteDatasource {
  const AuthRemoteDatasource(this._client);
  final ApiClient _client;

  @override
  Future<({UserModel user, bool isNewUser, String? token})> oauthLogin(
      String firebaseToken) async {
    final data =
        await _client.post('/auth/v1/oauth-login', {'token': firebaseToken});
    if (data['status'] != 200) {
      throw ServerException(data['message']?.toString() ?? 'Login failed');
    }
    final isNew = data['registered_now'] as bool;
    final token = data['token'] as String?;
    if (isNew) {
      return (
        user: const UserModel(
          id: '',
          name: '',
          email: '',
          countryCode: '',
          phone: '',
          dp: 'cat1',
        ),
        isNewUser: true,
        token: token,
      );
    }
    return (
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
      isNewUser: false,
      token: token,
    );
  }

  @override
  Future<UserModel> register({
    required String name,
    required String countryCode,
    required String phone,
  }) async {
    final data = await _client.post('/auth/oauth-register', {
      'name': name,
      'country_code': countryCode,
      'number': phone,
    });
    if (data['status'] != 200) {
      throw ServerException(
          data['message']?.toString() ?? 'Registration failed');
    }
    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }

  @override
  Future<UserModel> updateProfile({
    required String name,
    required String countryCode,
    required String phone,
  }) async {
    final data = await _client.post('/auth/update-profile', {
      'name': name,
      'country_code': countryCode,
      'number': phone,
    });
    if (data['status'] != 200) {
      throw ServerException(data['message']?.toString() ?? 'Update failed');
    }
    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }
}
