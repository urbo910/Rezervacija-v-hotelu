import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/docs/v1.dart' as docs;
import 'package:googleapis_auth/googleapis_auth.dart' as auth;
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:convert';

import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'dart:typed_data';
import 'dart:math' as math;

class Stroke {
  final List<Offset> points;
  final Color color;
  final double width;
  Stroke({required this.points, required this.color, required this.width});
}

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => MyAppState(),
      child: MaterialApp(
        title: 'Namer App',
        theme: ThemeData(
          colorScheme: const ColorScheme(
            brightness: Brightness.light,
            primary: Colors.black,
            onPrimary: Colors.white,
            secondary: Colors.grey,
            onSecondary: Colors.black,
            surface: Colors.white,
            onSurface: Colors.black,
            background: Colors.white,
            onBackground: Colors.black,
            error: Colors.red,
            onError: Colors.white,
          ),
        ),
        home: MyHomePage(),
      ),
    );
  }
}

class MyAppState extends ChangeNotifier {
  // List to store image paths and their captions
  var imagePaths = <String>[];
  var captions = <String>[];
  var uploaded = <bool>[];

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveScope, 'https://www.googleapis.com/auth/documents'],
    clientId: '334764622958-0nhvul3skk53jl28ogajc4c6hm46c24h.apps.googleusercontent.com',
  );
  GoogleSignInAccount? _currentUser;
  drive.DriveApi? _driveApi;
  docs.DocsApi? _docsApi;
  Timer? _uploadTimer;
  String? _driveFolderId;
  String? _driveFolderName;

  GoogleSignInAccount? get currentUser => _currentUser;

  bool get isSignedIn => _currentUser != null && _driveApi != null;

  String? get driveFolderId => _driveFolderId;
  String? get driveFolderName => _driveFolderName;

  void setDriveFolder(String? id, String? name) {
    _driveFolderId = id;
    _driveFolderName = name;
    notifyListeners();
  }

  MyAppState() {
    _googleSignIn.onCurrentUserChanged.listen((account) {
      _currentUser = account;
      notifyListeners();
    });
  }

  Future<void> signInWithGoogle() async {
    try {
      await _googleSignIn.signIn();
      if (_googleSignIn.currentUser != null) {
        final authentication = await _googleSignIn.currentUser!.authentication;
        final client = auth.authenticatedClient(
          http.Client(),
          auth.AccessCredentials(
            auth.AccessToken('Bearer', authentication.accessToken!, DateTime.now().toUtc().add(Duration(hours: 1))),
            authentication.idToken,
            [drive.DriveApi.driveScope, 'https://www.googleapis.com/auth/documents'],
          ),
        );
        _driveApi = drive.DriveApi(client);
        _docsApi = docs.DocsApi(client);
        _startAutoUpload();
      }
    } catch (error) {
      print('Error signing in: $error');
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _driveApi = null;
    _uploadTimer?.cancel();
  }

  void _startAutoUpload() {
    _uploadTimer = Timer.periodic(Duration(minutes: 5), (timer) {
      _autoUpload();
    });
  }

  Future<void> _autoUpload() async {
    if (!isSignedIn) return;
    for (int i = 0; i < imagePaths.length; i++) {
      if (!uploaded[i]) {
        await _uploadToDrive(i);
      }
    }
  }

  Future<void> _uploadToDrive(int index) async {
    if (!isSignedIn) return;
    try {
      final file = File(imagePaths[index]);
      final media = drive.Media(file.openRead(), file.lengthSync());
      final driveFile = drive.File()
        ..name = 'photo_$index.jpg'
        ..description = captions[index];
      if (_driveFolderId != null && _driveFolderId!.isNotEmpty) {
        driveFile.parents = [_driveFolderId!];
      }
      final result = await _driveApi!.files.create(driveFile, uploadMedia: media);
      uploaded[index] = true;
      notifyListeners();
    } catch (e) {
      print('Upload failed: $e');
    }
  }

  Future<List<drive.File>> listDriveFolders({String? parentId, int pageSize = 100}) async {
    if (!isSignedIn) return [];
    try {
      String q = "mimeType = 'application/vnd.google-apps.folder' and trashed = false";
      if (parentId == null || parentId.isEmpty) {
        q += " and 'root' in parents";
      } else {
        q += " and '${parentId}' in parents";
      }
      final res = await _driveApi!.files.list(q: q, spaces: 'drive', pageSize: pageSize);
      return res.files ?? [];
    } catch (e) {
      print('Failed listing folders: $e');
      return [];
    }
  }

  Future<drive.File?> createDriveFolder(String name, String parentId) async {
    if (!isSignedIn) return null;
    try {
      final folder = drive.File()
        ..name = name
        ..mimeType = 'application/vnd.google-apps.folder'
        ..parents = [(parentId.isEmpty ? 'root' : parentId)];
      final res = await _driveApi!.files.create(folder);
      return res;
    } catch (e) {
      print('Failed creating folder: $e');
      return null;
    }
  }

  Future<void> manualUpload(int index) async {
    await _uploadToDrive(index);
  }

  Future<void> manualUploadAll() async {
    for (int i = 0; i < imagePaths.length; i++) {
      if (!uploaded[i]) {
        await _uploadToDrive(i);
      }
    }
  }

  void addImage(String path, String caption) {
    imagePaths.add(path);
    captions.add(caption);
    uploaded.add(false);
    notifyListeners();
  }

  void updateCaption(int index, String newCaption) {
    captions[index] = newCaption;
    notifyListeners();
  }

  Future<void> removeImage(int index) async {
    try {
      final path = imagePaths[index];
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (e) {
      // ignore file delete errors
      print('Error deleting file: $e');
    }
    imagePaths.removeAt(index);
    captions.removeAt(index);
    uploaded.removeAt(index);
    notifyListeners();
  }

  // Upload raw bytes as a Drive file. Returns the created file or null.
  Future<drive.File?> _uploadBytesAsFile(Uint8List bytes, String filename, {String mimeType = 'image/png'}) async {
    if (!isSignedIn || _driveApi == null) return null;
    try {
      final media = drive.Media(Stream.fromIterable([bytes]), bytes.length);
      final file = drive.File()
        ..name = filename
        ..mimeType = mimeType;
      if (_driveFolderId != null && _driveFolderId!.isNotEmpty) file.parents = [_driveFolderId!];
      final created = await _driveApi!.files.create(file, uploadMedia: media);
      return created;
    } catch (e) {
      print('Upload bytes failed: $e');
      return null;
    }
  }

  Future<void> exportToDriveCsv(String filename, List<List<String>> rows) async {
    // Kept for backward compatibility; creates same CSV file on Drive
    if (!isSignedIn || _driveApi == null) throw Exception('Not signed in');
    final csv = rows.map((r) => r.map((c) => '"${c.replaceAll('"', '""')}"').join(',')).join('\n');
    final bytes = utf8.encode(csv);
    final media = drive.Media(Stream.fromIterable([bytes]), bytes.length);
    final file = drive.File()..name = filename..mimeType = 'text/csv';
    if (_driveFolderId != null && _driveFolderId!.isNotEmpty) file.parents = [_driveFolderId!];
    try {
      final created = await _driveApi!.files.create(file, uploadMedia: media);
      print('Uploaded CSV id=${created.id}');
    } catch (e) {
      print('CSV upload failed: $e');
      rethrow;
    }
  }

  Future<void> exportToGoogleDoc(String filename, List<List<String>> rows) async {
    if (!isSignedIn || _docsApi == null) throw Exception('Not signed in');
    // Build plain-text content from rows (Slovenian labels already applied by caller)
    final buffer = StringBuffer();
    for (final row in rows) {
      buffer.writeln(row.join(' | '));
    }
    final content = buffer.toString();
    try {
      final doc = docs.Document()..title = filename;
      final created = await _docsApi!.documents.create(doc);
      final docId = created.documentId;
      if (docId == null) throw Exception('Failed to create Google Doc');
      print('Created Google Doc id=$docId');
      // Move the created Google Doc into the selected Drive folder (if any)
      if (_driveFolderId != null && _driveFolderId!.isNotEmpty) {
        try {
          final file = drive.File()..parents = [_driveFolderId!];
          await _driveApi!.files.update(file, docId, addParents: _driveFolderId);
        } catch (e) {
          print('Failed moving doc to Drive folder: $e');
        }
      }
      print('Doc URL: https://docs.google.com/document/d/$docId/edit');
      final req = docs.BatchUpdateDocumentRequest(
        requests: [
          docs.Request(insertText: docs.InsertTextRequest(text: content, location: docs.Location()..index = 1)),
        ],
      );
      await _docsApi!.documents.batchUpdate(req, docId);
      // Optionally move the doc to selected Drive folder
      if (_driveApi != null && _driveFolderId != null && _driveFolderId!.isNotEmpty) {
        try {
          final file = drive.File()..parents = [_driveFolderId!];
          await _driveApi!.files.update(file, docId, addParents: _driveFolderId);
        } catch (_) {
          // ignore moving errors
        }
      }
      print('Created Google Doc id=$docId');
    } catch (e) {
      print('Google Docs export failed: $e');
      rethrow;
    }
  }

  String _baseName(String p) => p.split(RegExp(r'[\\/]+')).last;

  // Upload a list of image sources (asset path, local file path, or http URL).
  // Returns the list of uploaded file names (or original fallback names).
  Future<List<String>> uploadConfiguratorImages(List<String> sources) async {
    final List<String> resultNames = [];
    for (final src in sources) {
      try {
        Uint8List bytes;
        String name = _baseName(src);
        if (src.startsWith('assets/')) {
          final bd = await rootBundle.load(src);
          bytes = bd.buffer.asUint8List();
        } else if (src.startsWith('http')) {
          final resp = await http.get(Uri.parse(src));
          if (resp.statusCode == 200) {
            bytes = resp.bodyBytes;
          } else {
            resultNames.add(name);
            continue;
          }
        } else {
          final f = File(src);
          if (!await f.exists()) {
            resultNames.add(name);
            continue;
          }
          bytes = await f.readAsBytes();
        }

        final uploaded = await _uploadBytesAsFile(bytes, name, mimeType: 'image/png');
        resultNames.add(uploaded?.name ?? name);
      } catch (e) {
        print('Failed uploading source $src: $e');
        resultNames.add(_baseName(src));
      }
    }
    return resultNames;
  }

  // Uploads images and returns the created Drive File objects (or null on failure)
  Future<List<drive.File?>> uploadConfiguratorFiles(List<String> sources) async {
    final List<drive.File?> result = [];
    for (final src in sources) {
      try {
        Uint8List bytes;
        String name = _baseName(src);
        if (src.startsWith('assets/')) {
          final bd = await rootBundle.load(src);
          bytes = bd.buffer.asUint8List();
        } else if (src.startsWith('http')) {
          final resp = await http.get(Uri.parse(src));
          if (resp.statusCode == 200) {
            bytes = resp.bodyBytes;
          } else {
            result.add(null);
            continue;
          }
        } else {
          final f = File(src);
          if (!await f.exists()) {
            result.add(null);
            continue;
          }
          bytes = await f.readAsBytes();
        }

        final uploaded = await _uploadBytesAsFile(bytes, name, mimeType: 'image/png');
        result.add(uploaded);
      } catch (e) {
        print('Failed uploading source $src: $e');
        result.add(null);
      }
    }
    return result;
  }

  // Create a Google Doc and insert uploaded Drive images with captions under each image
  Future<void> exportToGoogleDocFiles(String filename, List<drive.File?> files, List<String> descriptions, String notes) async {
    if (!isSignedIn || _docsApi == null || _driveApi == null) throw Exception('Not signed in');
    try {
      final doc = docs.Document()..title = filename;
      final created = await _docsApi!.documents.create(doc);
      final docId = created.documentId;
      if (docId == null) throw Exception('Failed to create Google Doc');

      for (int i = 0; i < files.length; i++) {
        final f = files[i];
        final caption = i < descriptions.length ? descriptions[i] : '';
        if (f == null || f.id == null) continue;
        final fileId = f.id!;
        // Make file accessible so Docs can fetch it
        try {
          final perm = drive.Permission()
            ..type = 'anyone'
            ..role = 'reader';
          await _driveApi!.permissions.create(perm, fileId);
        } catch (e) {
          // ignore permission errors
        }
        final imageUri = 'https://drive.google.com/uc?export=download&id=$fileId';

        // Insert image at end
        final currentDoc = await _docsApi!.documents.get(docId);
        int endIndex = 1;
        final content = currentDoc.body?.content;
        if (content != null && content.isNotEmpty) endIndex = content.last.endIndex ?? 1;
        final insertAt = (endIndex > 1) ? (endIndex - 1) : 1;

        final insertImageReq = docs.BatchUpdateDocumentRequest(
          requests: [
            docs.Request(insertInlineImage: docs.InsertInlineImageRequest()
              ..uri = imageUri
              ..location = (docs.Location()..index = insertAt)),
          ],
        );
        await _docsApi!.documents.batchUpdate(insertImageReq, docId);

        // After image inserted, fetch updated doc and append caption
        final afterDoc = await _docsApi!.documents.get(docId);
        int newEnd = 1;
        final content2 = afterDoc.body?.content;
        if (content2 != null && content2.isNotEmpty) newEnd = content2.last.endIndex ?? 1;
        final captionText = '\n${caption}\n\n';
        final captionInsertAt = (newEnd > 1) ? (newEnd - 1) : 1;
        final insertCaptionReq = docs.BatchUpdateDocumentRequest(
          requests: [
            docs.Request(insertText: docs.InsertTextRequest()..text = captionText..location = (docs.Location()..index = captionInsertAt)),
          ],
        );
        await _docsApi!.documents.batchUpdate(insertCaptionReq, docId);
      }

      // Append notes at end
      final finalDoc = await _docsApi!.documents.get(docId);
      int finalIndex = 1;
      final content3 = finalDoc.body?.content;
      if (content3 != null && content3.isNotEmpty) finalIndex = content3.last.endIndex ?? finalIndex;
      final notesInsertAt = (finalIndex > 1) ? (finalIndex - 1) : finalIndex;
      final notesReq = docs.BatchUpdateDocumentRequest(
        requests: [
          docs.Request(insertText: docs.InsertTextRequest()..text = '\nOpombe:\n$notes'..location = (docs.Location()..index = notesInsertAt)),
        ],
      );
      await _docsApi!.documents.batchUpdate(notesReq, docId);
    } catch (e) {
      print('Google Docs export failed: $e');
      rethrow;
    }
  }

  /// Export configurator selection: uploads images, then writes a CSV listing
  /// each slot with uploaded filename and provided description, and final notes.
  Future<void> exportConfigurator(List<String> imageSources, List<String> descriptions, String notes) async {
    if (!isSignedIn || _driveApi == null) throw Exception('Not signed in');
    final uploadedFiles = await uploadConfiguratorFiles(imageSources);
    final filename = 'konfigurator_export_${DateTime.now().millisecondsSinceEpoch}';
    await exportToGoogleDocFiles(filename, uploadedFiles, descriptions, notes);
  }
}

// ...

class MyHomePage extends StatefulWidget {
  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  var selectedIndex = 0;
  final ImagePicker _picker = ImagePicker();

  Future<void> _openCamera() async {
    try {
      final XFile? picked = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1200);
      if (picked != null) {
        final appState = context.read<MyAppState>();
        appState.addImage(picked.path, '');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Photo saved to gallery')));        // Ask if want to take another
        await showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text('Fotografija shranjena'),
              content: Text('Želite narediti še eno fotografijo ali končati?'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _openCamera(); // Take another
                  },
                  child: Text('Še ena'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Done
                  },
                  child: Text('Končano'),
                ),
              ],
            );
          },
        );      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error opening camera: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget page;
switch (selectedIndex) {
  case 0:
    page = GeneratorPage();
    break;
  case 1:
    page = FavoritePage();
    break;
  case 2:
    page = KonfiguratorPage();
    break;
  default:
    throw UnimplementedError('no widget for $selectedIndex');
}

    return Scaffold(
      body: SafeArea(
        child: Container(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: page,
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.black54,
        selectedIconTheme: IconThemeData(color: Colors.black),
        unselectedIconTheme: IconThemeData(color: Colors.black54),
        type: BottomNavigationBarType.fixed,
        currentIndex: selectedIndex == 1 ? 2 : (selectedIndex == 2 ? 3 : selectedIndex),
        onTap: (value) async {
          if (value == 1) {
            if (Platform.isWindows) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kamera ni na voljo na Windows. Uporabite mobilno napravo.', style: TextStyle(fontSize: 18))));
            } else {
              // Trigger camera
              await _openCamera();
            }
          } else if (value == 0) {
            setState(() => selectedIndex = 0);
          } else if (value == 2) {
            setState(() => selectedIndex = 1);
          } else if (value == 3) {
            setState(() => selectedIndex = 2);
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Domov'),
          BottomNavigationBarItem(icon: Icon(Icons.camera_alt), label: 'Kamera'),
          BottomNavigationBarItem(icon: Icon(Icons.photo), label: 'Galerija'),
          BottomNavigationBarItem(icon: Icon(Icons.build), label: 'Konfigurator'),
        ],
      ),
    );
  }
}

