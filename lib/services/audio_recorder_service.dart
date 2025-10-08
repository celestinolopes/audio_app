import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:social_media_recorder/audio_encoder_type.dart';
import 'package:social_media_recorder/screen/social_media_recorder.dart';

class AudioRecorderService {
  static final AudioRecorderService _instance =
      AudioRecorderService._internal();
  factory AudioRecorderService() => _instance;
  AudioRecorderService._internal();

  bool _isRecording = false;
  String? _currentRecordingPath;
  Duration _recordingDuration = Duration.zero;
  Function(String)? _onRecordingComplete;

  bool get isRecording => _isRecording;
  String? get currentRecordingPath => _currentRecordingPath;
  Duration get recordingDuration => _recordingDuration;

  /// Verifica se está rodando no simulador
  bool get isSimulator {
    if (Platform.isIOS) {
      // No iOS, verifica se está no simulador
      return Platform.environment['SIMULATOR_DEVICE_NAME'] != null;
    }
    return false;
  }

  /// Solicita permissão para acessar o microfone
  Future<bool> requestMicrophonePermission() async {
    print('Solicitando permissão de microfone...');
    final status = await Permission.microphone.request();
    print('Resultado da solicitação de permissão: $status');
    return status == PermissionStatus.granted;
  }

  /// Verifica e solicita permissão se necessário
  Future<bool> checkAndRequestPermission() async {
    final currentStatus = await Permission.microphone.status;
    print('Status atual da permissão: $currentStatus');

    if (currentStatus == PermissionStatus.granted) {
      print('Permissão já concedida');
      return true;
    }

    if (currentStatus == PermissionStatus.denied) {
      print('Permissão negada, solicitando...');
      return await requestMicrophonePermission();
    }

    if (currentStatus == PermissionStatus.permanentlyDenied) {
      print('Permissão permanentemente negada, abrindo configurações...');
      // Se a permissão foi permanentemente negada, abrir configurações
      await openAppSettings();
      return false;
    }

    print('Status desconhecido, solicitando permissão...');
    return await requestMicrophonePermission();
  }

  /// Inicia a gravação de áudio
  Future<bool> startRecording() async {
    try {
      print('Tentando iniciar gravação com social_media_recorder...');

      // Verifica se já está gravando
      if (_isRecording) {
        print('Já está gravando, cancelando...');
        return false;
      }

      // Verifica e solicita permissão se necessário
      print('Verificando permissões...');
      final hasPermission = await checkAndRequestPermission();
      print('Tem permissão: $hasPermission');

      if (!hasPermission) {
        print('Permissão negada, não é possível iniciar gravação');
        return false;
      }

      // Obtém o diretório de documentos
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _currentRecordingPath = '${directory.path}/recording_$timestamp.aac';

      print('Caminho da gravação: $_currentRecordingPath');

      // Verifica se está no simulador
      if (isSimulator) {
        print('Executando no simulador - simulando gravação...');
        _isRecording = true;
        _recordingDuration = Duration.zero;
        return true;
      }

      // Para o social_media_recorder, a gravação é controlada pelo widget
      // Este método apenas prepara o estado
      _isRecording = true;
      _recordingDuration = Duration.zero;

      print('Preparado para gravação com social_media_recorder!');
      return true;
    } catch (e) {
      print('Erro ao preparar gravação: $e');
      _isRecording = false;
      _currentRecordingPath = null;
      return false;
    }
  }

