import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/image_asset_provider.dart';
import '../services/image_asset_store.dart';

const _previewOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemStatusBarContrastEnforced: false,
  systemNavigationBarContrastEnforced: false,
  systemNavigationBarDividerColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.light,
);

class MediaPreviewPage extends StatefulWidget {
  const MediaPreviewPage({required this.paths, this.initialPage = 0, super.key});

  final List<String> paths;
  final int initialPage;

  @override
  State<MediaPreviewPage> createState() => _MediaPreviewPageState();
}

class _MediaPreviewPageState extends State<MediaPreviewPage> {
  late final PageController _pageController;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(0, widget.paths.length - 1);
    _pageController = PageController(initialPage: _currentPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _previewOverlayStyle,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: widget.paths.length,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) => _PreviewImage(path: widget.paths[index]),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      tooltip: text.cancel,
                      color: Colors.white,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                    const Spacer(),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: FutureBuilder<int?>(
                          future: imageAssetStore.sizeOf(widget.paths[_currentPage]),
                          builder: (context, snapshot) => Text(
                            '${_currentPage + 1}/${widget.paths.length}  ${text.fileSize}: ${snapshot.data == null ? '-' : text.formatFileSize(snapshot.data!)}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewImage extends StatelessWidget {
  const _PreviewImage({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: imageAssetStore.absolutePath(path),
      builder: (context, snapshot) {
        final absolutePath = snapshot.data;
        final provider = absolutePath == null
            ? null
            : imageProviderForPath(absolutePath);
        if (provider == null) {
          return const Center(
            child: Icon(Icons.broken_image_outlined, color: Colors.white, size: 64),
          );
        }
        return Center(
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 5,
            boundaryMargin: const EdgeInsets.all(48),
            child: Image(image: provider, fit: BoxFit.contain),
          ),
        );
      },
    );
  }
}
