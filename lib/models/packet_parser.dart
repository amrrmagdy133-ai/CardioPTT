import 'dart:typed_data';

class CardioPacket {
  final int timestampUs;
  final bool leadOffPlus;
  final bool leadOffMinus;
  final bool isStreaming;
  final List<int> ecgSamples;
  final List<int> irSamples;
  final List<int> redSamples;

  const CardioPacket({
    required this.timestampUs,
    required this.leadOffPlus,
    required this.leadOffMinus,
    required this.isStreaming,
    required this.ecgSamples,
    required this.irSamples,
    required this.redSamples,
  });

  /// Parses ESP32 binary packet:
  /// [uint32 timestamp_us][uint8 flags][uint8 N][uint8 M]
  /// [N x int16 ecg][M x uint32 ir][M x uint32 red]
  static CardioPacket? parse(Uint8List bytes) {
    if (bytes.length < 7) return null;
    final bd = ByteData.sublistView(bytes);

    final timestampUs = bd.getUint32(0, Endian.little);
    final flags = bd.getUint8(4);
    final nEcg = bd.getUint8(5);
    final mPpg = bd.getUint8(6);

    final expectedLen = 7 + (nEcg * 2) + (mPpg * 4) + (mPpg * 4);
    if (bytes.length < expectedLen) return null;

    var offset = 7;
    final ecg = List<int>.filled(nEcg, 0);
    for (var i = 0; i < nEcg; i++) {
      ecg[i] = bd.getInt16(offset, Endian.little);
      offset += 2;
    }

    final ir = List<int>.filled(mPpg, 0);
    for (var i = 0; i < mPpg; i++) {
      ir[i] = bd.getUint32(offset, Endian.little);
      offset += 4;
    }

    final red = List<int>.filled(mPpg, 0);
    for (var i = 0; i < mPpg; i++) {
      red[i] = bd.getUint32(offset, Endian.little);
      offset += 4;
    }

    return CardioPacket(
      timestampUs: timestampUs,
      leadOffPlus: (flags & 0x01) != 0,
      leadOffMinus: (flags & 0x02) != 0,
      isStreaming: (flags & 0x04) != 0,
      ecgSamples: ecg,
      irSamples: ir,
      redSamples: red,
    );
  }
}
