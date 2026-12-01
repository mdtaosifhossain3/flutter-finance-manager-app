sealed class Failure {
  const Failure(this.message, {this.cause});
  final String message;
  // for logs; the UI maps the type to a translated text
  final Object? cause;
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class StorageFailure extends Failure {
  const StorageFailure(super.message, {super.cause});
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

final class PermissionFailure extends Failure {
  const PermissionFailure(super.message);
} // SMS, contacts, camera

final class EntitlementFailure extends Failure {
  // Pro feature locked
  const EntitlementFailure(super.message);
}
