import 'dart:io';

import 'package:audioplayers/audioplayers.dart';

class AudioPlayerService {
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;
  AudioPlayerService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  String? _currentFilePath;

  bool get isPlaying => _isPlaying;
  String? get currentFilePath => _currentFilePath;

  /// Configura o player com as configurações adequadas para iOS
  Future<void> _configurePlayer() async {
    try {
      // Configura o player para iOS
      await _audioPlayer.setPlayerMode(PlayerMode.mediaPlayer);
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);
    } catch (e) {
      print('Erro ao configurar player: $e');
    }
  }

  /// Método alternativo para reproduzir áudio no iOS
  Future<bool> _playAudioAlternative(String filePath) async {
    try {
      print('Tentando método alternativo de reprodução...');

      // Cria um novo player para evitar conflitos
      final alternativePlayer = AudioPlayer();

      // Configura o player alternativo
      await alternativePlayer.setPlayerMode(PlayerMode.mediaPlayer);
      await alternativePlayer.setReleaseMode(ReleaseMode.stop);

      // Tenta carregar o arquivo
      await alternativePlayer.setSourceDeviceFile(filePath);

      // Inicia a reprodução
      await alternativePlayer.resume();

      // Atualiza o player principal
      await _audioPlayer.dispose();
      // Note: Não podemos substituir _audioPlayer diretamente, então vamos usar o alternativo

      print('Método alternativo funcionou!');
      return true;
    } catch (e) {
      print('Método alternativo falhou: $e');
      return false;
    }
  }

  /// Reproduz um arquivo de áudio
  Future<bool> playAudio(String filePath) async {
    try {
      print('Tentando reproduzir áudio: $filePath');

      // Executa diagnóstico do arquivo
      final diagnosis = await diagnoseAudioFile(filePath);
      print('Diagnóstico: $diagnosis');

      // Valida o arquivo de áudio
      if (!await isValidAudioFile(filePath)) {
        print('Arquivo de áudio inválido: $filePath');
        return false;
      }

      // Para o áudio atual se estiver tocando
      if (_isPlaying) {
        await stopAudio();
      }

      // Configura o player
      await _configurePlayer();

      _currentFilePath = filePath;

      // Tenta diferentes métodos de carregamento
      bool success = false;

      try {
        // Primeiro tenta com setSourceDeviceFile
        await _audioPlayer.setSourceDeviceFile(filePath);
        success = true;
        print('Arquivo carregado com setSourceDeviceFile');
      } catch (e) {
        print('Erro com setSourceDeviceFile: $e');

        try {
          final fileUri = Uri.file(filePath).toString();
          await _audioPlayer.setSourceUrl(fileUri);
          success = true;
          print('Arquivo carregado com setSourceUrl: $fileUri');
        } catch (e2) {
          print('Erro com setSourceUrl: $e2');

          // Tenta método alternativo como último recurso
          try {
            success = await _playAudioAlternative(filePath);
            if (success) {
              print('Método alternativo funcionou!');
            }
          } catch (e3) {
            print('Método alternativo também falhou: $e3');
            throw Exception(
              'Não foi possível carregar o arquivo de áudio com nenhum método',
            );
          }
        }
      }

      if (success) {
        // Inicia a reprodução
        await _audioPlayer.resume();
        _isPlaying = true;
        print('Áudio iniciado com sucesso');
        return true;
      }

      return false;
    } catch (e) {
      print('Erro ao reproduzir áudio: $e');
      _isPlaying = false;
      _currentFilePath = null;
      return false;
    }
  }

  /// Pausa a reprodução do áudio
  Future<void> pauseAudio() async {
    try {
      if (_isPlaying) {
        await _audioPlayer.pause();
        _isPlaying = false;
        print('Áudio pausado');
      }
    } catch (e) {
      print('Erro ao pausar áudio: $e');
    }
  }

  /// Para a reprodução do áudio
  Future<void> stopAudio() async {
    try {
      if (_isPlaying) {
        await _audioPlayer.stop();
        _isPlaying = false;
        _currentFilePath = null;
        print('Áudio parado');
      }
    } catch (e) {
      print('Erro ao parar áudio: $e');
    }
  }

  /// Retoma a reprodução do áudio
  Future<void> resumeAudio() async {
    try {
      if (!_isPlaying && _currentFilePath != null) {
        await _audioPlayer.resume();
        _isPlaying = true;
        print('Áudio retomado');
      }
    } catch (e) {
      print('Erro ao retomar áudio: $e');
    }
  }

  /// Obtém a duração do áudio atual
  Future<Duration?> getDuration() async {
    try {
      return await _audioPlayer.getDuration();
    } catch (e) {
      print('Erro ao obter duração: $e');
      return null;
    }
  }

  /// Obtém a posição atual da reprodução
  Future<Duration?> getCurrentPosition() async {
    try {
      return await _audioPlayer.getCurrentPosition();
    } catch (e) {
      print('Erro ao obter posição atual: $e');
      return null;
    }
  }

  /// Define a posição da reprodução
  Future<void> seekTo(Duration position) async {
    try {
      await _audioPlayer.seek(position);
    } catch (e) {
      print('Erro ao buscar posição: $e');
    }
  }

  /// Libera recursos
  Future<void> dispose() async {
    await stopAudio();
    await _audioPlayer.dispose();
  }

  /// Verifica se um arquivo de áudio é válido
  Future<bool> isValidAudioFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        print('Arquivo não existe: $filePath');
        return false;
      }

      // Verifica se o arquivo tem tamanho mínimo
      final fileSize = await file.length();
      if (fileSize == 0) {
        print('Arquivo está vazio: $filePath');
        return false;
      }

      // Verifica se é um arquivo de áudio válido (AAC, M4A ou WAV)
      final bytes = await file.readAsBytes();
      if (bytes.length < 8) {
        print('Arquivo muito pequeno para ser um arquivo de áudio válido');
        return false;
      }

      // Verifica se é AAC (formato padrão do social_media_recorder)
      if (filePath.toLowerCase().endsWith('.aac')) {
        print('Arquivo AAC válido: $filePath ($fileSize bytes)');
        return true;
      }

      // Verifica se é M4A
      if (filePath.toLowerCase().endsWith('.m4a')) {
        // Verifica o header M4A (ftyp)
        if (bytes.length >= 8) {
          final ftypHeader = String.fromCharCodes(bytes.sublist(4, 8));
          if (ftypHeader == 'ftyp') {
            print('Arquivo M4A válido: $filePath ($fileSize bytes)');
            return true;
          }
        }
      }

      // Verifica se é WAV (formato antigo)
      if (filePath.toLowerCase().endsWith('.wav') && bytes.length >= 12) {
        final riffHeader = String.fromCharCodes(bytes.sublist(0, 4));
        final waveHeader = String.fromCharCodes(bytes.sublist(8, 12));

        if (riffHeader == 'RIFF' && waveHeader == 'WAVE') {
          print('Arquivo WAV válido: $filePath ($fileSize bytes)');
          return true;
        }
      }

      print('Arquivo não é um formato de áudio válido (AAC, M4A ou WAV)');
      return false;
    } catch (e) {
      print('Erro ao verificar arquivo de áudio: $e');
      return false;
    }
  }

  /// Método de diagnóstico para problemas de reprodução
  Future<Map<String, dynamic>> diagnoseAudioFile(String filePath) async {
    final diagnosis = <String, dynamic>{};

    try {
      final file = File(filePath);

      // Verifica existência
      diagnosis['exists'] = await file.exists();

      if (diagnosis['exists']) {
        // Verifica tamanho
        diagnosis['size'] = await file.length();

        // Verifica permissões
        diagnosis['readable'] = await file
            .readAsBytes()
            .then((_) => true)
            .catchError((_) => false);

        // Verifica se é arquivo de áudio válido (M4A ou WAV)
        diagnosis['validAudio'] = await isValidAudioFile(filePath);

        // Verifica URI
        diagnosis['fileUri'] = Uri.file(filePath).toString();

        // Verifica se o player está funcionando
        try {
          await _audioPlayer.setPlayerMode(PlayerMode.mediaPlayer);
          diagnosis['playerConfigurable'] = true;
        } catch (e) {
          diagnosis['playerConfigurable'] = false;
          diagnosis['playerConfigError'] = e.toString();
        }
      }
    } catch (e) {
      diagnosis['error'] = e.toString();
    }

    print('Diagnóstico do arquivo de áudio: $diagnosis');
    return diagnosis;
  }
}
