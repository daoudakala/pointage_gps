import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';

import 'presence_queue_item.dart';
import 'presence_queue_repository.dart';

const _uuid = Uuid();

class ConfirmationManuelleUseCase {
  ConfirmationManuelleUseCase(this._queueRepository);

  final PresenceQueueRepository _queueRepository;

  Future<void> confirmer({required String zoneId}) async {
    final position = await Geolocator.getCurrentPosition();

    final item = PresenceQueueItem(
      clientEventId: _uuid.v4(),
      zoneId: zoneId,
      latitude: position.latitude,
      longitude: position.longitude,
      precisionMetres: position.accuracy,
      viaConfirmationManuelle: true,
      horodatageLocal: DateTime.now(),
      createdAt: DateTime.now(),
    );

    await _queueRepository.ajouter(item);
  }
}