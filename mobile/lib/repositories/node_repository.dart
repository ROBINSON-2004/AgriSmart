import '../models/node_model.dart';
import '../services/api_service.dart';

class NodeRepository {
  final ApiService _apiService;

  NodeRepository(this._apiService);

  Future<List<NodeModel>> getNodes() async {
    final rawList = await _apiService.getNodes();
    return rawList
        .map((json) => NodeModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
