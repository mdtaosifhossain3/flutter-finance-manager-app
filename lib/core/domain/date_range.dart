/// Half-open range: start <= t < end.
final class DateRange {
  DateRange(this.start, this.end) {
    if (!end.isAfter(start)) throw ArgumentError('end must be after start');
  }
  factory DateRange.month(DateTime anyDay) => DateRange(
    DateTime(anyDay.year, anyDay.month),
    DateTime(anyDay.year, anyDay.month + 1),
  );
  final DateTime start;
  final DateTime end;
  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);
}
