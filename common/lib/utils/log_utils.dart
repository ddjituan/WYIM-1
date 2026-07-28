import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

enum LogLevel { verbose, debug, info, warning, error }

class LogUtils {
  static LogUtils? _instance;
  static LogUtils get instance => _instance ??= LogUtils._();

  LogUtils._();

  String? _logDirectory;
  bool _isInitialized = false;
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd HH:mm:ss.SSS');
  final DateFormat _fileDateFormat = DateFormat('yyyy-MM-dd');
  Future<void> _writeLock = Future.value();

  /// Initialize the logger.
  /// [logDir] Optional. If provided, logs will be written to this directory.
  /// If not provided, a default directory will be chosen based on the platform.
  Future<void> init({String? logDir}) async {
    if (_isInitialized) return;

    if (logDir != null) {
      _logDirectory = logDir;
    } else {
      _logDirectory = await _getDefaultLogDirectory();
    }

    if (_logDirectory != null) {
      final dir = Directory(_logDirectory!);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _isInitialized = true;
      i('LogUtils', 'Logger initialized. Log directory: $_logDirectory');
      debugPrint('Logger initialized. Log directory: $_logDirectory');
    } else {
      debugPrint('Failed to get log directory.');
    }
  }

  Future<String?> _getDefaultLogDirectory() async {
    try {
      Directory? dir;
      if (Platform.isAndroid) {
        // Android: /storage/emulated/0/Android/data/<package_name>/files/logs
        dir = await getExternalStorageDirectory();
      } else if (Platform.isIOS) {
        // iOS: <Application_Home>/Documents/logs
        dir = await getApplicationDocumentsDirectory();
      } else if (Platform.isMacOS) {
        // macOS: /Users/<User>/Documents/logs
        dir = await getApplicationDocumentsDirectory();
      } else if (Platform.isWindows) {
        // Windows: <Executable_Dir>/logs
        dir = Directory(File(Platform.resolvedExecutable).parent.path);
      } else {
        dir = await getApplicationDocumentsDirectory();
      }

      if (dir != null) {
        return '${dir.path}/logs';
      }
    } catch (e) {
      debugPrint('Error getting default log directory: $e');
    }
    return null;
  }

  void v(String tag, String message) => _log(LogLevel.verbose, tag, message);
  void d(String tag, String message) => _log(LogLevel.debug, tag, message);
  void i(String tag, String message) => _log(LogLevel.info, tag, message);
  void w(String tag, String message) => _log(LogLevel.warning, tag, message);
  void e(String tag, String message, [Object? error, StackTrace? stackTrace]) =>
      _log(LogLevel.error, tag, message, error, stackTrace);

  void _log(
    LogLevel level,
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    final now = DateTime.now();
    final timeStr = _dateFormat.format(now);
    final levelStr = level.toString().split('.').last.toUpperCase();

    final logMessage = '[$timeStr] [$levelStr] [$tag] $message';
    final fullLog = error != null
        ? '$logMessage\nError: $error\nStackTrace:\n$stackTrace'
        : logMessage;

    // Print to console (debug only)
    if (kDebugMode) {
      debugPrint(fullLog);
    }

    // Write to file
    if (_isInitialized) {
      _writeToFile(now, fullLog);
    }
  }

  Future<void> _writeToFile(DateTime time, String log) async {
    return;
    if (_logDirectory == null) return;

    _writeLock = _writeLock.then((_) async {
      final dateStr = _fileDateFormat.format(time);
      final fileName = 'log_$dateStr.txt';
      final filePath = '$_logDirectory/$fileName';
      final file = File(filePath);

      try {
        await file.writeAsString('$log\n', mode: FileMode.append);
      } catch (e) {
        debugPrint('Failed to write log to file: $e');
      }
    });
    await _writeLock;
  }

  /// Get the current log directory path
  String? get logDirectory => _logDirectory;
}
