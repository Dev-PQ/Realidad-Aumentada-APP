import 'package:ar_flutter_plugin/ar_flutter_plugin.dart';
import 'package:ar_flutter_plugin/datatypes/node_types.dart';
import 'package:ar_flutter_plugin/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin/models/ar_node.dart';

class ARService {
  Future<bool> addARModel(ARObjectManager objectManager, String url) async {
    try {
      var newNode = ARNode(
        type: NodeType.webGLB,
        uri: url,
      );
      return await objectManager.addNode(newNode) ?? false;
    } catch (e) {
      return false;
    }
  }
}
