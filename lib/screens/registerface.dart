import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:path_provider/path_provider.dart'; // Ensure this is in pubspec.yaml
import 'package:path/path.dart' as path;
import 'helper/database_helper.dart';

class UserRegistrationScreen extends StatefulWidget {
  const UserRegistrationScreen({super.key});

  @override
  State<UserRegistrationScreen> createState() => _UserRegistrationScreenState();
}

class _UserRegistrationScreenState extends State<UserRegistrationScreen> {
  final TextEditingController _nameController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;

  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  bool _isProcessing = false;
  bool _faceDetected = false;
  bool _isSaving = false; // New state to track DB saving

  @override
  void dispose() {
    _faceDetector.close();
    _nameController.dispose();
    super.dispose();
  }

  // --- IMAGE PICKING & FACE DETECTION ---
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.front,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
          _isProcessing = true;
          _faceDetected = false;
        });

        final inputImage = InputImage.fromFile(_selectedImage!);
        final List<Face> faces = await _faceDetector.processImage(inputImage);

        setState(() {
          _faceDetected = faces.isNotEmpty;
          _isProcessing = false;
        });

        if (!_faceDetected) {
          _showSnackBar("No face detected. Please try a clearer photo.",
              Colors.redAccent);
          setState(() {
            _selectedImage = null;
          });
        }
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
      _showSnackBar("Could not open camera/gallery. Check permissions.",
          Colors.redAccent);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // --- SAVE TO PERMANENT STORAGE & DATABASE ---
  Future<void> _saveUser() async {
    if (_nameController.text.trim().isEmpty) {
      _showSnackBar("Please enter a name.", Colors.orangeAccent);
      return;
    }
    if (!_faceDetected || _selectedImage == null) {
      _showSnackBar("Please scan a valid face first.", Colors.orangeAccent);
      return;
    }

    setState(() => _isSaving = true);

    try {
      // 1. Get permanent directory
      final directory = await getApplicationDocumentsDirectory();

      // 2. Create a unique filename for the image
      final String fileName =
          "user_${DateTime.now().millisecondsSinceEpoch}.jpg";
      final String permanentPath = path.join(directory.path, fileName);

      // 3. Copy image from temporary cache to permanent storage
      final File savedImage = await _selectedImage!.copy(permanentPath);

      // 4. Save entry to local database
      await DatabaseHelper().insertUser(
        _nameController.text.trim(),
        savedImage.path,
      );

      if (mounted) {
        _showSnackBar("Identity Secured and Saved!", Colors.greenAccent);
        Navigator.pop(context); // Go back after success
      }
    } catch (e) {
      debugPrint("Database Save Error: $e");
      _showSnackBar("Failed to save to database.", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Register Identity",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text("Verification Scan",
                style: TextStyle(
                    color: Colors.indigoAccent[100],
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2)),
            const SizedBox(height: 20),

            // --- IMAGE VIEWPORT ---
            Center(
              child: GestureDetector(
                onTap: _isSaving ? null : _showPickerOptions,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      height: 320,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: _faceDetected
                              ? Colors.greenAccent
                              : Colors.white10,
                          width: 2,
                        ),
                        image: _selectedImage != null
                            ? DecorationImage(
                                image: FileImage(_selectedImage!),
                                fit: BoxFit.cover)
                            : null,
                      ),
                      child: _selectedImage == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.face_unlock_rounded,
                                    size: 64, color: Colors.indigoAccent[200]),
                                const SizedBox(height: 16),
                                const Text("Upload Portrait",
                                    style: TextStyle(
                                        color: Colors.white54, fontSize: 16)),
                              ],
                            )
                          : null,
                    ),
                    if (_isProcessing)
                      const CircularProgressIndicator(
                          color: Colors.indigoAccent),
                    if (_selectedImage != null && !_isProcessing)
                      Positioned(
                        bottom: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: _faceDetected
                                    ? Colors.greenAccent
                                    : Colors.redAccent,
                                width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                  _faceDetected
                                      ? Icons.check_circle
                                      : Icons.cancel,
                                  color: _faceDetected
                                      ? Colors.greenAccent
                                      : Colors.redAccent,
                                  size: 18),
                              const SizedBox(width: 8),
                              Text(
                                _faceDetected ? "FACE DETECTED" : "SCAN FAILED",
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 40),
            const Text("Personal Details",
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 12),

            // --- NAME INPUT ---
            TextField(
              controller: _nameController,
              enabled: !_isSaving,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Full Name",
                hintStyle: const TextStyle(color: Colors.white24),
                filled: true,
                fillColor: const Color(0xFF1E1E1E),
                prefixIcon: const Icon(Icons.badge_outlined,
                    color: Colors.indigoAccent),
                contentPadding: const EdgeInsets.symmetric(vertical: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Colors.white30),
                ),
              ),
            ),

            const SizedBox(height: 40),

            // --- ACTION BUTTON ---
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                onPressed: (_isSaving || !_faceDetected) ? null : _saveUser,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigoAccent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.white10,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Text("FINALIZE REGISTRATION",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, letterSpacing: 1.1)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Select Source",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              ListTile(
                leading: const CircleAvatar(
                    backgroundColor: Colors.indigoAccent,
                    child: Icon(Icons.photo_library, color: Colors.white)),
                title: const Text('Browse Gallery',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                    backgroundColor: Colors.indigoAccent,
                    child: Icon(Icons.camera_alt, color: Colors.white)),
                title: const Text('Open Camera',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
