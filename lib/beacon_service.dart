// lib/beacon_service.dart  —  VERSIÓN CON DIAGNÓSTICO
// BLE iBeacon scanner usando flutter_blue_plus.
// Esta versión imprime en consola TODO lo que detecta para diagnosticar.

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

// ═══════════════════════════════════════════════════════════
//  CONSTANTES — deben coincidir con el firmware ESP32
// ═══════════════════════════════════════════════════════════

const String kHuellaSonoraUUIDRaw = 'e2c56db5dffb48d2b060d0f5a71096e0';
const int kSiteMajor = 1;
const int kRssiInmediato = -60;
const int kRssiCerca = -75;
const int kHisteresisDelta = 5;
const int kRssiSmoothSamples = 3;
const Duration kCooldown = Duration(seconds: 30);

// MODO DIAGNÓSTICO: si es true, ignora el filtro de UUID/Major
// y acepta CUALQUIER iBeacon. Útil para probar. Ponlo en false para producción.
const bool kDebugAcceptAnyBeacon = true;

// ═══════════════════════════════════════════════════════════
//  Zona de proximidad
// ═══════════════════════════════════════════════════════════

enum ProximityZone { lejos, cerca, inmediato }

extension ProximityZoneLabel on ProximityZone {
  String get label => switch (this) {
        ProximityZone.lejos     => 'Lejos',
        ProximityZone.cerca     => 'Cerca',
        ProximityZone.inmediato => 'Inmediato',
      };
}

// ═══════════════════════════════════════════════════════════
//  Estado de una baliza detectada
// ═══════════════════════════════════════════════════════════

class BeaconState {
  final int minor;
  final int rssiSmoothed;
  final ProximityZone zone;
  final bool played;

  const BeaconState({
    required this.minor,
    required this.rssiSmoothed,
    required this.zone,
    this.played = false,
  });

  BeaconState copyWith({int? rssiSmoothed, ProximityZone? zone, bool? played}) =>
      BeaconState(
        minor: minor,
        rssiSmoothed: rssiSmoothed ?? this.rssiSmoothed,
        zone: zone ?? this.zone,
        played: played ?? this.played,
      );
}

// ═══════════════════════════════════════════════════════════
//  Parser iBeacon
// ═══════════════════════════════════════════════════════════

class _IBeaconData {
  final String uuid;
  final int major;
  final int minor;
  final int txPower;
  const _IBeaconData({
    required this.uuid,
    required this.major,
    required this.minor,
    required this.txPower,
  });
}

_IBeaconData? _parseIBeacon(ScanResult result) {
  final mfrData = result.advertisementData.manufacturerData;

  // Prefer Apple company ID (0x004C) — the standard iBeacon spec.
  // Fall back to any other company ID that carries the iBeacon payload format,
  // which some ESP32 libraries emit under a different (or custom) company ID.
  List<int>? payload = mfrData[0x004C];
  if (payload == null) {
    for (final entry in mfrData.entries) {
      if (entry.value.length >= 23 &&
          entry.value[0] == 0x02 &&
          entry.value[1] == 0x15) {
        payload = entry.value;
        break;
      }
    }
  }

  if (payload == null || payload.length < 23) return null;
  if (payload[0] != 0x02 || payload[1] != 0x15) return null;

  final uuidBytes = Uint8List.fromList(payload.sublist(2, 18));
  final uuid = uuidBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  final major = (payload[18] << 8) | payload[19];
  final minor = (payload[20] << 8) | payload[21];
  final txPower = payload[22].toSigned(8);

  return _IBeaconData(uuid: uuid, major: major, minor: minor, txPower: txPower);
}

// ═══════════════════════════════════════════════════════════
//  BeaconService
// ═══════════════════════════════════════════════════════════

class BeaconService extends ChangeNotifier {
  Map<int, BeaconState> get beacons => Map.unmodifiable(_beacons);
  bool get isScanning => _scanSubscription != null;

  void Function(int minor)? onTriggered;
  void Function(int minor)? onApproach;

  final Map<int, BeaconState> _beacons    = {};
  final Map<int, List<int>>   _rssiBuffer = {};
  final Map<int, DateTime>    _lastPlayed = {};
  StreamSubscription<List<ScanResult>>? _scanSubscription;

Future<void> start() async {
    final adapterState = await FlutterBluePlus.adapterState.first;
    if (adapterState != BluetoothAdapterState.on) {
      throw Exception('Bluetooth está apagado. Actívalo en Ajustes del celular.');
    }

    _scanSubscription = FlutterBluePlus.scanResults.listen(
      _onScanResults,
      onError: (e) => debugPrint('[BeaconService] Error: $e'),
    );

    await FlutterBluePlus.startScan(
      continuousUpdates: true,
      androidScanMode: AndroidScanMode.lowLatency,   // <-- LÍNEA CLAVE QUE FALTABA
      androidUsesFineLocation: true,
    );

    debugPrint('[BeaconService] ✅ Escaneo BLE iniciado (lowLatency).');
  }

