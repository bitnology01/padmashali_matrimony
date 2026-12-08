import 'package:flutter/material.dart';

class FullScreenPhotoPage extends StatelessWidget {
  const FullScreenPhotoPage({
    super.key,
    required this.photo,
    required this.title,
    required this.initials,
    required this.color,
    required this.photoIndex,
    required this.totalPhotos,
  });

  final String photo;
  final String title;
  final String initials;
  final Color color;
  final int photoIndex;
  final int totalPhotos;

  @override
  Widget build(BuildContext context) {
    final isNetwork =
        photo.startsWith('http://') || photo.startsWith('https://');
    final isAsset = photo.startsWith('assets/');

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('$title ($photoIndex/$totalPhotos)'),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: isNetwork
              ? Image.network(
                  photo,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    );
                  },
                  errorBuilder: (_, _, _) => _PhotoFallback(
                    initials: initials,
                    color: color,
                    label: title,
                  ),
                )
              : isAsset
                  ? Image.asset(photo, fit: BoxFit.contain)
                  : _PhotoFallback(
                      initials: initials,
                      color: color,
                      label: photo,
                    ),
        ),
      ),
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback({
    required this.initials,
    required this.color,
    required this.label,
  });

  final String initials;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      height: 360,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: color,
            child: Text(
              initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Icon(Icons.photo_outlined, color: Colors.white70, size: 32),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
