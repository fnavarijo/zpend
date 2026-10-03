import '../../core/currency.dart';
import '../../domain/models/models.dart';
import '../database.dart';

extension CategoryRowX on CategoryRow {
  Category toDomain() => Category(id: id, name: name, archived: archived);
}

extension AssignmentRowX on AssignmentRow {
  Assignment toDomain() => Assignment(id: id, categoryId: categoryId, month: month, amount: amount);
}

extension IncomeEntryRowX on IncomeEntryRow {
  IncomeEntry toDomain() => IncomeEntry(id: id, date: date, amount: amount, note: note);
}

extension CreditCardRowX on CreditCardRow {
  CreditCard toDomain() => CreditCard(
        id: id,
        name: name,
        cutoffDay: cutoffDay,
        targetAmount: targetAmount,
        archived: archived,
        hasGtq: hasGtq,
        hasUsd: hasUsd,
        usdTargetAmount: usdTargetAmount,
        usdRate: usdRate,
      );
}

extension TransactionRowX on TransactionRow {
  Transaction toDomain() => Transaction(
        id: id,
        date: date,
        amount: amount,
        categoryId: categoryId,
        cardId: cardId,
        note: note,
        currency: Currency.fromCode(currency),
        rate: rate,
      );
}

extension AlertEventRowX on AlertEventRow {
  AlertEvent toDomain() => AlertEvent(
        id: id,
        scope: AlertScope.values[scope],
        scopeId: scopeId,
        periodKey: periodKey,
        threshold: threshold,
        firedAt: firedAt,
      );
}
