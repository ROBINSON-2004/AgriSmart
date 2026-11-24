import 'package:flutter/foundation.dart';
import '../models/node_model.dart';
import '../repositories/node_repository.dart';

class NodeProvider extends ChangeNotifier {
  final NodeRepository _repository;

  List<NodeModel> _nodes = [];
  NodeModel? _selectedNode;
  bool _isLoading = false;
  String? _errorMessage;

  NodeProvider(this._repository);

  List<NodeModel> get nodes => _nodes;
  NodeModel? get selectedNode => _selectedNode;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalNodes => _nodes.length;
  int get activeNodes => _nodes.where((n) => n.activo).length;
  int get inactiveNodes => _nodes.where((n) => !n.activo).length;

  void selectNode(NodeModel? node) {
    _selectedNode = node;
    notifyListeners();
  }

  Future<void> fetchNodes() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _nodes = await _repository.getNodes();
      if (_nodes.isNotEmpty && _selectedNode == null) {
        _selectedNode = _nodes.first;
      } else if (_selectedNode != null) {
        // Actualizar referencia al nodo seleccionado
        _selectedNode = _nodes.firstWhere(
          (n) => n.idNodo == _selectedNode!.idNodo,
          orElse: () => _nodes.first,
        );
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
