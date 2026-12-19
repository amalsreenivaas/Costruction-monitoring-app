import 'package:flutter/foundation.dart';
import '../models/site_model.dart';
import '../models/worker_model.dart';
import '../services/site_service.dart';

class SiteProvider extends ChangeNotifier {
  final SiteService _service;
  final VoidCallback? onCrossModuleChange;

  SiteProvider(this._service, {this.onCrossModuleChange});

  List<SiteModel> get sites => _service.getAllSites();

  SiteModel? getById(String siteId) => _service.getSiteById(siteId);

  String nextSiteId() => _service.generateNextSiteId();

  List<WorkerModel> getWorkersForSite(String siteId) =>
      _service.getWorkersForSite(siteId);

  SiteModel addSite(SiteModel site) {
    final created = _service.addSite(site);
    notifyListeners();
    return created;
  }

  SiteModel updateSite(SiteModel site) {
    final updated = _service.updateSite(site);
    notifyListeners();
    return updated;
  }

  void transferWorker({
    required String workerId,
    required String targetSiteId,
  }) {
    _service.transferWorker(workerId: workerId, targetSiteId: targetSiteId);
    notifyListeners();
    onCrossModuleChange?.call();
  }

  void refresh() => notifyListeners();
}
