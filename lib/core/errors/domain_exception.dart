/// Ошибка доменного слоя: нарушение бизнес-правила (например, не найден
/// основной счёт, недопустимый перевод).
class DomainException implements Exception {
    const DomainException(this.message);

    final String message;

    @override
    String toString() => 'DomainException: $message';
}
