import 'package:material_ui/material_ui.dart';

import 'dart:async';
import 'dart:io'; // File, Directory

import 'package:camera/camera.dart'; // XFile
//XFile ("Cross File") comes from the cross_file package as a platform-agnostic wrapper that works across mobile, desktop, and Flutter - camera, file_picker, image_picker packages
import 'package:path_provider/path_provider.dart'; //folders, paths

Future<void> main() async {
  // Fetch the available cameras before initializing the app.
  WidgetsFlutterBinding.ensureInitialized();
  // Obtain a list of the available cameras on the device.
  final cameras = await availableCameras();
  // Get a specific camera from the list of available cameras.
  final firstCamera = cameras.first;
  runApp(
    MainApp(
      camera: firstCamera,
    ),
  );
}

class MainApp extends StatefulWidget {
  CameraDescription camera;
  MainApp({super.key, required this.camera});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;

  @override
  void initState() {
    super.initState();
    // create a CameraController.
    _controller = CameraController(
      // Get a specific camera from the list of available cameras.
      widget.camera,
      // Define the resolution to use (from Camera Plugin).
      ResolutionPreset.medium,
    );
    //initialize the controller. This returns a Future, not an object.
    //It just takes time to complete.
    _initializeControllerFuture = _controller.initialize().catchError((Object e) {
      if (e is CameraException) {
        switch (e.code) {
          case 'CameraAccessDenied':
            // Handle access errors here.
            break;
          case 'CameraAccessDeniedWithoutPrompt':
          case 'CameraAccessRestricted':
            //ios only
            break;
          case 'AudioAccessDenied':
          case 'AudioAccessRestricted':
          case 'AudioAccessDeniedWithoutPrompt':
            //audio related, the last one is ios only
            break;
          default:
            // Handle other errors here.
            break;
        }
      }
    });
  }

  @override
  void dispose() {
    // Dispose of the controller when the widget is disposed.
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Camera App')),
        body: FutureBuilder<void>(
          future: _initializeControllerFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.done) {
              // If the Future (initialization) is complete, display the preview.
              return CameraScreen(cameraController: _controller);
            } else {
              // Otherwise, display a loading indicator.
              return const Center(child: CircularProgressIndicator());
            }
          },
        ),
      ),
    );
  }
}

class CameraScreen extends StatefulWidget {
  CameraController cameraController;
  new({super.key, required this.cameraController});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  XFile? image;

  Future<List<String>> getSavedFileNames() async {
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final List<FileSystemEntity> entities = await appDocDir.list().toList();

    final List<String> fileNames = entities.whereType<File>().map((file) => file.uri.pathSegments.last).toList();

    return fileNames;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .center,
            spacing: 12,
            children: [
              image == null
                  ? Placeholder(
                      color: Colors.purple,
                      fallbackHeight: 300,
                    )
                  : Image.file(File(image!.path)),
              OutlinedButton.icon(
                onPressed: () async {
                  //take a picture
                  XFile _img = await widget.cameraController.takePicture();
                  //move it to the app directory
                  Directory dir = await getApplicationDocumentsDirectory();
                  String path = '${dir.path}/${_img.name}';
                  await _img.saveTo(path);

                  setState(() {
                    image = _img;
                  });
                },
                icon: Icon(Icons.camera),
                label: Text('Take Picture'),
              ),
              FutureBuilder(
                future: getSavedFileNames(),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    return Column(children: snapshot.data!.map((filename) => Text(filename)).toList());
                  } else {
                    return Text('Loading filelist.');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/*
Deleting files in Flutter

try {
  final directory = await getApplicationDocumentsDirectory();
  final file = File('${directory.path}/$fileName');

  if (await file.exists()) {
    await file.delete();
  }
} on FileSystemException catch (e) {
  print('Error deleting file: $e');
}

 */
