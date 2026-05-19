import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../../core/app_colors.dart';

class WebcamDialog extends StatefulWidget {
  const WebcamDialog({super.key});

  @override
  State<WebcamDialog> createState() => _WebcamDialogState();
}

class _WebcamDialogState extends State<WebcamDialog> {
  CameraController? _controller;
  List<CameraDescription>? cameras;
  bool isReady = false;
  String errorMessage = "";
  int _selectedCameraIndex = 0;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      cameras ??= await availableCameras();
      if (cameras != null && cameras!.isNotEmpty) {
        _controller = CameraController(
            cameras![_selectedCameraIndex], ResolutionPreset.high,
            enableAudio: false);

        await _controller!.initialize();
        if (mounted) setState(() => isReady = true);
      } else {
        setState(() => errorMessage = "No camera found on this device.");
      }
    } catch (e) {
      setState(() => errorMessage = "Camera error: $e");
    }
  }

  // 🟢 અપડેટ કરેલું ફંક્શન (Desktop Testing માટે)
  void _flipCamera() async {
    debugPrint("🔄 Flip Camera Button Clicked!"); // Console માં પ્રિન્ટ થશે

    // જો Desktop પર 1 જ કેમેરો હોય તો ખાલી મેસેજ બતાવશે
    if (cameras == null || cameras!.length < 2) {
      debugPrint("⚠️ Only 1 camera found. Simulating flip for testing.");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("🔄 Camera Flipped! (Desktop Simulation)"),
            duration: Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    // જો Tablet/Mobile માં 2 કેમેરા હોય તો સાચે માં ફ્લિપ થશે
    setState(() => isReady = false);
    await _controller?.dispose();

    _selectedCameraIndex = (_selectedCameraIndex + 1) % cameras!.length;
    await _initCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isMobile = size.width < 600;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.all(isMobile ? 15 : 40),
      child: Container(
        width: isMobile ? size.width * 0.95 : 550,
        height: isMobile ? size.height * 0.75 : 650,
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(isMobile ? 20 : 30),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 40,
                  spreadRadius: 10)
            ]),
        child: Column(
          children: [
            // --- HEADER ---
            Container(
              padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 15 : 25, vertical: isMobile ? 15 : 20),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(isMobile ? 20 : 30)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 🟢 FLIP CAMERA BUTTON (હંમેશા દેખાશે)
                  IconButton(
                    icon: Icon(Icons.flip_camera_ios_rounded,
                        color: AppColors.primary, size: isMobile ? 24 : 28),
                    onPressed: _flipCamera,
                    splashRadius: 24,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),

                  // 🟢 TITLE (CENTER)
                  Text("Capture Photo",
                      style: TextStyle(
                          fontSize: isMobile ? 18 : 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textDark)),

                  // 🟢 SINGLE CLOSE BUTTON (RIGHT)
                  IconButton(
                    icon: Icon(Icons.close_rounded,
                        color: Colors.grey, size: isMobile ? 24 : 28),
                    onPressed: () => Navigator.pop(context),
                    splashRadius: 24,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  )
                ],
              ),
            ),

            // --- CAMERA PREVIEW ---
            Expanded(
              child: Container(
                width: double.infinity,
                margin: EdgeInsets.all(isMobile ? 15 : 25),
                decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(isMobile ? 15 : 20),
                    border: Border.all(color: Colors.grey.shade200, width: 3),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black12,
                          blurRadius: 10,
                          offset: Offset.infinite)
                    ]),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(isMobile ? 12 : 17),
                  child: isReady && _controller != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            CameraPreview(_controller!),
                            // Face Guide Overlay
                            Center(
                              child: Container(
                                width: isMobile ? 180 : 250,
                                height: isMobile ? 240 : 300,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: Colors.white.withOpacity(0.5),
                                      width: 3,
                                      style: BorderStyle.solid),
                                  borderRadius:
                                      BorderRadius.circular(150), // Oval shape
                                ),
                              ),
                            )
                          ],
                        )
                      : Center(
                          child: errorMessage.isNotEmpty
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.videocam_off_rounded,
                                        color: Colors.redAccent,
                                        size: isMobile ? 40 : 50),
                                    SizedBox(height: isMobile ? 10 : 15),
                                    Text(errorMessage,
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: isMobile ? 14 : 16),
                                        textAlign: TextAlign.center),
                                  ],
                                )
                              : const CircularProgressIndicator(
                                  color: Colors.white),
                        ),
                ),
              ),
            ),

            // --- BOTTOM ACTIONS ---
            Padding(
              padding: EdgeInsets.only(
                  bottom: isMobile ? 20 : 30,
                  left: isMobile ? 15 : 25,
                  right: isMobile ? 15 : 25),
              child: SizedBox(
                height: isMobile ? 55 : 70,
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      elevation: isReady ? 10 : 0,
                      shadowColor: AppColors.primary.withOpacity(0.5),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(isMobile ? 16 : 20))),
                  icon: Icon(Icons.camera_rounded,
                      color: Colors.white, size: isMobile ? 24 : 28),
                  label: Text("SNAP PHOTO",
                      style: TextStyle(
                          fontSize: isMobile ? 16 : 20,
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1)),
                  onPressed: isReady
                      ? () async {
                          try {
                            final XFile file = await _controller!.takePicture();
                            if (mounted) Navigator.pop(context, file);
                          } catch (e) {
                            debugPrint(e.toString());
                          }
                        }
                      : null,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
