import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const MemoryTicketApp());
}

class MemoryTicketApp extends StatelessWidget {
  const MemoryTicketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Memory Tickets',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF4F4F2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2C363F),
          primary: const Color(0xFF2C363F),
        ),
        useMaterial3: true,
      ),
      home: const TicketFeedScreen(),
    );
  }
}

class TicketFeedScreen extends StatefulWidget {
  const TicketFeedScreen({super.key});

  @override
  State<TicketFeedScreen> createState() => _TicketFeedScreenState();
}

class _TicketFeedScreenState extends State<TicketFeedScreen> {
  // 1. Create a variable to store the captured image
  File? _capturedImage;

  // 2. Initialize the ImagePicker instance
  final ImagePicker _picker = ImagePicker();

  // 3. The function to open the camera
  Future<void> _captureMemory() async {
    try {
      // Launch the camera
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85, // Compress slightly for better performance
      );

      // If a photo was taken, update our state
      if (photo != null) {
        setState(() {
          _capturedImage = File(photo.path);
        });
      }
    } catch (e) {
      debugPrint("Error capturing memory: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ARCHIVE',
          style: TextStyle(
            letterSpacing: 2.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      // 4. Update the body to use the MemoryTicket widget
      body: Center(
        child: _capturedImage == null
            ? const Text(
          'No memory tickets yet.\nTap + to capture a moment.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 16),
        )
            : MemoryTicket(
          imageFile: _capturedImage!,
          captureDate: DateTime.now(), // Pass the current time
        ),
      ),
      floatingActionButton: FloatingActionButton(
        // 5. Connect the button to our capture function
        onPressed: _captureMemory,
        backgroundColor: const Color(0xFF2C363F),
        child: const Icon(Icons.camera_alt, color: Colors.white),
      ),
    );
  }
}

// The Custom Ticket Widget
class MemoryTicket extends StatelessWidget {
  final File imageFile;
  final DateTime captureDate; // Fixed typo here

  const MemoryTicket({
    super.key,
    required this.imageFile,
    required this.captureDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5), // Fixed capital 'O'
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. The Photo (Cinematic 16:9 Ratio)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.file(
                imageFile,
                fit: BoxFit.cover, // Ensures the image fills the frame
              ),
            ),
          ),

          // 2. The Perforated Line (Minimal solid line for now)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Divider(
              color: Color(0xFFE0E0E0),
              thickness: 1,
              height: 32,
            ),
          ),

          // 3. The Ticket Stub Data (Date and Time)
          Padding( // Fixed capital 'P'
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // DATE Column
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "DATE",
                      style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('MMM dd, yyyy').format(captureDate),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2C363F)),
                    ),
                  ],
                ),
                // TIME Column
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      "TIME",
                      style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('HH:mm').format(captureDate),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2C363F)),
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