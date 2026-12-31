import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../downloads/application/downloads_providers.dart';
import '../../downloads/data/download_store.dart';
import '../../offline/data/offline_library.dart';

/// Reads the picture at [url], an address the library repository gave: from
/// the server or, for one kept beside a download, from this device.
ImageProvider pictureAt(Uri url, DownloadStore? store) {
  if (url.scheme != storedPictureScheme) return NetworkImage(url.toString());
  final [itemId, name] = url.pathSegments;
  return ResizeImage.resizeIfNeeded(
    int.tryParse(url.queryParameters['width'] ?? ''),
    null,
    StoredPicture(store, itemId, name),
  );
}

/// A picture kept beside the download [itemId] under [name].
@immutable
class StoredPicture extends ImageProvider<StoredPicture> {
  const StoredPicture(this.store, this.itemId, this.name);

  final DownloadStore? store;
  final String itemId;
  final String name;

  @override
  Future<StoredPicture> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    StoredPicture key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _load(decode),
    scale: 1,
    debugLabel: '$itemId/$name',
  );

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final bytes = await store?.readExtra(itemId, name);
      if (bytes == null || bytes.isEmpty) {
        throw StateError('no picture $name of $itemId here');
      }
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } on Object {
      // Not remembered as broken: it may come with another download.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is StoredPicture &&
      other.store == store &&
      other.itemId == itemId &&
      other.name == name;

  @override
  int get hashCode => Object.hash(store, itemId, name);
}

/// The picture at [url] ([pictureAt]), as `Image.network` shows one.
class LibraryPicture extends ConsumerWidget {
  const LibraryPicture(
    this.url, {
    super.key,
    this.fit,
    this.alignment = Alignment.center,
    this.excludeFromSemantics = false,
    this.errorBuilder,
    this.frameBuilder,
  });

  final Uri url;
  final BoxFit? fit;
  final AlignmentGeometry alignment;
  final bool excludeFromSemantics;
  final ImageErrorWidgetBuilder? errorBuilder;
  final ImageFrameBuilder? frameBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Image(
    image: pictureAt(url, ref.watch(downloadStoreProvider)),
    fit: fit,
    alignment: alignment,
    excludeFromSemantics: excludeFromSemantics,
    errorBuilder: errorBuilder,
    frameBuilder: frameBuilder,
  );
}
