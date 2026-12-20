import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/theme/app_tokens.dart';
import '../application/finance_controllers.dart';
import '../domain/finance_models.dart';
import 'finance_copy.dart';
import 'finance_widgets.dart';

/// S08a: detail satu transaksi lewat `/transactions/{ref}`. Baca-saja; tanpa
/// ubah/hapus. `ref` tidak ditampilkan.
Future<void> showTransactionDetail(BuildContext context, String ref) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => TransactionDetailSheet(transactionRef: ref),
    );

class TransactionDetailSheet extends ConsumerWidget {
  const TransactionDetailSheet({super.key, required this.transactionRef});

  final String transactionRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(financeTransactionProvider(transactionRef));
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SanctuarySpacing.screen,
          0,
          SanctuarySpacing.screen,
          SanctuarySpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      FinanceCopy.transactionDetail,
                      style: text.titleMedium,
                    ),
                  ),
                ),
                const FinancePrivacyControl(),
              ],
            ),
            async.when(
              loading: () => const SectionSkeleton(),
              error: (e, _) => SectionMessage(
                title: e is ApiFailure && e.code == ApiErrorCode.notFound
                    ? FinanceCopy.transactionNotFound
                    : FinanceCopy.transactionFailed,
                message: e is ApiFailure && e.code != ApiErrorCode.notFound
                    ? e.safeMessage
                    : null,
                onRetry: e is ApiFailure && e.code == ApiErrorCode.notFound
                    ? null
                    : () => ref.invalidate(
                        financeTransactionProvider(transactionRef),
                      ),
              ),
              data: (env) => _Detail(env.payload!),
            ),
          ],
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.t);

  final FinanceTransaction t;

  @override
  Widget build(BuildContext context) => FinanceCard(
    children: [
      FinanceRow(FinanceCopy.date, Text(formatIsoDate(t.date))),
      FinanceRow(
        FinanceCopy.type,
        Text(
          t.type == TransactionType.income
              ? FinanceCopy.incomeType
              : FinanceCopy.expenseType,
        ),
      ),
      FinanceRow(FinanceCopy.amount, TransactionAmountText(t.amount, t.type)),
      if (t.category != null)
        FinanceRow(FinanceCopy.category, Text(t.category!)),
      if (t.account != null) FinanceRow(FinanceCopy.account, Text(t.account!)),
      if (t.description != null)
        FinanceRow(FinanceCopy.description, Text(t.description!)),
    ],
  );
}
