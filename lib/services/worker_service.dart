import '../core/utils/formatters.dart';
import '../models/wage_model.dart';
import '../models/worker_model.dart';
import 'local_demo_store.dart';

abstract class WorkerService {
  List<WorkerModel> getAllWorkers();
  WorkerModel? getWorkerById(String id);
  String generateNextWorkerId();
  WorkerModel addWorker(WorkerModel worker);
  WorkerModel updateWorker(WorkerModel worker);
  WorkerModel toggleWorkerStatus(String workerId);
  WorkerModel updateWorkerWage({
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
  });
  List<WageHistoryModel> getWageHistory({String? workerId});
}

class LocalWorkerService implements WorkerService {
  final LocalDemoStore _store;

  LocalWorkerService(this._store);

  @override
  List<WorkerModel> getAllWorkers() => List.unmodifiable(_store.workers);

  @override
  WorkerModel? getWorkerById(String id) => _store.findWorker(id);

  @override
  String generateNextWorkerId() {
    var maxNum = _store.workers.length;
    for (final w in _store.workers) {
      final numPart = int.tryParse(w.id.replaceAll(RegExp(r'\D'), ''));
      if (numPart != null && numPart > maxNum) maxNum = numPart;
    }
    return 'WRK${(maxNum + 1).toString().padLeft(4, '0')}';
  }

  @override
  WorkerModel addWorker(WorkerModel worker) {
    final id = worker.id.trim().isEmpty ? _store.nextWorkerId() : worker.id;
    final created = worker.copyWith(id: id);
    _store.workers.insert(0, created);

    // Seed initial wage history record
    _store.wageHistory.insert(
      0,
      WageHistoryModel(
        id: _store.nextWageId(),
        workerId: created.id,
        workerName: created.fullName,
        wageType: WageType.daily,
        dailyWage: created.dailyWage,
        monthlySalary: created.monthlySalary,
        hourlyWage: created.hourlyWage,
        overtimeRate: created.overtimeRate,
        halfDayRate: created.halfDayRate,
        effectiveDate: created.joiningDate,
        changedBy: _store.adminUser.fullName,
        reason: 'Initial joining wage rate',
      ),
    );
    return created;
  }

  @override
  WorkerModel updateWorker(WorkerModel worker) {
    final idx = _store.workers.indexWhere((w) => w.id == worker.id);
    if (idx == -1) {
      throw Exception('Worker ${worker.id} not found');
    }
    _store.workers[idx] = worker;
    return worker;
  }

  @override
  WorkerModel toggleWorkerStatus(String workerId) {
    final idx = _store.workers.indexWhere((w) => w.id == workerId);
    if (idx == -1) {
      throw Exception('Worker $workerId not found');
    }
    final current = _store.workers[idx];
    final nextStatus = current.isActive
        ? WorkerStatus.inactive
        : WorkerStatus.active;
    final updated = current.copyWith(status: nextStatus);
    _store.workers[idx] = updated;
    return updated;
  }

  @override
  WorkerModel updateWorkerWage({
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
    final idx = _store.workers.indexWhere((w) => w.id == workerId);
    if (idx == -1) {
      throw Exception('Worker $workerId not found');
    }
    final worker = _store.workers[idx];
    final updated = worker.copyWith(
      dailyWage: dailyWage,
      monthlySalary: monthlySalary ?? dailyWage * 26,
      hourlyWage: hourlyWage,
      overtimeRate: overtimeRate,
      halfDayRate: halfDayRate,
    );
    _store.workers[idx] = updated;

    _store.wageHistory.insert(
      0,
      WageHistoryModel(
        id: _store.nextWageId(),
        workerId: worker.id,
        workerName: worker.fullName,
        wageType: wageType,
        dailyWage: dailyWage,
        monthlySalary: monthlySalary ?? dailyWage * 26,
        hourlyWage: hourlyWage,
        overtimeRate: overtimeRate,
        halfDayRate: halfDayRate,
        effectiveDate: effectiveDate,
        changedBy: changedBy,
        reason: reason.trim().isEmpty
            ? 'Wage updated on ${AppFormatters.date(effectiveDate)}'
            : reason.trim(),
      ),
    );

    return updated;
  }

  @override
  List<WageHistoryModel> getWageHistory({String? workerId}) {
    final list = workerId == null
        ? List<WageHistoryModel>.from(_store.wageHistory)
        : _store.wageHistory.where((h) => h.workerId == workerId).toList();
    list.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));
    return list;
  }
}
