import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(dioProvider)),
);

/// `GET /auth/profile` — повний профіль (для студента з навчальними даними).
class ProfileRepository {
  ProfileRepository(this._dio);

  final Dio _dio;

  Future<Profile> fetch() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/auth/profile');
    return Profile.fromJson(res.data!);
  });
}
