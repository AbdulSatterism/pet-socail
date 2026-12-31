import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'logout_tasks.g.dart';

/// Work of other features at the end of a login. They add it themselves, because they
/// depend on the session and it cannot depend on them.
class LogoutTasks {
  /// While the login still works. Not run when the server ended it.
  final before = <Future<void> Function()>{};

  /// Always: what belongs to the user leaves the memory.
  final forget = <void Function()>{};
}

@Riverpod(keepAlive: true)
LogoutTasks logoutTasks(Ref ref) => LogoutTasks();
