import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';
import 'package:shotti_app/core/logging/app_logger.dart';

/// Abstract level sensor interface for testability.
abstract class BaseLevelSensorService {
  Stream<double> get rollAngleStream;
  void dispose();
}

/// Service computing phone roll/horizon angle from hardware accelerometer events.
class LevelSensorService implements BaseLevelSensorService {
  StreamSubscription<AccelerometerEvent>? _subscription;
  final StreamController<double> _rollController =
      StreamController<double>.broadcast();

  @override
  Stream<double> get rollAngleStream => _rollController.stream;

  LevelSensorService() {
    _startListening();
  }

  void _startListening() {
    try {
      _subscription = accelerometerEventStream().listen(
        (event) {
          // Calculate roll angle in degrees (-90 to +90)
          // When holding phone upright in portrait, y is ~9.8 and x is ~0.
          final angleRadians = math.atan2(event.x, event.y);
          final angleDegrees = angleRadians * (180.0 / math.pi);
          _rollController.add(angleDegrees);
        },
        onError: (error) {
          AppLogger.w(
            'Accelerometer sensor unavailable: $error',
            component: 'LevelSensorService',
          );
          _rollController.add(0.0);
        },
      );
    } catch (e) {
      AppLogger.w(
        'Accelerometer subscription failed: $e',
        component: 'LevelSensorService',
      );
      _rollController.add(0.0);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _rollController.close();
  }
}
