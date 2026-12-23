import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../data/catalog_store.dart';

/// Asks where the photo should come from and returns its path in app storage,
/// or null if the person chose none. [noPhoto] adds a "No photo" choice.
Future<String?> pickPhoto(BuildContext context, {bool noPhoto = false}) async {
  final messenger = ScaffoldMessenger.of(context);
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (icon, label, value) in [
          (Icons.photo_camera_outlined, 'take_photo'.tr, ImageSource.camera),
          (Icons.photo_library_outlined, 'choose_gallery'.tr, ImageSource.gallery),
          if (noPhoto) (Icons.close, 'no_photo'.tr, null),
        ])
          ListTile(
            minTileHeight: 64,
            leading: Icon(icon),
            title: Text(label, style: Theme.of(context).textTheme.titleMedium),
            onTap: () => Navigator.pop(context, value),
          ),
      ]),
    ),
  );
  if (source == null) return null;
  try {
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 90);
    return x == null ? null : await Get.find<CatalogStore>().importImage(x.path);
  } catch (e) {
    debugPrint('pickPhoto failed: $e');
    messenger.showSnackBar(SnackBar(content: Text('photo_failed'.tr)));
    return null;
  }
}
