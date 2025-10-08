import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class ShareService {
  static final ShareService _instance = ShareService._internal();
  factory ShareService() => _instance;
  ShareService._internal();

  /// Compartilha um arquivo de áudio
  Future<bool> shareAudioFile(String filePath, {BuildContext? context}) async {
    try {
      final file = File(filePath);

      if (!await file.exists()) {
        throw Exception('Arquivo não encontrado: $filePath');
      }

      // Compartilha o arquivo
      await Share.shareXFiles(
        [XFile(filePath)],
        text: 'Gravação de áudio compartilhada',
        subject: 'Gravação de áudio',
        sharePositionOrigin:
            context != null ? _getSharePositionOrigin(context) : null,
      );

      return true;
    } catch (e) {
      print('Erro ao compartilhar arquivo: $e');
      return false;
    }
  }

  /// Compartilha múltiplos arquivos de áudio
  Future<bool> shareMultipleAudioFiles(
    List<String> filePaths, {
    BuildContext? context,
  }) async {
    try {
      final files = <XFile>[];

      for (final path in filePaths) {
        final file = File(path);
        if (await file.exists()) {
          files.add(XFile(path));
        }
      }

      if (files.isEmpty) {
        throw Exception('Nenhum arquivo válido encontrado');
      }

      await Share.shareXFiles(
        files,
        text: 'Gravações de áudio compartilhadas',
        subject: 'Gravações de áudio',
        sharePositionOrigin:
            context != null ? _getSharePositionOrigin(context) : null,
      );

      return true;
    } catch (e) {
      print('Erro ao compartilhar arquivos: $e');
      return false;
    }
  }

  /// Compartilha texto com informações sobre a gravação
  Future<bool> shareRecordingInfo(
    String filePath, {
    String? additionalText,
    BuildContext? context,
  }) async {
    try {
      final file = File(filePath);

      if (!await file.exists()) {
        throw Exception('Arquivo não encontrado: $filePath');
      }

      final fileName = file.path.split('/').last;
      final fileSize = await file.length();
      final fileSizeMB = (fileSize / (1024 * 1024)).toStringAsFixed(2);

      final text =
          '''
🎵 Gravação de Áudio

📁 Arquivo: $fileName
📊 Tamanho: $fileSizeMB MB
📅 Data: ${DateTime.now().toString().split(' ')[0]}

${additionalText ?? ''}
      '''.trim();

      await Share.shareXFiles(
        [XFile(filePath)],
        text: text,
        subject: 'Gravação de áudio - $fileName',
        sharePositionOrigin:
            context != null ? _getSharePositionOrigin(context) : null,
      );

      return true;
    } catch (e) {
      print('Erro ao compartilhar informações da gravação: $e');
      return false;
    }
  }

  /// Obtém a posição de origem para compartilhamento no iOS
  Rect? _getSharePositionOrigin(BuildContext context) {
    try {
      final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
      if (renderBox != null) {
        final size = renderBox.size;
        final position = renderBox.localToGlobal(Offset.zero);
        return Rect.fromLTWH(position.dx, position.dy, size.width, size.height);
      }
    } catch (e) {
      print('Erro ao obter posição de origem: $e');
    }
    return null;
  }
}
