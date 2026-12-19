import '../models/site_model.dart';
import '../models/worker_model.dart';
import 'local_demo_store.dart';

abstract class SiteService {
  List<SiteModel> getAllSites();
  SiteModel? getSiteById(String siteId);
  String generateNextSiteId();
  SiteModel addSite(SiteModel site);
  SiteModel updateSite(SiteModel site);
  List<WorkerModel> getWorkersForSite(String siteId);
  void transferWorker({required String workerId, required String targetSiteId});
}

class LocalSiteService implements SiteService {
  final LocalDemoStore _store;

  LocalSiteService(this._store);

  @override
  List<SiteModel> getAllSites() => List.unmodifiable(_store.sites);

  @override
  SiteModel? getSiteById(String siteId) => _store.findSite(siteId);

  @override
  String generateNextSiteId() {
    var maxNum = _store.sites.length;
    for (final s in _store.sites) {
      final numPart = int.tryParse(s.id.replaceAll(RegExp(r'\D'), ''));
      if (numPart != null && numPart > maxNum) maxNum = numPart;
    }
    return 'SITE${(maxNum + 1).toString().padLeft(2, '0')}';
  }

  @override
  SiteModel addSite(SiteModel site) {
    final id = site.id.trim().isEmpty ? _store.nextSiteId() : site.id;
    final created = site.copyWith(id: id);
    _store.sites.add(created);
    return created;
  }

  @override
  SiteModel updateSite(SiteModel site) {
    final idx = _store.sites.indexWhere((s) => s.id == site.id);
    if (idx == -1) {
      throw Exception('Site ${site.id} not found');
    }
    _store.sites[idx] = site;
    return site;
  }

  @override
  List<WorkerModel> getWorkersForSite(String siteId) {
    return _store.workers.where((w) => w.assignedSiteId == siteId).toList();
  }

  @override
  void transferWorker({
    required String workerId,
    required String targetSiteId,
  }) {
    final wIdx = _store.workers.indexWhere((w) => w.id == workerId);
    if (wIdx == -1) throw Exception('Worker $workerId not found');
    final site = _store.findSite(targetSiteId);
    if (site == null) throw Exception('Target site $targetSiteId not found');

    _store.workers[wIdx] = _store.workers[wIdx].copyWith(
      assignedSiteId: targetSiteId,
    );
  }
}