  /// Para a gravação de áudio
  Future<String?> stopRecording() async {
    try {
      if (!_isRecording) {
        print('Não há gravação ativa para parar');
        return null;
      }

      print('Parando gravação...');

      // No simulador, simula a parada da gravação
      if (isSimulator) {
        print('Simulador detectado - simulando parada da gravação...');
        _isRecording = false;
        // Cria um arquivo simulado para teste
        if (_currentRecordingPath != null) {
          final file = File(_currentRecordingPath!);
          await file.writeAsBytes(
            List.filled(1024, 0),
          ); // Arquivo simulado de 1KB
          print('Arquivo simulado criado: $_currentRecordingPath');
        }
        return _currentRecordingPath;
      }

      // Para o social_media_recorder, a parada é controlada pelo widget
      _isRecording = false;

      print('Gravação parada. Caminho: $_currentRecordingPath');

      if (_currentRecordingPath != null &&
          File(_currentRecordingPath!).existsSync()) {
        final fileSize = await File(_currentRecordingPath!).length();
        print(
          'Arquivo de gravação salvo: $_currentRecordingPath ($fileSize bytes)',
        );
        return _currentRecordingPath;
      } else {
        print('Arquivo de gravação não foi encontrado ou não existe');
        return null;
      }
    } catch (e) {
      print('Erro ao parar gravação: $e');
      _isRecording = false;
      return null;
    }
  }

  /// Define o callback para quando a gravação for completada
  void setOnRecordingComplete(Function(String) callback) {
    _onRecordingComplete = callback;
  }

  /// Chama o callback quando a gravação é completada
  void onRecordingComplete(String filePath, String timeString) {
    _currentRecordingPath = filePath;
    // Converte a string de tempo para Duration
    _recordingDuration = _parseTimeString(timeString);
    _isRecording = false;

    print('Gravação completada: $filePath');
    
    if (_onRecordingComplete != null) {
      _onRecordingComplete!(filePath);
    }
  }

  /// Converte string de tempo para Duration
  Duration _parseTimeString(String timeString) {
    try {
      // Formato esperado: "00:05" (minutos:segundos)
      final parts = timeString.split(':');
      if (parts.length == 2) {
        final minutes = int.parse(parts[0]);
        final seconds = int.parse(parts[1]);
        return Duration(minutes: minutes, seconds: seconds);
      }
    } catch (e) {
      print('Erro ao converter tempo: $e');
    }
    return Duration.zero;
  }

  /// Cancela a gravação atual
  Future<void> cancelRecording() async {
    try {
      if (_isRecording) {
        _isRecording = false;

        // Remove o arquivo se existir
        if (_currentRecordingPath != null &&
            File(_currentRecordingPath!).existsSync()) {
          await File(_currentRecordingPath!).delete();
        }
        _currentRecordingPath = null;
      }
    } catch (e) {
      print('Erro ao cancelar gravação: $e');
    }
  }

  /// Verifica se o microfone está disponível
  Future<bool> hasPermission() async {
    // No simulador, sempre retorna true para permitir teste da interface
    if (isSimulator) {
      print('Executando no simulador - simulando permissão disponível');
      return true;
    }
    return await Permission.microphone.isGranted;
  }

  /// Libera recursos
  Future<void> dispose() async {
    if (_isRecording) {
      await cancelRecording();
    }
  }

  /// Obtém a duração da gravação atual (em segundos)
  Future<Duration?> getRecordingDuration() async {
    if (!_isRecording) {
      return _recordingDuration;
    }

    try {
      // Retorna a duração atual da gravação
      return _recordingDuration;
    } catch (e) {
      print('Erro ao obter duração: $e');
    }

    return null;
  }

  /// Cria o widget SocialMediaRecorder
  Widget createRecorderWidget() {
    return SocialMediaRecorder(
      startRecording: () {
        print('Gravação iniciada pelo widget!');
        _isRecording = true;
        _recordingDuration = Duration.zero;
      },
      stopRecording: (time) {
        print('Gravação parada pelo widget! Duração: $time');
        _recordingDuration = _parseTimeString(time);
      },
      sendRequestFunction: (soundFile, time) {
        print('Arquivo de áudio salvo: ${soundFile.path}');
        onRecordingComplete(soundFile.path, time);
      },
      encode: AudioEncoderType.AAC,
    );
  }
}
