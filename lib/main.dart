import 'dart:async';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'services/audio_player_service.dart';
import 'services/audio_recorder_service.dart';
import 'services/ffmpeg_native_service.dart';
import 'services/share_service.dart';
import 'widgets/play_button.dart';
import 'widgets/recording_button.dart';
import 'widgets/recording_status.dart';
import 'widgets/share_button.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gravador de Áudio',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const AudioRecorderPage(),
    );
  }
}

class AudioRecorderPage extends StatefulWidget {
  const AudioRecorderPage({super.key});

  @override
  State<AudioRecorderPage> createState() => _AudioRecorderPageState();
}

class _AudioRecorderPageState extends State<AudioRecorderPage> {
  /// Solicita permissão para usar o microfone
  /// Retorna true se a permissão foi concedida, false caso contrário
  Future<bool> solicitarPermissaoMicrofone() async {
    try {
      // Verifica o status atual da permissão
      PermissionStatus status = await Permission.microphone.status;

      print('Status atual da permissão do microfone: $status');

      // Se já está concedida, retorna true
      if (status.isGranted) {
        print('Permissão do microfone já concedida');
        return true;
      }

      // Se foi negada permanentemente
      if (status.isPermanentlyDenied) {
        print('Permissão do microfone negada permanentemente');
        // Abre as configurações do app
        await openAppSettings();
        return false;
      }

      // Se está negada ou ainda não foi solicitada
      if (status.isDenied || status.isRestricted) {
        print('Solicitando permissão do microfone...');

        // Solicita a permissão
        PermissionStatus novoStatus = await Permission.microphone.request();

        print('Novo status da permissão: $novoStatus');

        // Verifica se foi concedida
        if (novoStatus.isGranted) {
          print('Permissão do microfone concedida!');
          return true;
        } else if (novoStatus.isPermanentlyDenied) {
          print('Permissão negada permanentemente, abrindo configurações...');
          await openAppSettings();
          return false;
        } else {
          print('Permissão do microfone negada pelo usuário');
          return false;
        }
      }

      return false;
    } catch (e) {
      print('Erro ao solicitar permissão do microfone: $e');
      return false;
    }
  }

  final AudioRecorderService _audioRecorder = AudioRecorderService();
  final ShareService _shareService = ShareService();
  final AudioPlayerService _audioPlayer = AudioPlayerService();

  final bool _isRecording = false;
  String? _lastRecordingPath;
  final Duration _recordingDuration = Duration.zero;
  Timer? _recordingTimer;
  bool _hasPermission = false;
  bool _isPlaying = false;
  bool _showRecorderWidget = false;
  bool _isConverting = false;
  String? _convertedFilePath;

