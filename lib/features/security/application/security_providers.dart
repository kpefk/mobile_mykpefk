import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/security_repository.dart';
import '../domain/two_factor.dart';

/// Стан 2FA поточного користувача.
final twoFactorStatusProvider = FutureProvider<TwoFactorStatus>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(securityRepositoryProvider).status();
}, retry: (_, _) => null);
