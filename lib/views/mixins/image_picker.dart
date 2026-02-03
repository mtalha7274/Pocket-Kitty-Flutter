import 'dart:async';

import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/utils/helpers.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/view_constants.dart';
import '../../core/utils/ui_utils.dart';
import '../../main.dart';

mixin ImagePickerMixin {
  late CameraController cameraController;

  void loadCamera({Function()? onCameraLoaded}) {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    if (cameras.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showToast(ViewConstants.errorOpeningCamera);
        Navigator.pop(context);
      });
      return;
    }

    try {
      cameraController = CameraController(cameras[0], ResolutionPreset.max);
      cameraController.initialize().then((_) {
        onCameraLoaded?.call();
      }).catchError((Object e) {
        if (e is CameraException) {
          String errorMessage;
          switch (e.code) {
            case 'CameraAccessDenied':
              errorMessage = ViewConstants.cameraAccessDenied.tr();
              break;
            default:
              errorMessage = ViewConstants.errorOpeningCamera.tr();
              break;
          }

          WidgetsBinding.instance.addPostFrameCallback((_) {
            printLog(e);
            showToast(errorMessage);
            Navigator.pop(context);
          });
        }
      });
    } catch (e) {
      printLog('Camera controller initialization failed: $e');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showToast(ViewConstants.errorOpeningCamera);
        Navigator.pop(context);
      });
    }
  }

  Future<void> captureImage(
      {FutureOr<dynamic> Function(XFile)? onImageCaptured,
      bool crop = true}) async {
    if (!cameraController.value.isInitialized ||
        cameraController.value.isTakingPicture) {
      return;
    }

    try {
      final XFile file = await cameraController.takePicture();
      await onImageCaptured?.call(file);
    } on CameraException catch (e) {
      printLog('Error capturing image: $e');
    }
  }

  Future<void> pickImageFromGallery(
      {FutureOr<dynamic> Function(XFile)? onImagePicked,
      bool crop = true}) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        await onImagePicked?.call(image);
      }
    } catch (e) {
      printLog('Error picking image: $e');
    }
  }
}
