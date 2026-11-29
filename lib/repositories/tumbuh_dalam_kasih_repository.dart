import '../models/tumbuh_dalam_kasih.dart';
import '../services/tumbuh_dalam_kasih_service.dart';

class TumbuhDalamKasihRepository {
  final TumbuhDalamKasihService _service;

  TumbuhDalamKasihRepository(this._service);

  Future<List<TumbuhDalamKasih>> getPostingan() {
    return _service.getPostingan();
  }
}
