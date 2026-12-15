class ApiException implements Exception {
  const ApiException({required this.code, this.message, this.status, this.attemptsLeft, this.retryAfter, this.remainingResends});

  final String code;
  final String? message;
  final int? status;
  final int? attemptsLeft;
  final int? retryAfter;
  final int? remainingResends;

  @override
  String toString() => 'ApiException($code, $status)';
}