  /// Detiene el escaneo. notify=false al destruir el objeto.
  Future<void> stop({bool notify = true}) async {
    _scanSubscription?.cancel();
    _scanSubscription = null;
    _beacons.clear();
    _rssiBuffer.clear();
    if (notify) notifyListeners();
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
    debugPrint('[BeaconService] Escaneo BLE detenido.');
  }

  void allowReplay(int minor) {
    if (_beacons.containsKey(minor)) {
      _beacons[minor] = _beacons[minor]!.copyWith(played: false);
      _lastPlayed.remove(minor);
      notifyListeners();
    }
  }

  void simulateTrigger(int minor) {
    debugPrint('[BeaconService] 🧪 SIMULANDO disparo estación $minor');
    onTriggered?.call(minor);
  }

  void _onScanResults(List<ScanResult> results) {
    final now = DateTime.now();
    final detectedMinors = <int>{};

    for (final result in results) {
      // ─── DIAGNÓSTICO: imprime TODO dispositivo con cualquier manufacturer data ───
      final mfrData = result.advertisementData.manufacturerData;
      if (mfrData.isNotEmpty) {
        for (final entry in mfrData.entries) {
          final hex = entry.value
              .map((b) => b.toRadixString(16).padLeft(2, '0'))
              .join(' ');
          debugPrint('[DIAG] MfrData company=0x${entry.key.toRadixString(16).padLeft(4, '0')} '
              'data=$hex '
              'RSSI=${result.rssi} '
              'nombre="${result.advertisementData.advName}"');
        }
        final beacon = _parseIBeacon(result);
        if (beacon != null) {
          debugPrint('[DIAG] iBeacon detectado → '
              'UUID=${beacon.uuid.substring(0, 8)}... '
              'Major=${beacon.major} Minor=${beacon.minor} '
              'RSSI=${result.rssi}');
        }
      }

      final beacon = _parseIBeacon(result);
      if (beacon == null) continue;

      // ─── Filtro (relajado en modo debug) ───
      if (!kDebugAcceptAnyBeacon) {
        if (beacon.uuid != kHuellaSonoraUUIDRaw) continue;
        if (beacon.major != kSiteMajor) continue;
      }

      final minor   = beacon.minor;
      final rawRssi = result.rssi;
      if (minor == 0) continue;

      detectedMinors.add(minor);

      final buf = _rssiBuffer.putIfAbsent(minor, () => []);
      buf.add(rawRssi);
      if (buf.length > kRssiSmoothSamples) buf.removeAt(0);
      final smoothed = buf.reduce((a, b) => a + b) ~/ buf.length;

      final prevZone = _beacons[minor]?.zone ?? ProximityZone.lejos;
      final newZone  = _classifyZone(smoothed, prevZone);

      final lastPlayed = _lastPlayed[minor];
      final cooldownOk = lastPlayed == null ||
          now.difference(lastPlayed) >= kCooldown;
      final wasPlayed = _beacons[minor]?.played ?? false;
      final nowPlayed = wasPlayed && !cooldownOk;

      _beacons[minor] = BeaconState(
        minor: minor,
        rssiSmoothed: smoothed,
        zone: newZone,
        played: nowPlayed,
      );

      if (newZone == ProximityZone.inmediato && !nowPlayed) {
        _beacons[minor] = _beacons[minor]!.copyWith(played: true);
        _lastPlayed[minor] = now;
        debugPrint('[BeaconService] ✅ DISPARO estación $minor');
        onTriggered?.call(minor);
      }

      if (newZone == ProximityZone.cerca && prevZone == ProximityZone.lejos) {
        debugPrint('[BeaconService] 📢 APROXIMACIÓN estación $minor');
        onApproach?.call(minor);
      }
    }

    for (final minor in _beacons.keys.toList()) {
      if (!detectedMinors.contains(minor)) {
        _beacons[minor] = _beacons[minor]!.copyWith(zone: ProximityZone.lejos);
      }
    }

    notifyListeners();
  }

  ProximityZone _classifyZone(int rssi, ProximityZone current) {
    switch (current) {
      case ProximityZone.lejos:
        if (rssi >= kRssiInmediato + kHisteresisDelta) return ProximityZone.inmediato;
        if (rssi >= kRssiCerca + kHisteresisDelta) return ProximityZone.cerca;
        return ProximityZone.lejos;
      case ProximityZone.cerca:
        if (rssi >= kRssiInmediato + kHisteresisDelta) return ProximityZone.inmediato;
        if (rssi <  kRssiCerca    - kHisteresisDelta) return ProximityZone.lejos;
        return ProximityZone.cerca;
      case ProximityZone.inmediato:
        if (rssi < kRssiInmediato - kHisteresisDelta) return ProximityZone.cerca;
        return ProximityZone.inmediato;
    }
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _scanSubscription = null;
    FlutterBluePlus.stopScan().catchError((_) {});
    super.dispose();
  }
}