class GeneratorPage extends StatefulWidget {
  @override
  State<GeneratorPage> createState() => _GeneratorPageState();
}

class _GeneratorPageState extends State<GeneratorPage> {
  Future<void> _takePhoto() async {
    if (Platform.isWindows) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kamera ni na voljo na Windows. Uporabite mobilno napravo.', style: TextStyle(fontSize: 18))));
      return;
    }
    final picker = ImagePicker();
    try {
      final XFile? picked = await picker.pickImage(source: ImageSource.camera, maxWidth: 1200);
      if (picked != null) {
        final appState = context.read<MyAppState>();
        appState.addImage(picked.path, '');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Fotografija shranjena v galerijo')));
        // Ask if want to take another
        await showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text('Fotografija shranjena'),
              content: Text('Želite narediti še eno fotografijo ali končati?'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    // Schedule the next photo after the dialog has fully closed
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _takePhoto();
                    });
                  },
                  child: Text('Še ena'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Done
                  },
                  child: Text('Končano'),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Napaka pri odpiranju kamere: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton.icon(
                onPressed: _takePhoto,
                icon: Icon(Icons.camera_alt, size: 48),
                label: Text('Kamera', style: TextStyle(fontSize: 24)),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ),
          SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton.icon(
                onPressed: () {
                  // Navigate to gallery
                  final homeState = context.findAncestorStateOfType<_MyHomePageState>();
                  homeState?.setState(() => homeState.selectedIndex = 1);
                },
                icon: Icon(Icons.photo, size: 48),
                label: Text('Galerija', style: TextStyle(fontSize: 24)),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ),
          SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => KonfiguratorPage()));
                },
                icon: Icon(Icons.build, size: 40),
                label: Text('Konfigurator', style: TextStyle(fontSize: 22)),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class FavoritePage extends StatefulWidget {
  @override
  State<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage> {
    bool _shouldKeepListening = false;
  late List<TextEditingController> _controllers;
  late stt.SpeechToText _speech;
  bool _isListening = false;
  int? _listeningIndex;

  @override
  void initState() {
    super.initState();
    _controllers = [];
    _speech = stt.SpeechToText();
  }

  Future<void> _pickDriveFolder() async {
    final appState = context.read<MyAppState>();
    if (!appState.isSignedIn) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Najprej se prijavite v Google', style: TextStyle(fontSize: 18))));
      return;
    }
    final result = await showDialog<Map<String, String>?>(
      context: context,
      builder: (ctx2) {
        List<Map<String, String>> breadcrumbs = [ {'id': '', 'name': 'My Drive'} ];
        String currentId = '';
        String currentName = 'My Drive';
        final newFolderController = TextEditingController();
        bool creating = false;

        return StatefulBuilder(builder: (ctx2, setState) {
          return AlertDialog(
            title: Text('Izberi mapo na Drive'),
            content: SizedBox(
              width: double.maxFinite,
                        height: 520,
              child: Column(
                children: [
                  Row(
                    children: [
                      if (breadcrumbs.length > 1)
                        IconButton(
                          icon: Icon(Icons.arrow_back),
                          onPressed: () {
                            setState(() {
                              breadcrumbs.removeLast();
                              final last = breadcrumbs.last;
                              currentId = last['id'] ?? '';
                              currentName = last['name'] ?? 'My Drive';
                            });
                          },
                        ),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: breadcrumbs.map((b) => Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6.0),
                              child: Chip(label: Text(b['name'] ?? '(no name)')),
                            )).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: newFolderController,
                            decoration: InputDecoration(hintText: 'Nova mapa', border: OutlineInputBorder()),
                          ),
                        ),
                        SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: creating
                              ? null
                              : () async {
                                  final name = newFolderController.text.trim();
                                  if (name.isEmpty) return;
                                  setState(() => creating = true);
                                  try {
                                    final created = await appState.createDriveFolder(name, currentId);
                                    if (created != null) {
                                      setState(() {
                                        breadcrumbs.add({'id': created.id ?? '', 'name': created.name ?? name});
                                        currentId = created.id ?? '';
                                        currentName = created.name ?? name;
                                        newFolderController.clear();
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Mapa ustvarjena: ${created.name}')));
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Neuspešno ustvarjanje mape')));
                                    }
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Napaka: $e')));
                                  } finally {
                                    setState(() => creating = false);
                                  }
                                },
                          icon: creating ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.create_new_folder),
                          label: Text('Ustvari'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: FutureBuilder<List<drive.File>>(
                      future: appState.listDriveFolders(parentId: currentId),
                      builder: (c, snap) {
                        if (snap.connectionState != ConnectionState.done) return Center(child: CircularProgressIndicator());
                        final folders = snap.data ?? [];
                        if (folders.isEmpty) return Center(child: Text('Ni podmap.'));
                        return ListView.builder(
                          itemCount: folders.length,
                          itemBuilder: (ctx3, idx) {
                            final f = folders[idx];
                            return ListTile(
                              title: Text(f.name ?? '(no name)'),
                              trailing: Icon(Icons.chevron_right),
                              onTap: () {
                                setState(() {
                                  breadcrumbs.add({'id': f.id ?? '', 'name': f.name ?? '(no name)'});
                                  currentId = f.id ?? '';
                                  currentName = f.name ?? '(no name)';
                                });
                              },
                              onLongPress: () {
                                Navigator.of(ctx2).pop({'id': f.id ?? '', 'name': f.name ?? '(no name)'});
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx2).pop(), child: Text('Prekliči')),
              TextButton(onPressed: () => Navigator.of(ctx2).pop({'id': currentId, 'name': currentName}), child: Text('Izberi to mapo')),
            ],
          );
        });
      },
    );

    if (result != null) {
      appState.setDriveFolder(result['id'] ?? '', result['name']);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = context.watch<MyAppState>();
    if (_controllers.length != appState.imagePaths.length) {
      _controllers = List.generate(appState.imagePaths.length, (index) => TextEditingController(text: appState.captions[index]));
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _listen(int index) async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) {
          print('onStatus: $val');
            if (val == 'notListening') {
              setState(() {
                _isListening = false;
                _listeningIndex = null;
                _shouldKeepListening = false;
              });
            }
        },
        onError: (val) => print('onError: $val'),
      );
      if (available) {
        setState(() {
          _isListening = true;
          _listeningIndex = index;
          _shouldKeepListening = true;
        });
        _speech.listen(
          onResult: (val) => setState(() {
              if (val.finalResult) {
                _controllers[index].text += (val.recognizedWords.isNotEmpty ? (_controllers[index].text.isEmpty ? '' : ' ') + val.recognizedWords : '');
              }
          }),
          listenFor: Duration(minutes: 10),
          pauseFor: Duration(minutes: 5),
          cancelOnError: false,
          partialResults: true,
        );
      }
    } else {
      setState(() {
        _isListening = false;
        _listeningIndex = null;
        _shouldKeepListening = false;
      });
      _speech.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    var appState = context.watch<MyAppState>();
    // Ensure controllers list matches images to avoid index errors during build
    if (_controllers.length < appState.imagePaths.length) {
      for (int i = _controllers.length; i < appState.imagePaths.length; i++) {
        _controllers.add(TextEditingController(text: appState.captions.length > i ? appState.captions[i] : ''));
      }
    } else if (_controllers.length > appState.imagePaths.length) {
      for (int i = appState.imagePaths.length; i < _controllers.length; i++) {
        try {
          _controllers[i].dispose();
        } catch (_) {}
      }
      _controllers.removeRange(appState.imagePaths.length, _controllers.length);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Galerija', style: TextStyle(fontSize: 24)),
        actions: [
          // folder button moved into body
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ElevatedButton.icon(
              onPressed: () async {
                if (appState.currentUser != null) {
                  await appState.signOut();
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Odjavljeni iz Google računa', style: TextStyle(fontSize: 18))));
                } else {
                  await appState.signInWithGoogle();
                  if (appState.currentUser != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Prijavljeni kot ${appState.currentUser!.displayName}', style: TextStyle(fontSize: 18))));
                  }
                }
              },
              icon: Icon(appState.currentUser != null ? Icons.logout : Icons.login, size: 24),
              label: Text(appState.currentUser != null ? 'Odjava' : 'Prijava', style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: appState.currentUser != null ? Colors.red : Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
      body: appState.imagePaths.isEmpty
          ? Center(
              child: Text('Še ni fotografij.', style: TextStyle(fontSize: 24)),
            )
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        if (!appState.isSignedIn) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Najprej se prijavite v Google', style: TextStyle(fontSize: 18))));
                          return;
                        }
                        await _pickDriveFolder();
                      },
                      icon: Icon(Icons.folder_open, size: 28),
                      label: Text(appState.driveFolderName != null && appState.driveFolderName!.isNotEmpty ? 'Mapa: ${appState.driveFolderName!}' : 'Izberi mapo', style: TextStyle(fontSize: 20)),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 20),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        if (!appState.isSignedIn) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Najprej se prijavite v Google', style: TextStyle(fontSize: 18))));
                          return;
                        }
                        await appState.manualUploadAll();
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nalaganje na Google Drive začeto', style: TextStyle(fontSize: 18))));
                      },
                      icon: Icon(Icons.cloud_upload, size: 24),
                      label: Text('Naloži vse na Google Drive', style: TextStyle(fontSize: 18)),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ),
                for (int i = 0; i < appState.imagePaths.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 300,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: GestureDetector(
                                    onTap: () {
                                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ImageEditorPage(imagePath: appState.imagePaths[i], index: i)));
                                    },
                                    child: Image.file(File(appState.imagePaths[i]), fit: BoxFit.cover),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Colors.red.withOpacity(0.9),
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: BoxConstraints(),
                                      iconSize: 18,
                                      icon: Icon(Icons.delete, color: Colors.white),
                                      onPressed: () async {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: Text('Izbriši sliko'),
                                            content: Text('Ali res želite izbrisati to sliko?'),
                                            actions: [
                                              TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text('Prekliči')),
                                              TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text('Izbriši')),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          final old = _controllers;
                                          for (var c in old) {
                                            try {
                                              c.dispose();
                                            } catch (_) {}
                                          }
                                          await appState.removeImage(i);
                                          setState(() {
                                            _controllers = List.generate(appState.imagePaths.length, (idx) => TextEditingController(text: appState.captions[idx]));
                                          });
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Slika izbrisana', style: TextStyle(fontSize: 18))));
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Text(appState.uploaded[i] ? 'Naloženo na Google Drive' : 'Ni naloženo', style: TextStyle(fontSize: 18)),
                            SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () async {
                                if (!appState.isSignedIn) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Najprej se prijavite v Google', style: TextStyle(fontSize: 18))));
                                  return;
                                }
                                await appState.manualUpload(i);
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Naloženo na Google Drive', style: TextStyle(fontSize: 18))));
                              },
                              child: Text('Naloži', style: TextStyle(fontSize: 18)),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _controllers[i],
                                textDirection: TextDirection.ltr,
                                style: TextStyle(fontSize: 24),
                                minLines: 2,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  hintText: 'Dodajte napis...',
                                  hintStyle: TextStyle(fontSize: 20),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            IconButton(
                              icon: Icon(_isListening && _listeningIndex == i ? Icons.mic : Icons.mic_none, size: 24),
                              onPressed: () => _listen(i),
                              color: _isListening && _listeningIndex == i ? Colors.red : null,
                            ),
                            SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                appState.updateCaption(i, _controllers[i].text);
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Napis shranjen', style: TextStyle(fontSize: 18))));
                              },
                              child: Text('Shrani', style: TextStyle(fontSize: 20)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
// Konfigurator page: show three pictures in a row with small text fields below
class KonfiguratorPage extends StatefulWidget {
  @override
  State<KonfiguratorPage> createState() => _KonfiguratorPageState();
}

class _KonfiguratorPageState extends State<KonfiguratorPage> {
  // Available images to choose from (4 options)
  final List<String> availableImages = [
    'https://picsum.photos/id/1011/400/400',
    'https://picsum.photos/id/1012/400/400',
    'https://picsum.photos/id/1013/400/400',
    'https://picsum.photos/id/1015/400/400',
  ];

  // Number of image slots shown in the configurator
  final int slots = 3;

  late List<TextEditingController> smallControllers;
  late TextEditingController bigController;
  late PageController _pageController;
  int _currentPage = 0;
  late List<int> _selectedIndex; // index into availableImages for each slot

  void _openImageSelector(int slot) {
    final rootContext = context;
    showModalBottomSheet(
      context: rootContext,
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.all(8),
          height: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                child: Text('Izberi sliko', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              ),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1,
                  children: List.generate(availableImages.length, (idx) {
                    final url = availableImages[idx];
                    final middle = slots ~/ 2;
                    return GestureDetector(
                      onTap: () {
                        if (slot == middle) {
                          // middle is fixed; just close
                          Navigator.pop(rootContext);
                          return;
                        }
                        setState(() => _selectedIndex[slot] = idx);
                        Navigator.pop(rootContext);
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(url, fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    smallControllers = List.generate(slots, (_) => TextEditingController());
    bigController = TextEditingController();
    _pageController = PageController(viewportFraction: 0.9);
    _pageController.addListener(() {
      final p = _pageController.page?.round() ?? 0;
      if (p != _currentPage) setState(() => _currentPage = p);
    });
    _selectedIndex = List.generate(slots, (_) => 0);
    // Make middle slot fixed (not changeable)
    final middle = slots ~/ 2;
    const fixedMiddleImage = 1; // index into availableImages for the fixed middle picture
    if (middle >= 0 && middle < _selectedIndex.length) _selectedIndex[middle] = fixedMiddleImage;
  }

  @override
  void dispose() {
    for (var c in smallControllers) c.dispose();
    bigController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _pickDriveFolder() async {
    final appState = context.read<MyAppState>();
    if (!appState.isSignedIn) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Najprej se prijavite v Google', style: TextStyle(fontSize: 18))));
      return;
    }
    final result = await showDialog<Map<String, String>?>(
      context: context,
      builder: (ctx2) {
        List<Map<String, String>> breadcrumbs = [ {'id': '', 'name': 'My Drive'} ];
        String currentId = '';
        String currentName = 'My Drive';
        final newFolderController = TextEditingController();
        bool creating = false;

        return StatefulBuilder(builder: (ctx2, setState) {
          return AlertDialog(
            title: Text('Izberi mapo na Drive'),
            content: SizedBox(
              width: double.maxFinite,
                        height: 520,
              child: Column(
                children: [
                  Row(
                    children: [
                      if (breadcrumbs.length > 1)
                        IconButton(
                          icon: Icon(Icons.arrow_back),
                          onPressed: () {
                            setState(() {
                              breadcrumbs.removeLast();
                              final last = breadcrumbs.last;
                              currentId = last['id'] ?? '';
                              currentName = last['name'] ?? 'My Drive';
                            });
                          },
                        ),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: breadcrumbs.map((b) => Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6.0),
                              child: Chip(label: Text(b['name'] ?? '(no name)')),
                            )).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: newFolderController,
                            decoration: InputDecoration(hintText: 'Nova mapa', border: OutlineInputBorder()),
                          ),
                        ),
                        SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: creating
                              ? null
                              : () async {
                                  final name = newFolderController.text.trim();
                                  if (name.isEmpty) return;
                                  setState(() => creating = true);
                                  try {
                                    final created = await appState.createDriveFolder(name, currentId);
                                    if (created != null) {
                                      setState(() {
                                        breadcrumbs.add({'id': created.id ?? '', 'name': created.name ?? name});
                                        currentId = created.id ?? '';
                                        currentName = created.name ?? name;
                                        newFolderController.clear();
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Mapa ustvarjena: ${created.name}')));
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Neuspešno ustvarjanje mape')));
                                    }
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Napaka: $e')));
                                  } finally {
                                    setState(() => creating = false);
                                  }
                                },
                          icon: creating ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.create_new_folder),
                          label: Text('Ustvari'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: FutureBuilder<List<drive.File>>(
                      future: appState.listDriveFolders(parentId: currentId),
                      builder: (c, snap) {
                        if (snap.connectionState != ConnectionState.done) return Center(child: CircularProgressIndicator());
                        final folders = snap.data ?? [];
                        if (folders.isEmpty) return Center(child: Text('Ni podmap.'));
                        return ListView.builder(
                          itemCount: folders.length,
                          itemBuilder: (ctx3, idx) {
                            final f = folders[idx];
                            return ListTile(
                              title: Text(f.name ?? '(no name)'),
                              trailing: Icon(Icons.chevron_right),
                              onTap: () {
                                setState(() {
                                  breadcrumbs.add({'id': f.id ?? '', 'name': f.name ?? '(no name)'});
                                  currentId = f.id ?? '';
                                  currentName = f.name ?? '(no name)';
                                });
                              },
                              onLongPress: () {
                                Navigator.of(ctx2).pop({'id': f.id ?? '', 'name': f.name ?? '(no name)'});
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx2).pop(), child: Text('Prekliči')),
              TextButton(onPressed: () => Navigator.of(ctx2).pop({'id': currentId, 'name': currentName}), child: Text('Izberi to mapo')),
            ],
          );
        });
      },
    );

    if (result != null) {
      appState.setDriveFolder(result['id'] ?? '', result['name']);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Konfigurator'),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ElevatedButton.icon(
              onPressed: () async {
                final appState = context.read<MyAppState>();
                if (appState.currentUser != null) {
                  await appState.signOut();
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Odjavljeni iz Google računa', style: TextStyle(fontSize: 18))));
                } else {
                  await appState.signInWithGoogle();
                  if (appState.currentUser != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Prijavljeni kot ${appState.currentUser!.displayName}', style: TextStyle(fontSize: 18))));
                  }
                }
                setState(() {});
              },
              icon: Icon(context.watch<MyAppState>().currentUser != null ? Icons.logout : Icons.login, size: 24),
              label: Text(context.watch<MyAppState>().currentUser != null ? 'Odjava' : 'Prijava', style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.watch<MyAppState>().currentUser != null ? Colors.red : Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Responsive: portrait = compact 3-up row; landscape = slider (PageView)
            LayoutBuilder(builder: (context, constraints) {
              final isLandscape = constraints.maxWidth > constraints.maxHeight;
              if (isLandscape) {
                // Landscape: horizontal PageView with images; big textbox shown permanently below
                final totalPages = slots;
                return Column(
                  children: [
                    SizedBox(
                      height: math.min(constraints.maxHeight * 0.62, 480),
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: totalPages,
                        itemBuilder: (context, i) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
                            child: Column(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: (i == (slots ~/ 2))
                                            ? Image.network(
                                                availableImages[_selectedIndex[i]],
                                                width: double.infinity,
                                                height: double.infinity,
                                                fit: BoxFit.cover,
                                                loadingBuilder: (context, child, progress) {
                                                  if (progress == null) return child;
                                                  return Container(
                                                    color: Colors.grey[200],
                                                    child: Center(child: CircularProgressIndicator(value: progress.expectedTotalBytes != null ? progress.cumulativeBytesLoaded / (progress.expectedTotalBytes ?? 1) : null)),
                                                  );
                                                },
                                                errorBuilder: (c, s, _) => Container(
                                                  color: Colors.grey[300],
                                                  child: Icon(Icons.broken_image, size: 40),
                                                ),
                                              )
                                            : GestureDetector(
                                                onTap: () => _openImageSelector(i),
                                                child: Image.network(
                                                  availableImages[_selectedIndex[i]],
                                                  width: double.infinity,
                                                  height: double.infinity,
                                                  fit: BoxFit.cover,
                                                  loadingBuilder: (context, child, progress) {
                                                    if (progress == null) return child;
                                                    return Container(
                                                      color: Colors.grey[200],
                                                      child: Center(child: CircularProgressIndicator(value: progress.expectedTotalBytes != null ? progress.cumulativeBytesLoaded / (progress.expectedTotalBytes ?? 1) : null)),
                                                    );
                                                  },
                                                  errorBuilder: (c, s, _) => Container(
                                                    color: Colors.grey[300],
                                                    child: Icon(Icons.broken_image, size: 40),
                                                  ),
                                                ),
                                              ),
                                      ),
                                ),
                                SizedBox(height: 10),
                                SizedBox(
                                  width: constraints.maxWidth * 0.72,
                                  child: TextField(
                                    controller: smallControllers[i],
                                    style: TextStyle(fontSize: 16),
                                    decoration: InputDecoration(hintText: 'Opis'),
                                    keyboardType: TextInputType.multiline,
                                    minLines: 1,
                                    maxLines: 4,
                                  ),
                                ),
                                SizedBox.shrink(),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(slots, (idx) {
                        return Container(
                          margin: EdgeInsets.symmetric(horizontal: 4),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: idx == _currentPage ? Colors.black : Colors.grey[300], shape: BoxShape.circle),
                        );
                      }),
                    ),
                  ],
                );
              } else {
                // Portrait: show three larger tiles in a row without scrolling
                final tileWidth = math.min(130.0, (constraints.maxWidth - 48) / slots);
                return Row(
                  children: List.generate(slots, (i) {
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: Column(
                          children: [
                            SizedBox(
                              height: tileWidth,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: (i == (slots ~/ 2))
                                      ? Image.network(
                                          availableImages[_selectedIndex[i]],
                                          width: double.infinity,
                                          height: double.infinity,
                                          fit: BoxFit.cover,
                                          loadingBuilder: (context, child, progress) {
                                            if (progress == null) return child;
                                            return Container(
                                              color: Colors.grey[200],
                                              child: Center(child: CircularProgressIndicator(value: progress.expectedTotalBytes != null ? progress.cumulativeBytesLoaded / (progress.expectedTotalBytes ?? 1) : null)),
                                            );
                                          },
                                          errorBuilder: (c, s, _) => Container(
                                            color: Colors.grey[300],
                                            child: Icon(Icons.broken_image, size: 40),
                                          ),
                                        )
                                      : GestureDetector(
                                          onTap: () => _openImageSelector(i),
                                          child: Image.network(
                                            availableImages[_selectedIndex[i]],
                                            width: double.infinity,
                                            height: double.infinity,
                                            fit: BoxFit.cover,
                                            loadingBuilder: (context, child, progress) {
                                              if (progress == null) return child;
                                              return Container(
                                                color: Colors.grey[200],
                                                child: Center(child: CircularProgressIndicator(value: progress.expectedTotalBytes != null ? progress.cumulativeBytesLoaded / (progress.expectedTotalBytes ?? 1) : null)),
                                              );
                                            },
                                            errorBuilder: (c, s, _) => Container(
                                              color: Colors.grey[300],
                                              child: Icon(Icons.broken_image, size: 40),
                                            ),
                                          ),
                                        ),
                            ),
                            ),
                            SizedBox(height: 10),
                            TextField(
                              controller: smallControllers[i],
                              style: TextStyle(fontSize: 16),
                              decoration: InputDecoration(hintText: 'Opis'),
                              keyboardType: TextInputType.multiline,
                              minLines: 1,
                              maxLines: 4,
                            ),
                            SizedBox.shrink(),
                          ],
                        ),
                      ),
                    );
                  }),
                );
              }
            }),
            SizedBox(height: 12),
            // Large textbox under the images (always visible)
            Text('Opombe', style: TextStyle(fontSize: 16)),
            SizedBox(height: 8),
            Container(
              height: 160,
              child: TextField(
                controller: bigController,
                maxLines: null,
                expands: true,
                decoration: InputDecoration(border: OutlineInputBorder(), hintText: 'Opombe...'),
              ),
            ),
            SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await _pickDriveFolder();
                  setState(() {});
                },
                icon: Icon(Icons.folder_open),
                label: Text(context.watch<MyAppState>().driveFolderName != null && context.watch<MyAppState>().driveFolderName!.isNotEmpty ? 'Mapa: ${context.watch<MyAppState>().driveFolderName!}' : 'Izberi mapo na Drive', style: TextStyle(fontSize: 16)),
                style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 14)),
              ),
            ),
            SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final appState = context.read<MyAppState>();
                  if (!appState.isSignedIn) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Najprej se prijavite v Google', style: TextStyle(fontSize: 18))));
                    return;
                  }
                  if (appState.driveFolderId == null || appState.driveFolderId!.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Izberite mapo na Drive v razdelku Galerija', style: TextStyle(fontSize: 18))));
                    return;
                  }
                  try {
                    // collect selected image sources and descriptions
                    final sources = List<String>.generate(slots, (i) => availableImages[_selectedIndex[i]]);
                    final descs = List<String>.generate(slots, (i) => smallControllers[i].text);
                    final notes = bigController.text;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Izvoz poteka...', style: TextStyle(fontSize: 18))));
                    await appState.exportConfigurator(sources, descs, notes);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Izvoz končan', style: TextStyle(fontSize: 18))));
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Izvoz neuspel: $e', style: TextStyle(fontSize: 18))));
                  }
                },
                icon: Icon(Icons.upload_file),
                label: Text('Export to Drive', style: TextStyle(fontSize: 18)),
                style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// Image editor page
class ImageEditorPage extends StatefulWidget {
  final String imagePath;
  final int index;
  ImageEditorPage({required this.imagePath, required this.index});

  @override
  State<ImageEditorPage> createState() => _ImageEditorPageState();
}

class _ImageEditorPageState extends State<ImageEditorPage> {
  final GlobalKey _imageKey = GlobalKey();
  List<Stroke> _strokes = [];
  Stroke? _current;
  Color _color = Colors.red;
  double _strokeWidth = 6.0;

  Future<ui.Image> _decodeImage(Uint8List bytes) async {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromList(bytes, (img) => completer.complete(img));
    return completer.future;
  }

  void _startStroke(Offset pos) {
    setState(() {
      _current = Stroke(points: [pos], color: _color, width: _strokeWidth);
      _strokes.add(_current!);
    });
  }

  void _appendPoint(Offset pos) {
    setState(() {
      _current?.points.add(pos);
    });
  }

  void _endStroke() {
    _current = null;
  }

  void _undo() {
    if (_strokes.isNotEmpty) {
      setState(() => _strokes.removeLast());
    }
  }

  void _clear() {
    setState(() => _strokes.clear());
  }

  Future<void> _saveEdits() async {
    try {
      final bytes = await File(widget.imagePath).readAsBytes();
      final baseImage = await _decodeImage(bytes);

      // get display size
      final renderBox = _imageKey.currentContext?.findRenderObject() as RenderBox?;
      final displaySize = renderBox?.size ?? Size(baseImage.width.toDouble(), baseImage.height.toDouble());

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, baseImage.width.toDouble(), baseImage.height.toDouble()));

      // draw base image
      canvas.drawImage(baseImage, Offset.zero, Paint());

      // scale strokes from display coords to image coords
      final scaleX = baseImage.width / displaySize.width;
      final scaleY = baseImage.height / displaySize.height;

      for (final stroke in _strokes) {
        final paint = Paint()
          ..color = stroke.color
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke.width * ((scaleX + scaleY) / 2);
        final path = Path();
        if (stroke.points.isNotEmpty) {
          final p0 = stroke.points.first;
          path.moveTo(p0.dx * scaleX, p0.dy * scaleY);
          for (var i = 1; i < stroke.points.length; i++) {
            final p = stroke.points[i];
            path.lineTo(p.dx * scaleX, p.dy * scaleY);
          }
          canvas.drawPath(path, paint);
        }
      }

      final picture = recorder.endRecording();
      final ui.Image finalImage = await picture.toImage(baseImage.width, baseImage.height);
      final byteData = await finalImage.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Failed encoding image');

      final dir = File(widget.imagePath).parent.path;
      final newName = '${DateTime.now().millisecondsSinceEpoch}_edited.png';
      final newPath = dir + Platform.pathSeparator + newName;
      await File(newPath).writeAsBytes(byteData.buffer.asUint8List());

      // update app state
      final appState = context.read<MyAppState>();
      appState.imagePaths[widget.index] = newPath;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Edited image saved')));
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save image: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Photo'),
        actions: [
          IconButton(onPressed: _undo, icon: Icon(Icons.undo)),
          IconButton(onPressed: _clear, icon: Icon(Icons.clear)),
          IconButton(onPressed: _saveEdits, icon: Icon(Icons.save)),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(builder: (context, constraints) {
              return GestureDetector(
                onPanStart: (details) {
                  final box = context.findRenderObject() as RenderBox;
                  final local = box.globalToLocal(details.globalPosition);
                  _startStroke(local);
                },
                onPanUpdate: (details) {
                  final box = context.findRenderObject() as RenderBox;
                  final local = box.globalToLocal(details.globalPosition);
                  _appendPoint(local);
                },
                onPanEnd: (_) => _endStroke(),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: SizedBox(
                          key: _imageKey,
                          width: constraints.maxWidth,
                          height: constraints.maxHeight,
                          child: Image.file(File(widget.imagePath)),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _DrawingPainter(strokes: _strokes),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: Icon(Icons.circle, color: Colors.black),
                onPressed: () => setState(() => _color = Colors.black),
              ),
              IconButton(
                icon: Icon(Icons.circle, color: Colors.red),
                onPressed: () => setState(() => _color = Colors.red),
              ),
              IconButton(
                icon: Icon(Icons.circle, color: Colors.blue),
                onPressed: () => setState(() => _color = Colors.blue),
              ),
              Slider(
                value: _strokeWidth,
                min: 1,
                max: 20,
                onChanged: (v) => setState(() => _strokeWidth = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DrawingPainter extends CustomPainter {
  final List<Stroke> strokes;
  _DrawingPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      final paint = Paint()
        ..color = stroke.color
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke.width;
      final path = Path();
      if (stroke.points.isNotEmpty) {
        path.moveTo(stroke.points.first.dx, stroke.points.first.dy);
        for (var i = 1; i < stroke.points.length; i++) {
          path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DrawingPainter oldDelegate) => true;
}
