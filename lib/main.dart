import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';

// ══════════════════════════════════════════════════════════
//  APP ENTRY
// ══════════════════════════════════════════════════════════

void main() => runApp(const MemoryTicketApp());

class TicketData {
  final String imagePath;
  final DateTime captureDate;
  final String caption;

  TicketData({
    required this.imagePath,
    required this.captureDate,
    required this.caption,
  });

  Map<String, dynamic> toJson() => {
    'imagePath': imagePath,
    'captureDate': captureDate.toIso8601String(),
    'caption': caption,
  };

  factory TicketData.fromJson(Map<String, dynamic> json) => TicketData(
    imagePath: json['imagePath'],
    captureDate: DateTime.parse(json['captureDate']),
    caption: json['caption'] ?? 'Unknown Location',
  );
}

class MemoryTicketApp extends StatelessWidget {
  const MemoryTicketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Memory Tickets',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFEDEAE5),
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

// ══════════════════════════════════════════════════════════
//  FEED SCREEN
// ══════════════════════════════════════════════════════════

class TicketFeedScreen extends StatefulWidget {
  const TicketFeedScreen({super.key});

  @override
  State<TicketFeedScreen> createState() => _TicketFeedScreenState();
}

class _TicketFeedScreenState extends State<TicketFeedScreen> {
  List<TicketData> _archives = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadArchives();
  }

  Future<void> _loadArchives() async {
    final prefs = await SharedPreferences.getInstance();
    final String? ticketsJson = prefs.getString('saved_tickets');

    if (ticketsJson != null) {
      final List<dynamic> decoded = jsonDecode(ticketsJson);
      setState(() {
        _archives = decoded.map((item) => TicketData.fromJson(item)).toList();
      });
    }
  }

