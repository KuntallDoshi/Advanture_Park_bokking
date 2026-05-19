import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_colors.dart';
import '../../../providers/pos_provider.dart';
import '../../../services/api_service.dart';

class TopUpDialog extends StatefulWidget {
  const TopUpDialog({super.key});

  @override
  State<TopUpDialog> createState() => _TopUpDialogState();
}

class _TopUpDialogState extends State<TopUpDialog> {
  final TextEditingController _refController = TextEditingController();
  int _step = 1;
  bool _isLoading = false;
  String _errorMessage = "";

  // Booking Data
  Map<String, dynamic>? _existingBooking;

  // Activities Selection State
  List<dynamic> _availableActivities = [];
  Map<String, int> _selectedQuantities = {};

  // 🟢 PAYMENT METHOD STATE
  String _selectedPaymentMethod = "CASH";
  Timer? _statusTimer;

  @override
  void initState() {
    super.initState();
    _availableActivities =
        Provider.of<PosProvider>(context, listen: false).activities;
    for (var act in _availableActivities) {
      _selectedQuantities[act.id] = 0;
    }
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  // --- STEP 1: FIND BOOKING ---
  Future<void> _findBooking() async {
    if (_refController.text.trim().isEmpty) return;
    setState(() {
      _isLoading = true;
      _errorMessage = "";
    });

    final booking = await ApiService.getBookingByRef(
        _refController.text.trim().toUpperCase());

    setState(() {
      _isLoading = false;
      if (booking != null && !booking.containsKey('error')) {
        _existingBooking = booking;
        _step = 2; // Move to activity selection
      } else {
        _errorMessage =
            booking?['error'] ?? "Booking not found. Check the code.";
      }
    });
  }

  double get _totalAmount {
    double total = 0;
    for (var act in _availableActivities) {
      int qty = _selectedQuantities[act.id] ?? 0;
      total += (act.price * qty);
    }
    return total;
  }

  // ==========================================
  // 🟢 POS PAYMENT LOGIC FOR TOP-UP
  // ==========================================
  void _handleTopUpPayment() async {
    if (_totalAmount <= 0) return;

    if (_selectedPaymentMethod == "CASH") {
      // 🟢 CASH: સીધું ડેટાબેઝ માં સેવ કરો
      _processTopUp();
    } else {
      // 🟢 CARD or UPI: POS Machine માં મોકલો
      String actionId = _selectedPaymentMethod == "UPI" ? "133" : "1";
      String tempUrn = "TOPUP_${DateTime.now().millisecondsSinceEpoch}";
      String currentCounterTid = "3304975A";

      _showPaymentWaitingDialog();

      try {
        await ApiService.initiatePosPayment(
            _totalAmount, tempUrn, currentCounterTid, actionId);

        _statusTimer =
            Timer.periodic(const Duration(seconds: 5), (timer) async {
          final statusResponse =
              await ApiService.checkPosStatus(tempUrn, currentCounterTid);

          if (statusResponse != null) {
            String status =
                statusResponse['status']?.toString().toUpperCase() ?? '';

            if (status == 'SUCCESS') {
              timer.cancel();
              if (Navigator.canPop(context))
                Navigator.pop(context); // Close Waiting Dialog
              _processTopUp(); // 🟢 ડેટાબેઝ માં સેવ કરો
            } else if (status == 'EXPIRED' || status == 'FAILED') {
              timer.cancel();
              if (Navigator.canPop(context))
                Navigator.pop(context); // Close Waiting Dialog
              setState(() => _errorMessage = "Payment Failed on Machine.");
            }
          }
        });
      } catch (e) {
        if (Navigator.canPop(context)) Navigator.pop(context);
        setState(() => _errorMessage = "Error connecting to POS: $e");
      }
    }
  }

  void _showPaymentWaitingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                  height: 50,
                  width: 50,
                  child: CircularProgressIndicator(
                      strokeWidth: 5, color: AppColors.primary)),
              const SizedBox(height: 25),
              const Text("Awaiting Payment",
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark)),
              const SizedBox(height: 10),
              Text("₹$_totalAmount",
                  style: const TextStyle(
                      fontSize: 26,
                      color: AppColors.success,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 15),
              Text("Ask customer to use $_selectedPaymentMethod on POS.",
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(color: AppColors.textGrey, fontSize: 14)),
              const SizedBox(height: 25),
              TextButton(
                onPressed: () {
                  _statusTimer?.cancel();
                  Navigator.pop(ctx);
                  setState(() => _errorMessage = "Payment Cancelled.");
                },
                child: const Text("Cancel",
                    style: TextStyle(
                        color: Colors.red,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              )
            ],
          ),
        ),
      ),
    );
  }

  // --- FINAL SAVE TO DB ---
  Future<void> _processTopUp() async {
    setState(() {
      _isLoading = true;
      _errorMessage = "";
    });

    List<Map<String, dynamic>> newActivities = [];
    for (var act in _availableActivities) {
      int qty = _selectedQuantities[act.id] ?? 0;
      if (qty > 0) {
        for (int i = 0; i < qty; i++) {
          newActivities.add({
            "activityId": act.id,
            "name": act.name,
            "price": act.price,
            "slot": "Anytime"
          });
        }
      }
    }

    // 🟢 Send paymentMethod to Backend
    bool success = await ApiService.topUpExistingBooking(
      bookingRef: _existingBooking!['bookingRef'],
      newActivities: newActivities,
      additionalAmount: _totalAmount,
      paymentMethod: _selectedPaymentMethod,
    );

    setState(() => _isLoading = false);

    if (success && mounted) {
      Navigator.pop(context); // Close the TopUp Dialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("✅ Activities Successfully Added & Paid!"),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      setState(() =>
          _errorMessage = "Failed to add activities to database. Try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isMobile = size.width < 600;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.all(isMobile ? 15 : 40),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: isMobile ? size.width * 0.95 : 650,
        height: _step == 1
            ? (isMobile ? 320 : 350)
            : (isMobile ? size.height * 0.85 : 750),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 40)
          ],
        ),
        child: Column(
          children: [
            // HEADER
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.bolt_rounded,
                            color: Colors.orange),
                      ),
                      const SizedBox(width: 15),
                      Text(_step == 1 ? "Top-Up Booking" : "Add Activities",
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textDark)),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
            ),

            // CONTENT
            Expanded(
              child: _step == 1
                  ? _buildStep1FindBooking()
                  : _buildStep2AddActivities(isMobile),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1FindBooking() {
    return Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
              "Enter the customer's existing 4-digit or 6-character booking code.",
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textGrey, fontSize: 16)),
          const SizedBox(height: 25),
          TextField(
            controller: _refController,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(
                fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 5),
            decoration: InputDecoration(
              hintText: "MA0001",
              hintStyle: TextStyle(color: Colors.grey.shade300),
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none),
            ),
            onSubmitted: (_) => _findBooking(),
          ),
          if (_errorMessage.isNotEmpty) ...[
            const SizedBox(height: 15),
            Text(_errorMessage,
                style: const TextStyle(
                    color: Colors.red, fontWeight: FontWeight.bold)),
          ],
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16))),
              onPressed: _isLoading ? null : _findBooking,
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("FIND BOOKING",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStep2AddActivities(bool isMobile) {
    int maxPax = _existingBooking?['paxCount'] ?? 1;
    String guestName =
        _existingBooking?['contactDetails']?['fullName'] ?? "Guest";

    return Column(
      children: [
        // INFO BANNER
        Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.success.withOpacity(0.3))),
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success),
              const SizedBox(width: 10),
              Expanded(
                child: Text("Found Booking for $guestName ($maxPax Guests)",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                        fontSize: 16)),
              ),
            ],
          ),
        ),

        // ACTIVITY LIST
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _availableActivities.length,
            itemBuilder: (context, index) {
              final act = _availableActivities[index];
              int qty = _selectedQuantities[act.id] ?? 0;
              bool hasSelected = qty > 0;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 15),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: hasSelected
                      ? AppColors.primary.withOpacity(0.05)
                      : Colors.white,
                  border: Border.all(
                      color: hasSelected
                          ? AppColors.primary
                          : Colors.grey.shade200,
                      width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: Colors.grey.shade100, shape: BoxShape.circle),
                      child: const Icon(Icons.local_activity_rounded,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(act.name,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark)),
                          const SizedBox(height: 5),
                          Text("₹${act.price}",
                              style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textGrey,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    // Counter
                    Container(
                      decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove, size: 18),
                            onPressed: qty > 0
                                ? () => setState(
                                    () => _selectedQuantities[act.id] = qty - 1)
                                : null,
                          ),
                          Text("$qty",
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          IconButton(
                            icon: const Icon(Icons.add, size: 18),
                            onPressed: () => setState(() =>
                                _selectedQuantities[act.id] =
                                    qty + 1), // 🟢 Limit removed!
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              );
            },
          ),
        ),

        if (_errorMessage.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(_errorMessage,
                style: const TextStyle(
                    color: Colors.red, fontWeight: FontWeight.bold)),
          )
        ],

        // 🟢 NEW: BOTTOM PAYMENT BAR WITH DROPDOWN
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -5))
          ]),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Additional Amount",
                      style: TextStyle(
                          color: AppColors.textGrey,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  Text("₹$_totalAmount",
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(width: 20),

              // 🟢 PAYMENT METHOD SELECTOR
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedPaymentMethod,
                    icon: const Icon(Icons.arrow_drop_down,
                        color: AppColors.primary),
                    style: const TextStyle(
                        color: AppColors.textDark, fontWeight: FontWeight.bold),
                    items: ["CASH", "CARD", "UPI"].map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() {
                        _selectedPaymentMethod = newValue!;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(width: 15),

              // PAY BUTTON
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.textDark,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16))),
                  icon: const Icon(Icons.payments_rounded, color: Colors.white),
                  label: Text(_isLoading ? "WAITING..." : "PAY & ADD",
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                  onPressed: _totalAmount > 0 && !_isLoading
                      ? _handleTopUpPayment
                      : null,
                ),
              )
            ],
          ),
        )
      ],
    );
  }
}
