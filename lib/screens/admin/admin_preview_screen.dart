import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../services/pdf_service.dart';
import '../../services/api_service.dart';

class AdminPreviewScreen extends StatefulWidget {
  final String bookingRef; // The 4 digit code, e.g., "4099"

  const AdminPreviewScreen({super.key, required this.bookingRef});

  @override
  State<AdminPreviewScreen> createState() => _AdminPreviewScreenState();
}

class _AdminPreviewScreenState extends State<AdminPreviewScreen> {
  Map<String, dynamic>? bookingData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBookingDetails();
  }

  Future<void> _fetchBookingDetails() async {
    // Re-using the exact same API call you made for the Kiosk!
    final data = await ApiService.getBookingByRef(widget.bookingRef);
    setState(() {
      bookingData = data;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Booking Report: #${widget.bookingRef}"),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : bookingData == null || bookingData!.containsKey('error')
              ? const Center(child: Text("Booking not found or incomplete."))
              : PdfPreview(
                  // This brilliant widget comes from the 'printing' package
                  // It automatically provides Print and Download buttons!
                  build: (format) =>
                      PdfService.generateWaiverPdfBytes(bookingData!),
                  allowSharing: true,
                  allowPrinting: true,
                  canChangeOrientation: false,
                  canChangePageFormat: false,
                ),
    );
  }
}
