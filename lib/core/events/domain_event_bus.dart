import 'dart:async';

abstract interface class DomainEvent {
  DateTime get occurredAt;
}

final class DomainEventBus {
  final _controller = StreamController<DomainEvent>.broadcast();
  void publish(DomainEvent event) => _controller.add(event);
  Stream<T> on<T extends DomainEvent>() =>
      _controller.stream.where((e) => e is T).cast<T>();
  Future<void> dispose() => _controller.close();
}
