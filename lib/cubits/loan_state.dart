import '../models/loan.dart';

abstract class LoanState {}

class LoanInitial extends LoanState {}

class LoanLoading extends LoanState {}

class LoanLoaded extends LoanState {
  final List<Loan> loans;

  LoanLoaded(this.loans);
}

class LoanDetailLoaded extends LoanState {
  final Loan loan;

  LoanDetailLoaded(this.loan);
}

class LoanOperationSuccess extends LoanState {
  final String message;

  LoanOperationSuccess(this.message);
}

class LoanError extends LoanState {
  final String message;

  LoanError(this.message);
}
