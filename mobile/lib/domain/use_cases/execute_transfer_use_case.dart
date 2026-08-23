import 'package:uuid/uuid.dart';
import '../../core/utils/result.dart';
import '../../core/utils/validators.dart';
import '../models/transaction_record.dart';
import '../models/wallet.dart';
import '../repositories/wallet_repository_contract.dart';

/// Domain Use Case enforcing client-side invariants & idempotency keys
/// before submitting a fund transfer.
class ExecuteTransferUseCase {
  ExecuteTransferUseCase({
    required WalletRepositoryContract repository,
    Uuid? uuid,
  })  : _repository = repository,
        _uuid = uuid ?? const Uuid();

  final WalletRepositoryContract _repository;
  final Uuid _uuid;

  Future<Result<TransactionRecord>> call({
    required Wallet wallet,
    required String recipientHandle,
    required String recipientName,
    required int amountMinor,
    required String category,
    String note = '',
  }) async {
    if (wallet.isFrozen) {
      return const Failure<TransactionRecord>(
        'Your wallet is frozen. Unfreeze it before sending money.',
        code: 'WALLET_FROZEN',
      );
    }

    final validationError = InputValidators.transferAmount(
      amountMinor,
      wallet.balanceMinor,
      wallet.singleLimitMinor,
    );
    if (validationError != null) {
      return Failure<TransactionRecord>(validationError, code: 'VALIDATION_ERROR');
    }

    final handleError = InputValidators.handle(recipientHandle);
    if (handleError != null) {
      return Failure<TransactionRecord>(handleError, code: 'INVALID_RECIPIENT');
    }

    return _repository.sendTransfer(
      recipientHandle: recipientHandle.trim().replaceFirst('@', '').toLowerCase(),
      recipientName: recipientName,
      amountMinor: amountMinor,
      category: category,
      note: note.trim(),
      idempotencyKey: 'mob-${_uuid.v4()}',
    );
  }
}
