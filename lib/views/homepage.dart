import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../config/router/app_router.dart';
import '../config/router/app_routes.dart';
import 'mixins/image_editor.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> with ImageEditorMixin {
  File? image;
  bool isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: body()),
    );
  }

  Widget body() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return SizedBox(
      width: double.maxFinite,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null) Image.file(image!),
          Align(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton(
                  onPressed: onCameraTapped, child: Text('Pick Image')),
              const SizedBox(height: 20),
              ElevatedButton(
                  onPressed: () {
                    AppRouter.pushNamed(
                        context, AppRoutes.createPetProfile.path);
                  },
                  child: Text('Create Profile')),
            ],
          ))
        ],
      ),
    );
  }

  void onCameraTapped() {
    AppRouter.pushNamed(context, AppRoutes.camera.path, arguments: {
      'onImageCaptured': (XFile selectedImage) async {
        setState(() {
          isLoading = true;
        });
        final croppedFilePath = await cropImage(selectedImage);
        final compressedImage =
            await compressImage(File(croppedFilePath ?? selectedImage.path));
        setState(() {
          image = compressedImage;
          isLoading = false;
        });
      }
    });
  }
}
