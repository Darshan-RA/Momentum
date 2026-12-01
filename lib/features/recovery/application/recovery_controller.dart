import '../../contract/application/contract_controller.dart';

class RecoveryController {
  RecoveryController({required ContractController contract})
    : _contract = contract;

  final ContractController _contract;

  /// Starts a smaller session. Returns false if one is already running.
  Future<bool> startSmaller(int minutes, {String? taskId}) =>
      _contract.quickStart(taskId: taskId, minutes: minutes);
}
