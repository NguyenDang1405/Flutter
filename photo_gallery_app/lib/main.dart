import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const PhotoGalleryApp());
}

class PhotoGalleryApp extends StatefulWidget {
  const PhotoGalleryApp({super.key});
  @override
  State<PhotoGalleryApp> createState() => _PhotoGalleryAppState();
}

class _PhotoGalleryAppState extends State<PhotoGalleryApp> {
  ThemeMode _mode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Photo Gallery',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.pink), useMaterial3: true),
      darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.pink, brightness: Brightness.dark), useMaterial3: true),
      themeMode: _mode,
      home: GalleryScreen(
        isDark: _mode == ThemeMode.dark,
        onToggleTheme: (v) => setState(() => _mode = v ? ThemeMode.dark : ThemeMode.light),
      ),
    );
  }
}

class GalleryScreen extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onToggleTheme;
  const GalleryScreen({super.key, required this.isDark, required this.onToggleTheme});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final List<File> _images = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  Future<void> _loadImages() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final paths = prefs.getStringList('photos_v1') ?? [];
    _images
      ..clear()
      ..addAll(paths.map((p) => File(p)).where((f) => f.existsSync()));
    setState(() => _loading = false);
  }

  Future<void> _saveImages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('photos_v1', _images.map((f) => f.path).toList());
  }

  Future<Directory> _appImagesDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final photos = Directory('${dir.path}/photos');
    if (!photos.existsSync()) photos.createSync(recursive: true);
    return photos;
  }

  Future<void> _addFromCamera() async {
    final ok = await _ensurePermission();
    if (!ok) return;
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
    if (xfile == null) return;
    await _storePickedFile(xfile);
  }

  Future<void> _addFromGallery() async {
    final ok = await _ensurePermission(); // on Android 13+ photos permission
    if (!ok) return;
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (xfile == null) return;
    await _storePickedFile(xfile);
  }

  Future<void> _storePickedFile(XFile xfile) async {
    final targetDir = await _appImagesDir();
    final fileName = 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final target = File('${targetDir.path}/$fileName');
    final bytes = await xfile.readAsBytes();
    await target.writeAsBytes(bytes);
    setState(() => _images.insert(0, target));
    _saveImages();
  }

  Future<bool> _ensurePermission() async {
    // Camera permission
    final cam = await Permission.camera.request();
    // Photos permission (Android 13+), storage (older Android)
    final photos = Platform.isAndroid ? await Permission.photos.request() : await Permission.photos.request();
    return cam.isGranted && (photos.isGranted || Platform.isIOS || Platform.isAndroid);
  }

  void _showAddMenu() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(leading: const Icon(Icons.photo_camera), title: const Text('Take a photo'), onTap: () { Navigator.pop(context); _addFromCamera(); }),
            ListTile(leading: const Icon(Icons.photo_library), title: const Text('Pick from gallery'), onTap: () { Navigator.pop(context); _addFromGallery(); }),
          ],
        ),
      ),
    );
  }

  void _openViewer(File f) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => PhotoViewer(file: f)));
  }

  Future<void> _deleteAt(int index) async {
    final f = _images[index];
    if (f.existsSync()) {
      try { await f.delete(); } catch (_) {}
    }
    setState(() => _images.removeAt(index));
    _saveImages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo Gallery'),
        actions: [
          Row(children: [
            const Icon(Icons.light_mode, size: 18),
            Switch(value: widget.isDark, onChanged: widget.onToggleTheme),
            const Icon(Icons.dark_mode, size: 18),
            const SizedBox(width: 8),
          ]),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddMenu,
        child: const Icon(Icons.add_a_photo),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _images.isEmpty
              ? const _EmptyView()
              : Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemCount: _images.length,
                    itemBuilder: (context, index) {
                      final f = _images[index];
                      return GestureDetector(
                        onTap: () => _openViewer(f),
                        onLongPress: () => _deleteAt(index),
                        child: Hero(
                          tag: f.path,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(f, fit: BoxFit.cover),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({super.key});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.photo_library_outlined, size: 64),
          SizedBox(height: 12),
          Text('No photos yet'),
          Text('Tap the + button to add a photo.'),
        ],
      ),
    );
  }
}

class PhotoViewer extends StatelessWidget {
  final File file;
  const PhotoViewer({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: Center(
        child: Hero(
          tag: file.path,
          child: Image.file(file, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
