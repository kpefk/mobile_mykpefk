import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/profile_repository.dart';
import '../domain/profile.dart';

/// Профіль поточного користувача. Оновлюється зміною акаунта або
/// `ref.refresh(profileProvider.future)` (потягнути вниз).
final profileProvider = FutureProvider<Profile>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(profileRepositoryProvider).fetch();
}, retry: (_, _) => null);