  Future<void> _saveArchives() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(_archives.map((t) => t.toJson()).toList());
    await prefs.setString('saved_tickets', encoded);
  }

  // --- DELETE LOGIC ---
  Future<void> _deleteTicket(int index) async {
    final ticket = _archives[index];

    try {
      final file = File(ticket.imagePath);
      if (await file.exists()) {
        await file.delete();
      }

      setState(() {
        _archives.removeAt(index);
      });

      await _saveArchives();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ticket shredded.', style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint("Error deleting ticket: $e");
    }
  }

  Future<void> _captureMemory() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (photo != null) {
        TextEditingController captionController = TextEditingController();

        if (!context.mounted) return;
        String? enteredCaption = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text('Log the moment', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              content: TextField(
                controller: captionController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Location, thought, or feeling...',
                  hintStyle: TextStyle(color: Colors.grey),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF2C363F)),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, ''),
                  child: const Text('Skip', style: TextStyle(color: Colors.grey)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, captionController.text),
                  child: const Text('Archive', style: TextStyle(color: Color(0xFF2C363F), fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );

        if (enteredCaption == null) return;

        final directory = await getApplicationDocumentsDirectory();
        final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        final String savedPath = '${directory.path}/$fileName';

        await File(photo.path).copy(savedPath);

        setState(() {
          _archives.insert(0, TicketData(
            imagePath: savedPath,
            captureDate: DateTime.now(),
            caption: enteredCaption.isEmpty ? 'Untitled Document' : enteredCaption,
          ));
        });

        await _saveArchives();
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
          style: TextStyle(letterSpacing: 2.0, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _archives.isEmpty
          ? const Center(
        child: Text(
          'No memory tickets yet.\nTap + to capture a moment.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      )
          : ListView.builder(
        itemCount: _archives.length,
        itemBuilder: (context, index) {
          final ticket = _archives[index];

          // --- SWIPE TO DELETE UI ---
          return Dismissible(
            key: Key(ticket.captureDate.toIso8601String()),
            direction: DismissDirection.endToStart,
            background: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.red.shade400,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 32.0),
              child: const Icon(Icons.delete_outline, color: Colors.white, size: 32),
            ),
            onDismissed: (direction) {
              _deleteTicket(index);
            },
            child: MemoryTicket(
              imageFile: File(ticket.imagePath),
              captureDate: ticket.captureDate,
              caption: ticket.caption,
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _captureMemory,
        backgroundColor: const Color(0xFF2C363F),
        child: const Icon(Icons.camera_alt, color: Colors.white),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  _TicketShapeClipper
// ══════════════════════════════════════════════════════════

class _TicketShapeClipper extends CustomClipper<Path> {
  final double notchFraction;

  const _TicketShapeClipper({required this.notchFraction});

  @override
  Path getClip(Size size) {
    const double cr = 12.0;
    const double nr = 16.0;
    final double ny = size.height * notchFraction;

    return Path()
      ..moveTo(cr, 0)
      ..lineTo(size.width - cr, 0)
      ..arcToPoint(Offset(size.width, cr), radius: const Radius.circular(cr), clockwise: true)
      ..lineTo(size.width, ny - nr)
      ..arcToPoint(Offset(size.width, ny + nr), radius: Radius.circular(nr), clockwise: false)
      ..lineTo(size.width, size.height - cr)
      ..arcToPoint(Offset(size.width - cr, size.height), radius: const Radius.circular(cr), clockwise: true)
      ..lineTo(cr, size.height)
      ..arcToPoint(Offset(0, size.height - cr), radius: const Radius.circular(cr), clockwise: true)
      ..lineTo(0, ny + nr)
      ..arcToPoint(Offset(0, ny - nr), radius: Radius.circular(nr), clockwise: false)
      ..lineTo(0, cr)
      ..arcToPoint(const Offset(cr, 0), radius: const Radius.circular(cr), clockwise: true)
      ..close();
  }

  @override
  bool shouldReclip(_TicketShapeClipper old) => old.notchFraction != notchFraction;
}

// ══════════════════════════════════════════════════════════
//  _PerforationPainter
// ══════════════════════════════════════════════════════════

class _PerforationPainter extends CustomPainter {
  final Color color;
  final double dashWidth;
  final double gapWidth;
  final double strokeWidth;

  const _PerforationPainter({
    this.color = const Color(0xFFBBB3A6),
    this.dashWidth = 5.0,
    this.gapWidth = 5.0,
    this.strokeWidth = 1.5,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + dashWidth, size.width), size.height / 2),
        paint,
      );
      x += dashWidth + gapWidth;
    }
  }

  @override
  bool shouldRepaint(_PerforationPainter old) => old.color != color || old.dashWidth != dashWidth;
}

// ══════════════════════════════════════════════════════════
//  _BarcodePainter
// ══════════════════════════════════════════════════════════

class _BarcodePainter extends CustomPainter {
  final int seed;
  const _BarcodePainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    final paint = Paint()
      ..color = const Color(0xFF2C363F)
      ..style = PaintingStyle.fill;

    canvas.drawRect(Rect.fromLTWH(0.0, 0, 2.5, size.height), paint);
    canvas.drawRect(Rect.fromLTWH(4.0, 0, 1.0, size.height), paint);
    double x = 7.0;

    while (x < size.width - 9) {
      final barW = rng.nextDouble() * 2.0 + 0.7;
      final gapW = rng.nextDouble() * 2.0 + 0.8;
      if (x + barW + gapW > size.width - 9) break;
      canvas.drawRect(Rect.fromLTWH(x, 0, barW, size.height), paint);
      x += barW + gapW;
    }

    canvas.drawRect(Rect.fromLTWH(size.width - 6.0, 0, 1.0, size.height), paint);
    canvas.drawRect(Rect.fromLTWH(size.width - 3.5, 0, 2.5, size.height), paint);
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.seed != seed;
}

// ══════════════════════════════════════════════════════════
//  MemoryTicket (With Save to Gallery Feature)
// ══════════════════════════════════════════════════════════

class MemoryTicket extends StatefulWidget {
  final File imageFile;
  final DateTime captureDate;
  final String caption;

  const MemoryTicket({
    super.key,
    required this.imageFile,
    required this.captureDate,
    required this.caption,
  });

  @override
  State<MemoryTicket> createState() => _MemoryTicketState();
}

class _MemoryTicketState extends State<MemoryTicket> {
  final GlobalKey _ticketKey = GlobalKey();
  bool _isSaving = false;

  static const Color _bg = Color(0xFFF5F1EC);
  static const Color _ink = Color(0xFF2C363F);
  static const Color _muted = Color(0xFF9A8F84);
  static const Color _faint = Color(0xFFD0C9BE);

  static const double _kFilmH = 20.0;
  static const double _kBodyH = 205.0;
  static const double _kPerfH = 14.0;
  static const double _kStubH = 104.0;

  String get _ticketId {
    final ms = widget.captureDate.millisecondsSinceEpoch;
    final hash = (ms ^ (ms >> 16)).abs() % 99999;
    return 'MEM·${DateFormat('yyMMdd').format(widget.captureDate)}·${hash.toString().padLeft(5, '0')}';
  }

  int get _barcodeSeed => widget.captureDate.millisecondsSinceEpoch.abs();

  String get _seatLabel {
    final letter = String.fromCharCode(65 + widget.captureDate.millisecondsSinceEpoch % 26);
    final num = ((widget.captureDate.second % 20) + 1).toString().padLeft(2, '0');
    return '$letter$num';
  }

  Future<void> _saveToGallery() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      RenderRepaintBoundary boundary = _ticketKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData != null) {
        Uint8List pngBytes = byteData.buffer.asUint8List();

        // The new, ultra-clean saving method
        await Gal.putImageBytes(pngBytes);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ticket archived to Gallery!', style: TextStyle(fontWeight: FontWeight.bold)),
              backgroundColor: Color(0xFF2C363F),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Error saving ticket: $e");
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: _saveToGallery,
      child: Opacity(
        opacity: _isSaving ? 0.7 : 1.0,
        child: RepaintBoundary(
          key: _ticketKey,
          child: LayoutBuilder(builder: (context, outer) {
            final double ticketW = outer.maxWidth - 48.0;
            final double imageH = ticketW * 9.0 / 16.0;
            final double totalH = _kFilmH + imageH + _kBodyH + _kPerfH + _kStubH;
            final double notchFrac = (_kFilmH + imageH + _kBodyH + _kPerfH / 2.0) / totalH;

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF000000).withOpacity(0.20),
                    blurRadius: 36,
                    spreadRadius: -6,
                    offset: const Offset(0, 16),
                  ),
                  BoxShadow(
                    color: const Color(0xFF000000).withOpacity(0.07),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipPath(
                clipper: _TicketShapeClipper(notchFraction: notchFrac),
                child: Container(
                  color: _bg,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildFilmStrip(ticketW),
                      _buildPhotoFrame(),
                      _buildBody(),
                      SizedBox(
                        height: _kPerfH,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: CustomPaint(painter: const _PerforationPainter()),
                        ),
                      ),
                      _buildStub(),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildFilmStrip(double ticketW) {
    const double holeW = 10.0;
    const double holeH = 6.0;
    const double gap = 13.0;
    const double sidePad = 8.0;

    final int count = ((ticketW - sidePad * 2 + gap) / (holeW + gap)).floor().clamp(1, 28);

    return Container(
      height: _kFilmH,
      color: const Color(0xFF1B1B19),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count * 2 - 1, (i) {
          if (i.isOdd) return const SizedBox(width: 13.0);
          return Container(
            width: holeW,
            height: holeH,
            decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(1.5)),
          );
        }),
      ),
    );
  }

  Widget _buildPhotoFrame() {
    final frameNum = (widget.captureDate.millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(widget.imageFile, fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, const Color(0xFF000000).withOpacity(0.52)],
                stops: const [0.42, 1.0],
              ),
            ),
          ),
          Positioned(
            top: 9, left: 14,
            child: Text(frameNum, style: TextStyle(fontFamily: 'Courier New', fontSize: 7.5, color: Colors.white.withOpacity(0.42), letterSpacing: 1.5)),
          ),
          Positioned(
            top: 8, right: 12,
            child: Icon(Icons.camera_outlined, color: Colors.white.withOpacity(0.38), size: 14),
          ),
          Positioned(
            bottom: 11, left: 14,
            child: Text('MEMORY  ARCHIVE', style: TextStyle(fontSize: 8.0, letterSpacing: 3.5, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.58))),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final dateStr = DateFormat('dd MMM yyyy').format(widget.captureDate).toUpperCase();
    final timeStr = DateFormat('HH : mm').format(widget.captureDate);
    final dayStr = DateFormat('EEEE').format(widget.captureDate).toUpperCase();

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              _MicroLabel('ADMIT ONE'),
              _MicroLabel('ORIGINAL PRINT'),
            ],
          ),
          const SizedBox(height: 14),

          Text(
            widget.caption.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _ink,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),

          Text(dateStr, style: const TextStyle(fontFamily: 'Courier New', fontSize: 20, fontWeight: FontWeight.bold, color: _ink, letterSpacing: 1.6, height: 1.0)),
          const SizedBox(height: 7),

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(timeStr, style: const TextStyle(fontFamily: 'Courier New', fontSize: 13, color: _ink, letterSpacing: 2.0, height: 1.0)),
              const SizedBox(width: 10),
              Container(width: 1, height: 11, color: _faint),
              const SizedBox(width: 10),
              Text(dayStr, style: const TextStyle(fontSize: 9, color: _muted, letterSpacing: 2.0)),
            ],
          ),
          const SizedBox(height: 14),

          SizedBox(
            height: 2,
            child: CustomPaint(painter: const _PerforationPainter(color: Color(0xFFD8D2CB), dashWidth: 3.0, gapWidth: 4.5, strokeWidth: 1.0)),
          ),
          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _MicroLabel('TICKET NO.'),
                  const SizedBox(height: 5),
                  Text(_ticketId, style: const TextStyle(fontFamily: 'Courier New', fontSize: 10.5, color: _ink, letterSpacing: 1.0)),
                ],
              ),
              const Icon(Icons.adjust, size: 34, color: _faint),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStub() {
    return SizedBox(
      height: _kStubH,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _MicroLabel('SEAT'),
                const SizedBox(height: 3),
                Text(_seatLabel, style: const TextStyle(fontFamily: 'Courier New', fontSize: 20, fontWeight: FontWeight.bold, color: _ink, letterSpacing: 1.5)),
              ],
            ),
            const SizedBox(width: 16),
            const VerticalDivider(width: 1, thickness: 1, indent: 8, endIndent: 8, color: _faint),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: CustomPaint(painter: _BarcodePainter(seed: _barcodeSeed))),
                  const SizedBox(height: 5),
                  Text(_ticketId, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Courier New', fontSize: 6.5, color: _muted, letterSpacing: 0.8)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════
//  _MicroLabel
// ══════════════════════════════════════════════════════════

class _MicroLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _MicroLabel(this.text, {this.color = const Color(0xFF9A8F84)});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontSize: 8.5, letterSpacing: 2.2, fontWeight: FontWeight.w600, color: color),
    );
  }
}