import 'package:flutter/foundation.dart';
import '../models/wage_model.dart';
import '../models/worker_model.dart';
import '../services/worker_service.dart';

class WorkerProvider extends ChangeNotifier {
  final WorkerService _service;

  WorkerProvider(this._service);

  List<WorkerModel> get workers => _service.getAllWorkers();

  List<WorkerModel> get activeWorkers =>
      workers.where((w) => w.isActive).toList();

  int get totalWorkersCount => workers.length;
  int get activeWorkersCount => activeWorkers.length;

  WorkerModel? getById(String id) => _service.getWorkerById(id);

  String nextWorkerId() => _service.generateNextWorkerId();

  List<WageHistoryModel> getWageHistory({String? workerId}) =>
      _service.getWageHistory(workerId: workerId);

  Map<String, int> get professionDistribution {
    final map = <String, int>{};
    for (final w in activeWorkers) {
      map[w.profession] = (map[w.profession] ?? 0) + 1;
    }
    return map;
  }

  WorkerModel addWorker(WorkerModel worker) {
    final created = _service.addWorker(worker);
    notifyListeners();
    return created;
  }

  WorkerModel updateWorker(WorkerModel worker) {
    final updated = _service.updateWorker(worker);
    notifyListeners();
    return updated;
  }

  WorkerModel toggleStatus(String workerId) {
    final updated = _service.toggleWorkerStatus(workerId);
    notifyListeners();
    return updated;
  }

  WorkerModel updateWage({
    required String workerId,
    required WageType wageType,
    required double dailyWage,
    double? monthlySalary,
    required double hourlyWage,
    required double overtimeRate,
    required double halfDayRate,
    required DateTime effectiveDate,
    required String changedBy,
    required String reason,
  }) {
    final updated = _service.updateWorkerWage(
      workerId: workerId,
      wageType: wageType,
      dailyWage: dailyWage,
      monthlySalary: monthlySalary,
      hourlyWage: hourlyWage,
      overtimeRate: overtimeRate,
      halfDayRate: halfDayRate,
      effectiveDate: effectiveDate,
      changedBy: changedBy,
      reason: reason,
    );
    notifyListeners();
    return updated;
  }

  void refresh() => notifyListeners();
}
