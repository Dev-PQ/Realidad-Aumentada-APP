import 'package:flutter_test/flutter_test.dart';
import 'package:realidadaumentada_geoloca_app/core/ar/ar_service.dart';
import 'package:ar_flutter_plugin/managers/ar_object_manager.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

// Mock de ARObjectManager
class MockARObjectManager extends Mock implements ARObjectManager {}

void main() {
  test('Debería agregar un modelo AR correctamente', () async {
    final arService = ARService();
    final mockManager = MockARObjectManager();

    when(mockManager.addNode(any as dynamic))
        .thenAnswer((_) async => true); // Si ARNode es el tipo esperado
    final result = await arService.addARModel(
        mockManager, "https://example.com/modelo.glb");

    expect(result, isTrue);
  });
}
