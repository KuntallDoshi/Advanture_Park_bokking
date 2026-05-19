import 'dart:typed_data';
import 'package:advanture_project/services/api_service.dart';
import 'package:advanture_project/widget/shimmer_history_item.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_colors.dart';
import '../../services/pdf_service.dart';
import 'dart:html' as html;

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  bool isLoading = true;
  List<dynamic> bookings = [];
  String searchQuery = "";

  // 🟢 NEW: Date Range Filter State
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  // 🟢 UPDATED: Pass date range to API
  Future<void> _loadHistory() async {
    setState(() => isLoading = true);

    String? startDate;
    String? endDate;

    if (_selectedDateRange != null) {
      startDate = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start);
      endDate = DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end);
    }

    final data = await ApiService.getReports(
      search: searchQuery,
      startDate: startDate,
      endDate: endDate,
    );

    setState(() {
      bookings = data;
      isLoading = false;
    });
  }

  // 🟢 NEW: Date Picker Dialog
  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: AppColors.primary,
            colorScheme: const ColorScheme.light(primary: AppColors.primary),
            buttonTheme:
                const ButtonThemeData(textTheme: ButtonTextTheme.primary),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _selectedDateRange = picked);
      _loadHistory();
    }
  }

  Future<void> _shareToWhatsApp(Map<String, dynamic> b) async {
    html.WindowBase? newTab;
    try {
      newTab = html.window.open('', '_blank');
    } catch (e) {
      debugPrint("Popup blocked: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text("Pop-up blocked. Please allow pop-ups for this site."),
            backgroundColor: Colors.red));
      }
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
          child: CircularProgressIndicator(color: AppColors.primary)),
    );

    try {
      final contact = b['contactDetails'] ?? {};
      final String name = contact['fullName'] ?? 'Guest';
      final String rawMobile = contact['mobileNo'] ?? '';
      final String ref = b['bookingRef'] ?? 'N/A';
      final amount = b['totalAmount'] ?? 0;

      final Uint8List receiptBytes = await PdfService.generateReceiptBytes(b);
      final Uint8List waiverBytes = await PdfService.generateWaiverPdfBytes(b);

      final response =
          await ApiService.uploadPdfsToServer(ref, receiptBytes, waiverBytes);

      if (mounted) Navigator.pop(context);

      if (response != null && response['success'] == true) {
        String receiptUrl = response['receiptUrl'] ?? '';
        String waiverUrl = response['waiverUrl'] ?? '';

        String cleanMobile = rawMobile.replaceAll(RegExp(r'\D'), '');
        if (cleanMobile.length == 10) cleanMobile = '91$cleanMobile';

        final String message = "*🧾 NEW BOOKING – DEVKA ADVENTURE ZONE*\n\n"
            "*👤 Guest:* $name\n"
            "*🔖 Booking Ref:* $ref\n"
            "*💰 Total Paid:* ₹$amount\n\n"
            "📄 *Download Receipt:*\n$receiptUrl\n\n"
            "📝 *Download Form:*\n$waiverUrl\n\n"
            "Thank you for visiting us. Have a thrilling day! 🙏\n"
            "*– Team Devka Adventure Zone*";

        final String encodedMessage = Uri.encodeComponent(message);
        final String whatsappUrl =
            "https://api.whatsapp.com/send?phone=$cleanMobile&text=$encodedMessage";

        if (newTab != null) {
          newTab.location.href = whatsappUrl;
        }
      } else {
        if (newTab != null) newTab.close();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text("Failed to upload files to server.")));
        }
      }
    } catch (e) {
      if (newTab != null) newTab.close();
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  String _formatDateTime(String? dateStr, String? createdAtStr) {
    String finalString = dateStr ?? "N/A";
    if (createdAtStr != null && createdAtStr.isNotEmpty) {
      try {
        DateTime parsedDate = DateTime.parse(createdAtStr).toLocal();
        String formattedTime = DateFormat('hh:mm a').format(parsedDate);
        finalString += " at $formattedTime";
      } catch (e) {
        debugPrint("Error parsing time: $e");
      }
    }
    return finalString;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isMobile = size.width < 700;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC), // Softer background
      appBar: AppBar(
        title: const Text("Booking History",
            style: TextStyle(
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 0.5)),
        backgroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // --- 🟢 MODERN TOP SEARCH & FILTER BAR ---
          Container(
            padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 15 : 30, vertical: isMobile ? 15 : 20),
            decoration: BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 24,
                  offset: const Offset(0, 8))
            ]),
            child: Wrap(
              spacing: 15,
              runSpacing: 15,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Search Box
                SizedBox(
                  width: isMobile ? double.infinity : 350,
                  child: TextField(
                    onChanged: (val) {
                      searchQuery = val;
                      _loadHistory();
                    },
                    decoration: InputDecoration(
                      hintText: "Search Ref, Name, Mobile...",
                      hintStyle:
                          TextStyle(fontSize: 14, color: Colors.grey.shade400),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: AppColors.primary),
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 20),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none),
                    ),
                  ),
                ),

                // Date Filter Button
                InkWell(
                  onTap: _pickDateRange,
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                        color: _selectedDateRange == null
                            ? Colors.white
                            : AppColors.primary.withOpacity(0.1),
                        border: Border.all(
                            color: _selectedDateRange == null
                                ? Colors.grey.shade300
                                : AppColors.primary),
                        borderRadius: BorderRadius.circular(30)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.calendar_month_rounded,
                            size: 18,
                            color: _selectedDateRange == null
                                ? Colors.grey.shade600
                                : AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          _selectedDateRange == null
                              ? "Filter Dates"
                              : "${DateFormat('dd MMM').format(_selectedDateRange!.start)} - ${DateFormat('dd MMM').format(_selectedDateRange!.end)}",
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _selectedDateRange == null
                                  ? Colors.grey.shade700
                                  : AppColors.primary),
                        ),
                        if (_selectedDateRange != null) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              setState(() => _selectedDateRange = null);
                              _loadHistory();
                            },
                            child: const Icon(Icons.close_rounded,
                                size: 18, color: Colors.redAccent),
                          )
                        ]
                      ],
                    ),
                  ),
                ),

                // Refresh Button
                Container(
                  decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle),
                  child: IconButton(
                    onPressed: _loadHistory,
                    icon: const Icon(Icons.refresh_rounded,
                        color: AppColors.primary),
                    tooltip: "Refresh Records",
                  ),
                )
              ],
            ),
          ),

          // --- CONTENT AREA ---
          Expanded(
            child: isLoading
                ? const ShimmerHistoryItem()
                : bookings.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: EdgeInsets.all(isMobile ? 15 : 30),
                        physics: const BouncingScrollPhysics(),
                        itemCount: bookings.length,
                        itemBuilder: (context, index) {
                          final b = bookings[index];

                          // 🟢 STAGGERED ENTRANCE ANIMATION
                          return TweenAnimationBuilder(
                            tween: Tween<double>(begin: 0, end: 1),
                            duration: Duration(
                                milliseconds:
                                    400 + (index * 100).clamp(0, 500)),
                            curve: Curves.easeOutCubic,
                            builder: (context, double val, child) {
                              return Transform.translate(
                                offset: Offset(0, 30 * (1 - val)),
                                child: Opacity(opacity: val, child: child),
                              );
                            },
                            child: _buildModernHistoryCard(b, isMobile),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  // --- 🟢 MODERN, PREMIUM CARD UI ---
  Widget _buildModernHistoryCard(Map<String, dynamic> b, bool isMobile) {
    final bool isPaid = b['paymentStatus'] == 'SUCCESS';
    final contact = b['contactDetails'] ?? {};
    final String displayDateTime = _formatDateTime(b['date'], b['createdAt']);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // TOP SECTION: Details
          Padding(
            padding: EdgeInsets.all(isMobile ? 20 : 25),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Animated Status Icon
                Container(
                  padding: EdgeInsets.all(isMobile ? 12 : 16),
                  decoration: BoxDecoration(
                      color: (isPaid ? Colors.green : Colors.orange)
                          .withOpacity(0.1),
                      shape: BoxShape.circle),
                  child: Icon(
                      isPaid
                          ? Icons.check_circle_rounded
                          : Icons.pending_actions_rounded,
                      color: isPaid ? Colors.green : Colors.orange,
                      size: isMobile ? 24 : 32),
                ),
                SizedBox(width: isMobile ? 15 : 20),

                // Guest Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Ref: #${b['bookingRef'] ?? 'N/A'}",
                              style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: isMobile ? 16 : 20,
                                  color: AppColors.textDark)),

                          // Payment Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                color: (isPaid ? Colors.green : Colors.orange)
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10)),
                            child: Text(isPaid ? "PAID" : "PENDING",
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        isPaid ? Colors.green : Colors.orange)),
                          )
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(contact['fullName'] ?? "Guest",
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: isMobile ? 14 : 16,
                              color: Colors.black87)),
                      const SizedBox(height: 10),

                      // Chips wrapped for responsiveness
                      Wrap(
                        spacing: 15,
                        runSpacing: 8,
                        children: [
                          _buildInfoChip(
                              Icons.calendar_today_rounded, displayDateTime),
                          _buildInfoChip(Icons.phone_iphone_rounded,
                              contact['mobileNo'] ?? "N/A"),
                        ],
                      ),
                    ],
                  ),
                ),
                // Price for Desktop (on right)
                if (!isMobile)
                  Padding(
                    padding: const EdgeInsets.only(left: 20),
                    child: Text("₹${b['totalAmount'] ?? 0}",
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 28,
                            color: AppColors.primary)),
                  ),
              ],
            ),
          ),

          // Price for Mobile (Below info)
          if (isMobile)
            Padding(
              padding: const EdgeInsets.only(left: 20, bottom: 15),
              child: Text("₹${b['totalAmount'] ?? 0}",
                  style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                      color: AppColors.primary)),
            ),

          // 🟢 BOTTOM SECTION: Modern Action Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(24)),
                border: Border(top: BorderSide(color: Colors.grey.shade200))),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: [
                _buildActionPill(
                  icon: Icons.description_rounded,
                  label: "FORM",
                  color: Colors.blue,
                  onTap: () => PdfService.generateWaiverPdf(b),
                ),
                _buildActionPill(
                  icon: Icons.receipt_long_rounded,
                  label: "RECEIPT",
                  color: AppColors.primary,
                  onTap: () => PdfService.generateReceiptPdf(b),
                ),
                _buildActionPill(
                  icon: Icons.chat_bubble_rounded,
                  label: "WHATSAPP",
                  color: Colors.green.shade600,
                  isFilled: true,
                  onTap: () => _shareToWhatsApp(b),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  // 🟢 Helper for Modern Action Buttons
  Widget _buildActionPill(
      {required IconData icon,
      required String label,
      required Color color,
      required VoidCallback onTap,
      bool isFilled = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
            color: isFilled ? color : color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border:
                isFilled ? null : Border.all(color: color.withOpacity(0.3))),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isFilled ? Colors.white : color),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isFilled ? Colors.white : color)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 6),
        Text(text,
            style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 10))
                ]),
            child: Icon(Icons.history_toggle_off_rounded,
                size: 80, color: Colors.grey.shade300),
          ),
          const SizedBox(height: 25),
          const Text("No bookings found",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87)),
          const SizedBox(height: 10),
          const Text("Try adjusting your search or date filter.",
              style: TextStyle(fontSize: 15, color: Colors.grey)),
        ],
      ),
    );
  }
}
