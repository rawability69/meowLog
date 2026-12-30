import 'package:image_picker/image_picker.dart';

class PickedMedia {
  const PickedMedia({
    required this.localFilePath,
    required this.mediaType, // 'image' | 'video'
  });

  final String localFilePath;
  final String mediaType;
}

abstract class MediaPickerService {
  Future<PickedMedia?> pickImage();
  Future<PickedMedia?> pickVideo();
}

class ImagePickerMediaService implements MediaPickerService {
  ImagePickerMediaService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedMedia?> pickImage() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return null;
    return PickedMedia(localFilePath: file.path, mediaType: 'image');
  }

  @override
  Future<PickedMedia?> pickVideo() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return null;
    return PickedMedia(localFilePath: file.path, mediaType: 'video');
  }
}

class FakeMediaPickerService implements MediaPickerService {
  FakeMediaPickerService({this.nextImage, this.nextVideo});

  PickedMedia? nextImage;
  PickedMedia? nextVideo;

  @override
  Future<PickedMedia?> pickImage() async => nextImage;

  @override
  Future<PickedMedia?> pickVideo() async => nextVideo;
}