  @override
  void initState() {
    super.initState();
    _initializePermissions();
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _initializePermissions() async {
    print('Inicializando permissões...');
    await _checkPermission();
    print('Permissão inicial: $_hasPermission');
    if (!_hasPermission) {
      print('Solicitando permissão...');
      await _requestPermission();
      print('Permissão após solicitação: $_hasPermission');
    }
  }

  Future<void> _checkPermission() async {
    final hasPermission = await _audioRecorder.hasPermission();
    setState(() {
      _hasPermission = hasPermission;
    });
  }

  Future<void> _requestPermission() async {
    try {
      final hasPermission = await _audioRecorder.checkAndRequestPermission();
      setState(() {
        _hasPermission = hasPermission;
      });

      if (hasPermission) {
        _showSuccessSnackBar(
          'Permissão concedida! Agora você pode gravar áudio.',
        );
      } else {
        _showErrorSnackBar(
          'Permissão negada. Para usar o aplicativo, ative o acesso ao microfone nas configurações.',
        );
      }
    } catch (e) {
      print('Erro ao solicitar permissão: $e');
    }
  }

  Future<void> _toggleRecording() async {
    print(
      'Toggle recording chamado. _isRecording: $_isRecording, _hasPermission: $_hasPermission',
    );

    if (_showRecorderWidget) {
      print('Escondendo widget de gravação...');
      setState(() {
        _showRecorderWidget = false;
      });
    } else {
      print('Mostrando widget de gravação...');
      // Verifica permissão antes de mostrar o widget
      if (!_hasPermission) {
        print('Sem permissão, solicitando...');
        await _requestPermission();
        if (!_hasPermission) {
          print('Permissão ainda negada após solicitação');
          return;
        }
      }

      // Configura o callback para quando a gravação for completada
      _audioRecorder.setOnRecordingComplete((filePath) {
        setState(() {
          _lastRecordingPath = filePath;
          _showRecorderWidget = false;
        });
        _showSuccessSnackBar('Gravação salva com sucesso!');
      });

      setState(() {
        _showRecorderWidget = true;
      });
    }
  }

  Future<void> _shareRecording() async {
    // Prioriza o arquivo convertido (WAV) se disponível, senão usa o original
    String? fileToShare;
    String fileType;

    if (_convertedFilePath != null) {
      fileToShare = _convertedFilePath;
      fileType = 'WAV convertido';
    } else if (_lastRecordingPath != null) {
      fileToShare = _lastRecordingPath;
      fileType = 'áudio original';
    } else {
      _showErrorSnackBar('Nenhuma gravação disponível para compartilhar.');
      return;
    }

    final success = await _shareService.shareRecordingInfo(
      fileToShare!,
      additionalText: 'Gravado com o Gravador de Áudio ($fileType)',
      context: context,
    );

    if (success) {
      _showSuccessSnackBar('Compartilhando $fileType...');
    } else {
      _showErrorSnackBar('Erro ao compartilhar $fileType.');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _togglePlayback() async {
    if (_lastRecordingPath == null) {
      _showErrorSnackBar('Nenhuma gravação disponível para reproduzir.');
      return;
    }

    if (_isPlaying) {
      await _audioPlayer.pauseAudio();
      setState(() {
        _isPlaying = false;
      });
    } else {
      final success = await _audioPlayer.playAudio(_lastRecordingPath!);
      if (success) {
        setState(() {
          _isPlaying = true;
        });
        _showSuccessSnackBar('Reproduzindo gravação...');
      } else {
        _showErrorSnackBar('Erro ao reproduzir gravação.');
      }
    }
  }

  /// Converte o áudio gravado para formato WAV
  Future<void> _convertToWAV() async {
    if (_lastRecordingPath == null) {
      _showErrorSnackBar('Nenhuma gravação disponível para converter.');
      return;
    }

    setState(() {
      _isConverting = true;
    });

    try {
      // Gera o caminho do arquivo WAV convertido no cache
      final originalPath = _lastRecordingPath!;
      final cacheDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final wavPath = '${cacheDir.path}/converted_audio_$timestamp.wav';

      print('Convertendo áudio para WAV...');
      print('Arquivo original: $originalPath');
      print('Arquivo WAV (cache): $wavPath');

      // Converte usando FFmpegC
      final result = await FFmpegNativeService.convertToWAV(
        inputPath: originalPath,
        outputPath: wavPath,
        sampleRate: 44100,
      );

      setState(() {
        _isConverting = false;
      });

      // Verifica se o resultado é válido
      if (result['success'] == true) {
        setState(() {
          _convertedFilePath = wavPath;
        });
        _showSuccessSnackBar('Áudio convertido para WAV e salvo no cache!');
        print('Conversão bem-sucedida: $wavPath');
      } else {
        final error = result['error'] ?? 'Erro desconhecido';
        _showErrorSnackBar('Erro na conversão: $error');
        print('Erro na conversão: $error');
      }
    } catch (e) {
      setState(() {
        _isConverting = false;
      });
      _showErrorSnackBar('Erro ao converter áudio: $e');
      print('Erro ao converter áudio: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gravador de Áudio'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        centerTitle: true,
        actions: [],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Status da gravação
              RecordingStatus(
                isRecording: _isRecording,
                recordingPath: _lastRecordingPath,
                duration: _isRecording ? _recordingDuration : null,
              ),

              const SizedBox(height: 40),

              // Botão principal de gravação ou widget de gravação
              if (_showRecorderWidget) ...[
                // Widget de gravação do social_media_recorder
                SizedBox(
                  height: 200,
                  child: _audioRecorder.createRecorderWidget(),
                ),
                const SizedBox(height: 20),
                // Botão para fechar o widget de gravação
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _showRecorderWidget = false;
                    });
                  },
                  icon: const Icon(Icons.close),
                  label: const Text('Fechar Gravação'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ] else ...[
                // Botão para iniciar gravação
                RecordingButton(
                  isRecording: _isRecording,
                  onPressed: () => _toggleRecording(),
                  tooltip:
                      _hasPermission
                          ? 'Iniciar gravação'
                          : 'Solicitar permissão e iniciar gravação',
                ),
              ],

              const SizedBox(height: 20),

              // Texto de instrução
              const SizedBox(height: 40),

              // Botões de reprodução, conversão e compartilhamento
              if (_lastRecordingPath != null && !_showRecorderWidget) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Botão de reprodução
                    Column(
                      children: [
                        PlayButton(
                          isPlaying: _isPlaying,
                          onPressed: _togglePlayback,
                          tooltip:
                              _isPlaying
                                  ? 'Pausar reprodução'
                                  : 'Reproduzir gravação',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isPlaying ? 'Pausar' : 'Reproduzir',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                    ),

                    // Botão de conversão para WAV
                    Column(
                      children: [
                        ElevatedButton(
                          onPressed: _isConverting ? null : _convertToWAV,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            shape: const CircleBorder(),
                            padding: const EdgeInsets.all(16),
                          ),
                          child:
                              _isConverting
                                  ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                  : const Icon(Icons.transform, size: 24),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isConverting ? 'Convertendo...' : 'Para WAV',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                    ),

                    // Botão de compartilhamento
                    Column(
                      children: [
                        ShareButton(
                          onPressed: _shareRecording,
                          isEnabled: true,
                          tooltip:
                              _convertedFilePath != null
                                  ? 'Compartilhar WAV convertido'
                                  : 'Compartilhar gravação original',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _convertedFilePath != null
                              ? 'Compartilhar WAV'
                              : 'Compartilhar',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 20),

              // Informações sobre arquivo convertido
              if (_convertedFilePath != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(height: 8),
                      Text(
                        'Arquivo WAV Criado no Cache',
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(
                          color: Colors.green[800],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Arquivo: ${_convertedFilePath!.split('/').last}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.green[700],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Localização: Cache do dispositivo',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.green[600],
                          fontStyle: FontStyle.italic,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () {
                          // Mostra informações detalhadas do arquivo no cache
                          _showSuccessSnackBar(
                            'Arquivo WAV salvo no cache: ${_convertedFilePath!.split('/').last}',
                          );
                        },
                        icon: const Icon(Icons.info, size: 18),
                        label: const Text('Ver Detalhes'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Informações sobre permissões
              if (!_hasPermission) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.warning, color: Colors.orange),
                      const SizedBox(height: 8),
                      Text(
                        'Permissão necessária',
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(
                          color: Colors.orange[800],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Este aplicativo precisa de acesso ao microfone para gravar áudio.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.orange[700],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _requestPermission,
                        icon: const Icon(Icons.mic, size: 18),
                        label: const Text('Solicitar Permissão'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
