import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:async';
import '../../core/app_colors.dart';
import '../../providers/pos_provider.dart';
import '../../services/api_service.dart';

// 🟢 IMPORT YOUR NEW DIALOG HERE
import 'top_up_dialog.dart';

class PosBookingScreen extends StatefulWidget {
  const PosBookingScreen({super.key});

  @override
  State<PosBookingScreen> createState() => _PosBookingScreenState();
}

class _PosBookingScreenState extends State<PosBookingScreen> {
  Timer? _statusTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PosProvider>(context, listen: false).bookingDate =
          DateFormat('yyyy-MM-dd').format(DateTime.now());
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final size = MediaQuery.of(context).size;
    final bool isSmallScreen = size.width < 900;

    if (pos.generatedBookingRef != null) {
      return _buildSuccessScreen(context, pos, isSmallScreen);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.point_of_sale_rounded,
                color: Colors.amberAccent, size: isSmallScreen ? 24 : 28),
            SizedBox(width: isSmallScreen ? 8 : 12),
            Text("Smart POS",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: isSmallScreen ? 18 : 22,
                    letterSpacing: 0.5)),
          ],
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          // ===============================================
          // 🟢 ADDED: NEW TOP-UP BUTTON FOR EXISTING BOOKINGS
          // ===============================================
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 15),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orangeAccent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.bolt_rounded, size: 18),
                label: const Text("TOP-UP BOOKING",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                onPressed: () {
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const TopUpDialog(),
                  );
                },
              ),
            ),
          ),

          if (!isSmallScreen)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 25),
                child: Text(
                    DateFormat('EEEE, MMM d, yyyy').format(DateTime.now()),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
              ),
            )
        ],
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ==============================
          // LEFT COLUMN: MAIN INPUT FORM
          // ==============================
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isSmallScreen ? 15 : 40),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle("1. Booking Setup",
                      Icons.settings_suggest_rounded, isSmallScreen),
                  _buildResponsiveRow(isSmallScreen, [
                    _buildInfoCard(
                        title: "Visit Date",
                        value: pos.bookingDate.isEmpty
                            ? "Select Date"
                            : pos.bookingDate,
                        icon: Icons.calendar_month_rounded,
                        onTap: () => _selectDate(context, pos),
                        isSmallScreen: isSmallScreen),
                    _buildInfoCard(
                        title: "Total Pax (Group Size)",
                        value: "${pos.paxCount} Guests",
                        icon: Icons.groups_3_rounded,
                        onTap: () =>
                            _showPaxSelector(context, pos, isSmallScreen),
                        isSmallScreen: isSmallScreen),
                  ]),
                  SizedBox(height: isSmallScreen ? 25 : 40),

                  // 🟢 2. PRIMARY CONTACT
                  _buildSectionTitle("2. Primary Contact",
                      Icons.contact_mail_rounded, isSmallScreen),
                  Container(
                    padding: EdgeInsets.all(isSmallScreen ? 20 : 30),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 15,
                            offset: const Offset(0, 5))
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildResponsiveRow(isSmallScreen, [
                          _buildModernTextField(
                              label: "Full Name",
                              icon: Icons.person_outline,
                              onChanged: (val) => pos.primaryName = val),
                          _buildModernTextField(
                              label: "Mobile Number",
                              icon: Icons.phone_android_rounded,
                              isPhone: true,
                              onChanged: (val) => pos.primaryMobile = val),
                        ]),
                        SizedBox(height: isSmallScreen ? 15 : 25),
                        _buildModernTextField(
                            label: "Email Address (Optional)",
                            icon: Icons.alternate_email_rounded,
                            onChanged: (val) => pos.primaryEmail = val),
                      ],
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 25 : 40),

                  // 🟢 3. ACTIVITIES
                  _buildSectionTitle("3. Select Activities",
                      Icons.local_activity_rounded, isSmallScreen),
                  pos.isLoading && pos.activities.isEmpty
                      ? _buildShimmerActivities(isSmallScreen, size)
                      : Wrap(
                          spacing: isSmallScreen ? 15 : 20,
                          runSpacing: isSmallScreen ? 15 : 20,
                          children:
                              List.generate(pos.activities.length, (index) {
                            final act = pos.activities[index];
                            bool hasSelected = act.quantity > 0;
                            return SizedBox(
                              width: isSmallScreen ? double.infinity : 220,
                              child: _buildActivityCard(
                                  pos, index, act, hasSelected, isSmallScreen),
                            );
                          }),
                        )
                ],
              ),
            ),
          ),

          // ==============================
          // RIGHT COLUMN: CART SUMMARY
          // ==============================
          if (!isSmallScreen) _buildSidebarSummary(pos),
        ],
      ),
      bottomNavigationBar: isSmallScreen ? _buildMobileBottomBar(pos) : null,
    );
  }

  // --- LOGIC: WORLDLINE POS PAYMENT ---
  void _handlePOSPayment(
      PosProvider pos, String actionId, String method) async {
    if (!_validateForm(pos)) return;

    String tempUrn = "TXN_${DateTime.now().millisecondsSinceEpoch}";
    String currentCounterTid = "3304975A";
    _showPaymentWaitingDialog(pos);

    try {
      await ApiService.initiatePosPayment(
          pos.totalAmount, tempUrn, currentCounterTid, actionId);

      _statusTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
        final statusResponse =
            await ApiService.checkPosStatus(tempUrn, currentCounterTid);

        if (statusResponse != null) {
          String status =
              statusResponse['status']?.toString().toUpperCase() ?? '';

          if (status == 'SUCCESS') {
            timer.cancel();
            if (Navigator.canPop(context)) Navigator.pop(context);

            // 🟢 2. Pass the method here
            String? error =
                await pos.checkoutAndGenerateCode(payMethod: method);
            if (error != null) _showSnack(error);
          } else if (status == 'EXPIRED' || status == 'FAILED') {
            timer.cancel();
            if (Navigator.canPop(context)) Navigator.pop(context);
            _showSnack("Payment Failed or Cancelled on Machine.");
          }
        }
      });
    } catch (e) {
      if (Navigator.canPop(context)) Navigator.pop(context);
      _showSnack("Error communicating with POS Server: $e");
    }
  }

  // 🟢 3. Update Manual Payment to send "CASH"
  void _handleManualPayment(PosProvider pos) async {
    if (!_validateForm(pos)) return;

    String? error = await pos.checkoutAndGenerateCode(payMethod: "CASH");
    if (error != null) {
      _showSnack(error);
    }
  }

  bool _validateForm(PosProvider pos) {
    if (pos.totalAmount == 0) {
      _showSnack("Please select at least one activity.");
      return false;
    }
    if (pos.primaryName.isEmpty || pos.primaryMobile.isEmpty) {
      _showSnack("Please complete Guardian details.");
      return false;
    }
    return true;
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: Colors.redAccent,
        content: Text(msg, style: const TextStyle(fontSize: 16))));
  }

  // --- WAITING DIALOG ---
  void _showPaymentWaitingDialog(PosProvider pos) {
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
                      color: AppColors.textDark),
                  textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Text("₹${pos.totalAmount}",
                  style: const TextStyle(
                      fontSize: 26,
                      color: AppColors.success,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 15),
              const Text("Ask customer to tap/insert card.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textGrey, fontSize: 14)),
              const SizedBox(height: 25),
              TextButton(
                onPressed: () async {
                  _statusTimer?.cancel();
                  if (Navigator.canPop(ctx)) Navigator.pop(ctx);
                  _showSnack("Transaction Cancelled.");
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

  // --- ACTION BUTTONS UI ---
  Widget _buildActionButtons(PosProvider pos) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 55,
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              elevation: pos.isLoading ? 0 : 5,
              shadowColor: AppColors.primary.withOpacity(0.5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            // 🟢 Pass "CARD"
            onPressed: pos.isLoading
                ? null
                : () => _handlePOSPayment(pos, "1", "CARD"),
            icon: const Icon(Icons.credit_card_rounded,
                size: 22, color: Colors.white),
            label: const Flexible(
                child: Text("PAY VIA CARD",
                    style: TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w900))),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 55,
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              elevation: pos.isLoading ? 0 : 5,
              shadowColor: AppColors.success.withOpacity(0.5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            // 🟢 Pass "UPI"
            onPressed: pos.isLoading
                ? null
                : () => _handlePOSPayment(pos, "133", "UPI"),
            icon: const Icon(Icons.qr_code_scanner_rounded,
                size: 22, color: Colors.white),
            label: const Flexible(
                child: Text("PAY VIA UPI",
                    style: TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w900))),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 55,
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary, width: 2),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            // 🟢 Calls Manual Payment (CASH)
            onPressed: pos.isLoading ? null : () => _handleManualPayment(pos),
            icon: const Icon(Icons.money_rounded, color: AppColors.primary),
            label: const Flexible(
                child: Text("MANUAL CASH",
                    style: TextStyle(
                        fontSize: 15,
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold))),
          ),
        ),
      ],
    );
  }

  Widget _buildResponsiveRow(bool isSmallScreen, List<Widget> children) {
    if (isSmallScreen) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children:
              children.expand((w) => [w, const SizedBox(height: 15)]).toList()
                ..removeLast());
    } else {
      return Row(
          children: children
              .map((w) => Expanded(child: w))
              .toList()
              .expand((w) => [w, const SizedBox(width: 20)])
              .toList()
            ..removeLast());
    }
  }

  Widget _buildSectionTitle(String title, IconData icon, bool isSmallScreen) {
    return Padding(
      padding: EdgeInsets.only(bottom: isSmallScreen ? 15 : 25),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              padding: EdgeInsets.all(isSmallScreen ? 8 : 10),
              decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon,
                  color: AppColors.primary, size: isSmallScreen ? 20 : 24)),
          const SizedBox(width: 12),
          Text(title,
              style: TextStyle(
                  fontSize: isSmallScreen ? 18 : 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                  letterSpacing: 0.5)),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
      {required String title,
      required String value,
      required IconData icon,
      required VoidCallback onTap,
      required bool isSmallScreen}) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 15 : 25,
              vertical: isSmallScreen ? 15 : 20),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200, width: 1.5),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.01),
                    blurRadius: 10,
                    offset: const Offset(0, 4))
              ]),
          child: Row(
            children: [
              Container(
                  padding: EdgeInsets.all(isSmallScreen ? 10 : 12),
                  decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle),
                  child: Icon(icon,
                      color: AppColors.primary, size: isSmallScreen ? 24 : 28)),
              const SizedBox(width: 15),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: isSmallScreen ? 12 : 14,
                            color: AppColors.textGrey,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(value,
                        style: TextStyle(
                            fontSize: isSmallScreen ? 16 : 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textDark))
                  ]))
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernTextField(
      {required String label,
      required IconData icon,
      required Function(String) onChanged,
      bool isPhone = false}) {
    return TextFormField(
      onChanged: onChanged,
      keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
      decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
              color: AppColors.textGrey, fontWeight: FontWeight.w500),
          prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 2))),
    );
  }

  Widget _buildActivityCard(PosProvider pos, int index, dynamic act,
      bool hasSelected, bool isSmallScreen) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.all(isSmallScreen ? 15 : 25),
      decoration: BoxDecoration(
          color: hasSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: hasSelected ? AppColors.primary : Colors.grey.shade200,
              width: 2),
          boxShadow: [
            if (hasSelected)
              BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 5))
          ]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Icon(
                      hasSelected
                          ? Icons.check_circle_rounded
                          : Icons.local_activity_outlined,
                      key: ValueKey(hasSelected),
                      color: hasSelected ? Colors.white : AppColors.primary,
                      size: isSmallScreen ? 28 : 36)),
              if (isSmallScreen)
                _buildQuantityControls(
                    pos, index, act, hasSelected, isSmallScreen)
            ],
          ),
          SizedBox(height: isSmallScreen ? 10 : 15),
          Text(act.name,
              textAlign: isSmallScreen ? TextAlign.left : TextAlign.center,
              style: TextStyle(
                  fontSize: isSmallScreen ? 16 : 18,
                  fontWeight: FontWeight.w900,
                  color: hasSelected ? Colors.white : AppColors.textDark,
                  height: 1.2)),
          const SizedBox(height: 5),
          Align(
            alignment: isSmallScreen ? Alignment.centerLeft : Alignment.center,
            child: Text("₹${act.price}",
                style: TextStyle(
                    fontSize: isSmallScreen ? 14 : 16,
                    fontWeight: FontWeight.w600,
                    color: hasSelected ? Colors.white70 : AppColors.textGrey)),
          ),
          if (!isSmallScreen) ...[
            const SizedBox(height: 20),
            _buildQuantityControls(pos, index, act, hasSelected, isSmallScreen)
          ]
        ],
      ),
    );
  }

  Widget _buildQuantityControls(PosProvider pos, int index, dynamic act,
      bool hasSelected, bool isSmallScreen) {
    return Container(
      height: isSmallScreen ? 35 : 45,
      decoration: BoxDecoration(
          color: hasSelected
              ? Colors.white.withOpacity(0.2)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(25)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
              icon: Icon(Icons.remove,
                  color: hasSelected ? Colors.white : AppColors.textDark,
                  size: isSmallScreen ? 16 : 20),
              onPressed: () => pos.decrementActivity(index),
              splashRadius: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 35)),
          Text("${act.quantity}",
              style: TextStyle(
                  fontSize: isSmallScreen ? 16 : 18,
                  fontWeight: FontWeight.bold,
                  color: hasSelected ? Colors.white : AppColors.textDark)),
          IconButton(
              icon: Icon(Icons.add,
                  color: hasSelected ? Colors.white : AppColors.textDark,
                  size: isSmallScreen ? 16 : 20),
              onPressed: () => pos.incrementActivity(index),
              splashRadius: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 35)),
        ],
      ),
    );
  }

  Widget _buildSidebarSummary(PosProvider pos) {
    return Container(
      width: 350,
      decoration: BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(-5, 0))
      ]),
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Order Summary",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(14)),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Group Size",
                      style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textGrey,
                          fontWeight: FontWeight.w600)),
                  Text("${pos.paxCount} Pax",
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary))
                ]),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: pos.activities.where((a) => a.quantity > 0).map((act) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                            child: Text("${act.name} (x${act.quantity})",
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark))),
                        const SizedBox(width: 10),
                        Text("₹${act.price * act.quantity}",
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textDark))
                      ]),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 30, thickness: 1.5, color: Color(0xFFE2E8F0)),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text("Total Payable",
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textGrey)),
            Text("₹${pos.totalAmount}",
                style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary))
          ]),
          const SizedBox(height: 20),
          _buildActionButtons(pos),
        ],
      ),
    );
  }

  Widget _buildMobileBottomBar(PosProvider pos) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, -5))
      ]),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Total Payable",
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textGrey)),
                Text("₹${pos.totalAmount}",
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary))
              ],
            ),
            const SizedBox(height: 15),
            _buildActionButtons(pos),
          ],
        ),
      ),
    );
  }

  void _selectDate(BuildContext context, PosProvider pos) async {
    DateTime? picked = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime.now(),
        lastDate: DateTime(2030),
        builder: (context, child) => Theme(
            data: Theme.of(context).copyWith(
                colorScheme:
                    const ColorScheme.light(primary: AppColors.primary)),
            child: child!));
    if (picked != null) {
      setState(() => pos.bookingDate = DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  Widget _buildShimmerActivities(bool isSmallScreen, Size size) {
    return Wrap(
        spacing: isSmallScreen ? 15 : 20,
        runSpacing: isSmallScreen ? 15 : 20,
        children: List.generate(
            4,
            (index) => SizedBox(
                width: isSmallScreen ? double.infinity : 220,
                child: Shimmer.fromColors(
                    baseColor: Colors.grey.shade300,
                    highlightColor: Colors.grey.shade100,
                    child: Container(
                        height: isSmallScreen ? 100 : 200,
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20)))))));
  }

  void _showPaxSelector(
      BuildContext context, PosProvider pos, bool isSmallScreen) {
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Text("Select Group Size",
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                  textAlign: TextAlign.center),
              contentPadding: const EdgeInsets.all(20),
              content: SizedBox(
                width: isSmallScreen ? double.maxFinite : 350,
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: List.generate(20, (index) {
                    int count = index + 1;
                    bool isSelected = pos.paxCount == count;
                    return InkWell(
                      onTap: () {
                        setState(() => pos.paxCount = count);
                        Navigator.pop(ctx);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: isSmallScreen ? 45 : 55,
                          height: isSmallScreen ? 45 : 55,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : Colors.grey.shade200),
                              boxShadow: [
                                if (isSelected)
                                  BoxShadow(
                                      color: AppColors.primary.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4))
                              ]),
                          child: Text("$count",
                              style: TextStyle(
                                  fontSize: isSmallScreen ? 18 : 20,
                                  fontWeight: FontWeight.w900,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textDark))),
                    );
                  }),
                ),
              ),
            ));
  }

  Widget _buildSuccessScreen(
      BuildContext context, PosProvider pos, bool isSmallScreen) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                  padding: EdgeInsets.all(isSmallScreen ? 20 : 30),
                  decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.1),
                      shape: BoxShape.circle),
                  child: Icon(Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: isSmallScreen ? 80 : 100)),
              SizedBox(height: isSmallScreen ? 20 : 30),
              Text("Booking Successful!",
                  style: TextStyle(
                      fontSize: isSmallScreen ? 28 : 40,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark)),
              SizedBox(height: isSmallScreen ? 10 : 15),
              Text(
                  "Please direct the customer to the tablet station\nand provide them with this booking code:",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: isSmallScreen ? 14 : 18,
                      color: AppColors.textGrey,
                      height: 1.5)),
              SizedBox(height: isSmallScreen ? 25 : 40),
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 30 : 60,
                    vertical: isSmallScreen ? 15 : 25),
                decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.primary.withOpacity(0.3), width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.primary.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 10))
                    ]),
                child: Text(
                  pos.generatedBookingRef!,
                  style: TextStyle(
                      fontSize: isSmallScreen ? 48 : 70,
                      fontWeight: FontWeight.w900,
                      letterSpacing: isSmallScreen ? 8 : 15,
                      color: AppColors.primary),
                ),
              ),
              SizedBox(height: isSmallScreen ? 40 : 60),
              SizedBox(
                height: isSmallScreen ? 55 : 65,
                width: isSmallScreen ? double.infinity : 300,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.textDark,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      elevation: 10,
                      shadowColor: Colors.black26),
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                  onPressed: () => pos.reset(),
                  label: Text("Start New Booking",
                      style: TextStyle(
                          fontSize: isSmallScreen ? 16 : 20,
                          color: Colors.white,
                          fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
