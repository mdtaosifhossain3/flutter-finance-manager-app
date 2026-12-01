/// Amount in whole taka, signed (a wallet balance can be negative).
/// Matches what the database stores today; see docs/adr/0003-money.md.
final class Money implements Comparable<Money> {
  const Money.taka(this.taka);
  static const zero = Money.taka(0);
  final int taka;
  bool get isPositive => taka > 0;
  bool get isNegative => taka < 0;
  Money operator +(Money other) => Money.taka(taka + other.taka);
  Money operator -(Money other) => Money.taka(taka - other.taka);
  Money operator -() => Money.taka(-taka);
  Money percent(double rate) => Money.taka((taka * rate / 100).round());
  bool operator >(Money other) => taka > other.taka;
  bool operator <(Money other) => taka < other.taka;
  bool operator >=(Money other) => taka >= other.taka;
  bool operator <=(Money other) => taka <= other.taka;
  @override
  int compareTo(Money other) => taka.compareTo(other.taka);
  @override
  bool operator ==(Object other) => other is Money && other.taka == taka;
  @override
  int get hashCode => taka.hashCode;
  @override
  String toString() => 'Tk $taka';
  // formatting for users lives in presentation
}
