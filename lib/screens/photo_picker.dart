import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';

class PhotoPicker {
  static Future<File?> pickAndCropImage(BuildContext context) async {
    final ImagePicker picker = ImagePicker();

    // Диалог выбора источника: камера или галерея
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera),
              title: const Text('Сделать фото'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Выбрать из галереи'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return null;

    try {
      final XFile? pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (pickedFile == null) return null;

      // Удалён параметр `cropStyle`, так как он больше не поддерживается в новых версиях image_cropper
      final CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: null, // Полностью свободная обрезка (не фиксируем соотношение)
        compressQuality: 90,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Обрезка фото',
            toolbarColor: const Color(0xFFFFE65100),
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false, // Позволяет свободно менять размер рамки
          ),
          IOSUiSettings(
            title: 'Обрезка фото',
          ),
        ],
      );

      return croppedFile != null ? File(croppedFile.path) : null;
    } catch (e, stack) {
      debugPrint('Ошибка при выборе/обрезке фото: $e');
      debugPrint('Stack: $stack');
      return null;
    }
  }
}