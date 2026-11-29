// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:image_picker/image_picker.dart';

import 'package:base_sdk/src/models/response/global_settings_response.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/img_service.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

/// Courier-only helpers carried out of paas_driver's host `AppHelpers` —
/// base_sdk's AppHelpers has no counterparts (they read deliveryman platform
/// settings or are courier-flow UI).
abstract class CourierHelpers {
  CourierHelpers._();

  /// Seconds a courier gets to accept a pushed order
  /// (`deliveryman_order_acceptance_time` platform setting).
  static int getAppDeliveryTime() {
    final List<SettingsData> settings = LocalStorage.getSettingsList();
    for (final setting in settings) {
      if (setting.key == 'deliveryman_order_acceptance_time') {
        return int.parse(setting.value ?? '30');
      }
    }
    return int.parse('30');
  }

  /// Whether the operator locked courier credential editing
  /// (`driver_can_edit_credentials` == "0").
  static bool getDriverCantEdit() {
    final List<SettingsData> settings = LocalStorage.getSettingsList();
    for (final setting in settings) {
      if (setting.key == 'driver_can_edit_credentials') {
        return setting.value == "0";
      }
    }
    return false;
  }

  /// Rasterises an asset for use as a map marker (home-page shop/user pins).
  static Future<Uint8List> getBytesFromAsset(String path, int width) async {
    ByteData data = await rootBundle.load(path);
    ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(),
        targetWidth: width);
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
  }

  /// Camera capture — base's ImgService only offers the gallery variants, so
  /// the host helper's camera path lives here.
  static Future<void> _getPhotoCamera(ValueChanged<String> onChange) async {
    XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.camera);
    } catch (ex) {
      debugPrint('===> trying to select image $ex');
    }
    if (file != null) {
      onChange.call(file.path);
    }
  }

  /// Camera / gallery / skip chooser used by the vehicle (car photo) flows.
  /// Drawn with base_sdk's shared sheet (Ray: no dialogs for choices). Camera
  /// and gallery hand the picked path to [onSuccess]; skip hands it ''.
  static Future<void> openDialogImagePicker({
    required BuildContext context,
    required ValueChanged<String> onSuccess,
  }) async {
    final choice = await showAppSheet<_PhotoSource>(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHead(
            icon: FlutterRemix.camera_line,
            title: AppHelpers.getTranslation(TrKeys.selectPhoto),
          ),
          AppSheetOption(
            icon: FlutterRemix.camera_lens_line,
            title: AppHelpers.getTranslation(TrKeys.takePhoto),
            onTap: () => Navigator.pop(ctx, _PhotoSource.camera),
          ),
          AppSheetOption(
            icon: FlutterRemix.gallery_line,
            title: AppHelpers.getTranslation(TrKeys.chooseFromLibrary),
            onTap: () => Navigator.pop(ctx, _PhotoSource.gallery),
          ),
          const SizedBox(height: 2),
          AppSheetButton(
            AppHelpers.getTranslation(TrKeys.skip),
            kind: AppSheetButtonKind.outline,
            onTap: () => Navigator.pop(ctx, _PhotoSource.skip),
          ),
        ],
      ),
    );
    if (choice == _PhotoSource.camera) {
      await _getPhotoCamera(onSuccess);
    } else if (choice == _PhotoSource.gallery) {
      await ImgService.getPhotoGallery(onSuccess);
    } else if (choice == _PhotoSource.skip) {
      onSuccess.call('');
    }
  }
}

enum _PhotoSource { camera, gallery, skip }
