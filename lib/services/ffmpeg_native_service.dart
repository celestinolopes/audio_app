import 'dart:async';

import 'package:flutter/services.dart';

/// Serviço para comunicação nativa com FFmpeg usando Platform Channels
class FFmpegNativeService {
  static const MethodChannel _channel = MethodChannel('ffmpeg_native');

  /// Executa um comando FFmpeg nativo
  ///
  /// [command] - Comando FFmpeg (ex: "-i input.mp4 -c:v libx264 output.mp4")
  /// [inputPath] - Caminho do arquivo de entrada
  /// [outputPath] - Caminho do arquivo de saída
  ///
  /// Retorna um Map com:
  /// - success: bool - Se o comando foi executado com sucesso
  /// - output: String - Saída do comando
  /// - duration: int - Duração em milissegundos
  /// - error: String? - Mensagem de erro se houver
  static Future<Map<String, dynamic>> executeCommand({
    required String command,
    String? inputPath,
    String? outputPath,
  }) async {
    try {
      print('Executando comando FFmpeg nativo: $command');

      final result = await _channel.invokeMethod('executeFFmpeg', {
        'command': command,
        'inputPath': inputPath,
        'outputPath': outputPath,
      });

      print('Resultado FFmpeg: $result');

      // Converte o resultado para o tipo correto
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      } else {
        return {
          'success': false,
          'error': 'Resultado inválido do Platform Channel',
          'output': '',
          'duration': 0,
        };
      }
    } on PlatformException catch (e) {
      print('Erro na plataforma: ${e.message}');
      return {
        'success': false,
        'error': e.message,
        'output': '',
        'duration': 0,
      };
    } catch (e) {
      print('Erro geral: $e');
      return {
        'success': false,
        'error': e.toString(),
        'output': '',
        'duration': 0,
      };
    }
  }

  /// Converte áudio para AAC
  static Future<Map<String, dynamic>> convertToAAC({
    required String inputPath,
    required String outputPath,
    int bitrate = 128,
  }) async {
    final command =
        '-i "$inputPath" -c:a aac -b:a ${bitrate}k -y "$outputPath"';

    return await executeCommand(
      command: command,
      inputPath: inputPath,
      outputPath: outputPath,
    );
  }

  /// Converte áudio para MP3
  static Future<Map<String, dynamic>> convertToMP3({
    required String inputPath,
    required String outputPath,
    int bitrate = 128,
  }) async {
    final command =
        '-i "$inputPath" -c:a libmp3lame -b:a ${bitrate}k -y "$outputPath"';

    return await executeCommand(
      command: command,
      inputPath: inputPath,
      outputPath: outputPath,
    );
  }

  /// Converte áudio para WAV
  static Future<Map<String, dynamic>> convertToWAV({
    required String inputPath,
    required String outputPath,
    int sampleRate = 44100,
  }) async {
    final command = '-i "$inputPath" -ar $sampleRate -ac 2 -y "$outputPath"';

    return await executeCommand(
      command: command,
      inputPath: inputPath,
      outputPath: outputPath,
    );
  }

  /// Extrai áudio de um vídeo
  static Future<Map<String, dynamic>> extractAudio({
    required String videoPath,
    required String outputPath,
    String format = 'aac',
  }) async {
    String command;
    switch (format.toLowerCase()) {
      case 'mp3':
        command =
            '-i "$videoPath" -vn -c:a libmp3lame -b:a 128k -y "$outputPath"';
        break;
      case 'wav':
        command = '-i "$videoPath" -vn -ar 44100 -ac 2 -y "$outputPath"';
        break;
      default:
        command = '-i "$videoPath" -vn -c:a aac -b:a 128k -y "$outputPath"';
    }

    return await executeCommand(
      command: command,
      inputPath: videoPath,
      outputPath: outputPath,
    );
  }

  /// Corta um arquivo de áudio
  static Future<Map<String, dynamic>> trimAudio({
    required String inputPath,
    required String outputPath,
    required Duration startTime,
    required Duration duration,
  }) async {
    final startSeconds = startTime.inSeconds;
    final durationSeconds = duration.inSeconds;

    final command =
        '-i "$inputPath" -ss $startSeconds -t $durationSeconds -c copy -y "$outputPath"';

    return await executeCommand(
      command: command,
      inputPath: inputPath,
      outputPath: outputPath,
    );
  }

  /// Aplica fade in/out no áudio
  static Future<Map<String, dynamic>> applyFade({
    required String inputPath,
    required String outputPath,
    Duration? fadeIn,
    Duration? fadeOut,
  }) async {
    String command = '-i "$inputPath"';

    if (fadeIn != null) {
      command += ' -af "afade=t=in:st=0:d=${fadeIn.inMilliseconds / 1000.0}"';
    }

    if (fadeOut != null) {
      command += ' -af "afade=t=out:st=0:d=${fadeOut.inMilliseconds / 1000.0}"';
    }

    command += ' -y "$outputPath"';

    return await executeCommand(
      command: command,
      inputPath: inputPath,
      outputPath: outputPath,
    );
  }

  /// Obtém informações sobre um arquivo de mídia
  static Future<Map<String, dynamic>> getMediaInfo(String filePath) async {
    final command = '-i "$filePath" -f null -';

    final result = await executeCommand(command: command, inputPath: filePath);

    // Parse da saída para extrair informações
    return _parseMediaInfo(result['output'] ?? '');
  }

  /// Parse das informações de mídia da saída do FFmpeg
  static Map<String, dynamic> _parseMediaInfo(String output) {
    final info = <String, dynamic>{
      'duration': 0,
      'bitrate': 0,
      'sampleRate': 0,
      'channels': 0,
      'format': '',
    };

    try {
      // Extrai duração
      final durationMatch = RegExp(
        r'Duration: (\d{2}):(\d{2}):(\d{2}\.\d{2})',
      ).firstMatch(output);
      if (durationMatch != null) {
        final hours = int.parse(durationMatch.group(1)!);
        final minutes = int.parse(durationMatch.group(2)!);
        final seconds = double.parse(durationMatch.group(3)!);
        info['duration'] = (hours * 3600 + minutes * 60 + seconds).round();
      }

      // Extrai bitrate
      final bitrateMatch = RegExp(r'(\d+) kb/s').firstMatch(output);
      if (bitrateMatch != null) {
        info['bitrate'] = int.parse(bitrateMatch.group(1)!);
      }

      // Extrai sample rate
      final sampleRateMatch = RegExp(r'(\d+) Hz').firstMatch(output);
      if (sampleRateMatch != null) {
        info['sampleRate'] = int.parse(sampleRateMatch.group(1)!);
      }

      // Extrai canais
      final channelsMatch = RegExp(r'(\d+) channels').firstMatch(output);
      if (channelsMatch != null) {
        info['channels'] = int.parse(channelsMatch.group(1)!);
      }

      // Extrai formato
      final formatMatch = RegExp(
        r'Stream #0:0: Audio: (\w+)',
      ).firstMatch(output);
      if (formatMatch != null) {
        info['format'] = formatMatch.group(1)!;
      }
    } catch (e) {
      print('Erro ao fazer parse das informações: $e');
    }

    return info;
  }

  /// Verifica se o FFmpeg está disponível na plataforma
  static Future<bool> isFFmpegAvailable() async {
    try {
      final result = await _channel.invokeMethod('isFFmpegAvailable');
      return result == true;
    } catch (e) {
      print('Erro ao verificar disponibilidade do FFmpeg: $e');
      return false;
    }
  }

  /// Obtém a versão do FFmpeg
  static Future<String?> getFFmpegVersion() async {
    try {
      final result = await _channel.invokeMethod('getFFmpegVersion');
      return result;
    } catch (e) {
      print('Erro ao obter versão do FFmpeg: $e');
      return null;
    }
  }
}
