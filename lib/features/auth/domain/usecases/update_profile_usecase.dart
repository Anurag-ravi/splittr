import 'package:splittr/core/errors/result.dart';
import 'package:splittr/features/auth/domain/entities/user_entity.dart';
import 'package:splittr/features/auth/domain/repositories/auth_repository.dart';

class UpdateProfileUseCase {
  const UpdateProfileUseCase(this._repo);
  final IAuthRepository _repo;

  Future<Result<UserEntity>> call({
    required String name,
    required String countryCode,
    required String phone,
  }) =>
      _repo.updateProfile(
          name: name, countryCode: countryCode, phone: phone);
}
