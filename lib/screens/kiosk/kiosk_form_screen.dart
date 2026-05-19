import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:signature/signature.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_colors.dart';
import '../../providers/kiosk_provider.dart';
import '../../models/visitor_model.dart';
import 'webcam_dialog.dart';

class KioskFormScreen extends StatefulWidget {
  const KioskFormScreen({super.key});
  @override
  State<KioskFormScreen> createState() => _KioskFormScreenState();
}

class _KioskFormScreenState extends State<KioskFormScreen> {
  final TextEditingController _dobCtrl = TextEditingController();
  final TextEditingController _mobileCtrl = TextEditingController();
  final SignatureController _signCtrl =
      SignatureController(penStrokeWidth: 3, penColor: AppColors.textDark);

  void _calculateAge(DateTime picked) {
    final kiosk = Provider.of<KioskProvider>(context, listen: false);
    Visitor currentVisitor = kiosk.visitors[kiosk.currentFormIndex];

    _dobCtrl.text = DateFormat('dd/MM/yyyy').format(picked);
    currentVisitor.dob = _dobCtrl.text;

    DateTime today = DateTime.now();
    int age = today.year - picked.year;
    if (today.month < picked.month ||
        (today.month == picked.month && today.day < picked.day)) age--;

    currentVisitor.isMinor = age < 18;

    // Auto-fill Mobile Number for Minors
    if (currentVisitor.isMinor && kiosk.currentFormIndex > 0) {
      String guardianMobile = kiosk.visitors[0].mobileNo.isNotEmpty
          ? kiosk.visitors[0].mobileNo
          : kiosk.primaryContactMobile;

      _mobileCtrl.text = guardianMobile;
      currentVisitor.mobileNo = guardianMobile;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final kiosk = Provider.of<KioskProvider>(context);
    final size = MediaQuery.of(context).size;
    // 🟢 Standardized responsive breakpoint
    final bool isSmallScreen = size.width < 700;

    // --- SUCCESS SCREEN ---
    if (kiosk.currentFormIndex == -1) {
      return _buildSuccessScreen(kiosk, isSmallScreen);
    }

    Visitor currentVisitor = kiosk.visitors[kiosk.currentFormIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Soft slate background
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 10 : 12,
                  vertical: isSmallScreen ? 4 : 6),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20)),
              child: Text("${kiosk.currentFormIndex + 1} / ${kiosk.totalPax}",
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: isSmallScreen ? 14 : 16)),
            ),
            SizedBox(width: isSmallScreen ? 10 : 15),
            Text(
                isSmallScreen
                    ? "Registration" // 🟢 Shorter title on mobile to prevent overflow
                    : "Participant Registration",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: isSmallScreen ? 18 : 20,
                    letterSpacing: 0.5)),
          ],
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false, // Locked in flow
      ),
      body: Center(
        child: SizedBox(
          width: 900, // Max width constraint for Tablets/Desktops
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                          begin: const Offset(0.0, 0.05), end: Offset.zero)
                      .animate(animation),
                  child: child,
                ),
              );
            },
            child: SingleChildScrollView(
              key: ValueKey(kiosk.currentFormIndex),
              // 🟢 Dynamic padding based on screen size
              padding: EdgeInsets.all(isSmallScreen ? 15 : 40),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- ERROR BANNER ---
                  if (kiosk.errorMessage != null)
                    _buildErrorBanner(kiosk.errorMessage!, isSmallScreen),

                  // --- SECTION 1: PERSONAL DETAILS ---
                  _buildSectionCard(
                    title: "Personal Information",
                    icon: Icons.badge_rounded,
                    isSmallScreen: isSmallScreen,
                    child: Column(
                      children: [
                        _buildResponsiveRow(isSmallScreen, [
                          _buildModernInput(
                              label: "Full Name",
                              icon: Icons.person_outline,
                              isSmallScreen: isSmallScreen,
                              onChanged: (val) => currentVisitor.name = val),
                          DropdownButtonFormField<String>(
                            decoration: _inputDecoration(
                                "Gender", Icons.wc_outlined, isSmallScreen),
                            value: currentVisitor.gender,
                            items: ['Male', 'Female', 'Other']
                                .map((e) =>
                                    DropdownMenuItem(value: e, child: Text(e)))
                                .toList(),
                            onChanged: (val) => currentVisitor.gender = val!,
                          ),
                        ]),
                        SizedBox(height: isSmallScreen ? 15 : 20),
                        _buildResponsiveRow(isSmallScreen, [
                          TextFormField(
                            controller: _dobCtrl,
                            readOnly: true,
                            decoration: _inputDecoration("Date of Birth",
                                Icons.calendar_month_outlined, isSmallScreen),
                            onTap: () async {
                              DateTime? picked = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime(2000),
                                  firstDate: DateTime(1950),
                                  lastDate: DateTime.now());
                              if (picked != null) _calculateAge(picked);
                            },
                          ),
                          _buildModernInput(
                              label: "Weight (KG)",
                              icon: Icons.monitor_weight_outlined,
                              isNum: true,
                              isSmallScreen: isSmallScreen,
                              onChanged: (val) => currentVisitor.weight = val),
                        ]),
                        SizedBox(height: isSmallScreen ? 15 : 20),
                        // Nationality Dropdown
                        _buildResponsiveRow(isSmallScreen, [
                          _buildModernInput(
                              label: "Blood Group",
                              icon: Icons.bloodtype_outlined,
                              isSmallScreen: isSmallScreen,
                              onChanged: (val) =>
                                  currentVisitor.bloodGroup = val),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DropdownButtonFormField<String>(
                                decoration: _inputDecoration(
                                    "Nationality", Icons.public, isSmallScreen),
                                value: currentVisitor.nationality == 'Indian'
                                    ? 'Indian'
                                    : 'Other',
                                items: ['Indian', 'Other']
                                    .map((e) => DropdownMenuItem(
                                        value: e, child: Text(e)))
                                    .toList(),
                                onChanged: (val) {
                                  setState(() {
                                    if (val == 'Indian') {
                                      currentVisitor.nationality = 'Indian';
                                    } else {
                                      currentVisitor.nationality = '';
                                    }
                                  });
                                },
                              ),
                              if (currentVisitor.nationality != 'Indian') ...[
                                const SizedBox(height: 15),
                                TextFormField(
                                  initialValue: currentVisitor.nationality,
                                  decoration: _inputDecoration(
                                      "Specify Nationality",
                                      Icons.flag,
                                      isSmallScreen),
                                  onChanged: (val) =>
                                      currentVisitor.nationality = val,
                                ),
                              ]
                            ],
                          ),
                        ]),
                        SizedBox(height: isSmallScreen ? 15 : 20),
                        // 🟢 RELATION DROPDOWN RESTORED HERE
                        _buildResponsiveRow(isSmallScreen, [
                          TextFormField(
                            controller: _mobileCtrl,
                            decoration: _inputDecoration("Contact Number",
                                Icons.phone_outlined, isSmallScreen),
                            keyboardType: TextInputType.phone,
                            readOnly: currentVisitor.isMinor &&
                                kiosk.currentFormIndex > 0,
                            onChanged: (val) => currentVisitor.mobileNo = val,
                          ),
                          DropdownButtonFormField<String>(
                            value: currentVisitor.relation.isEmpty
                                ? 'Self'
                                : currentVisitor.relation,
                            decoration: _inputDecoration("Relation to Guardian",
                                Icons.family_restroom_rounded, isSmallScreen),
                            items: [
                              "Self",
                              "Father",
                              "Mother",
                              "Sibling",
                              "Spouse",
                              "Friend",
                              "Son",
                              "Daughter",
                              "Relative"
                            ]
                                .map((e) =>
                                    DropdownMenuItem(value: e, child: Text(e)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => currentVisitor.relation = val);
                              }
                            },
                          ),
                        ]),
                      ],
                    ),
                  ),

                  // --- MINOR WARNING ---
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    child: currentVisitor.isMinor
                        ? Container(
                            margin: const EdgeInsets.only(top: 15),
                            padding: EdgeInsets.all(isSmallScreen ? 15 : 20),
                            decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: Colors.orange.shade200, width: 2)),
                            child: Row(
                              children: [
                                Container(
                                    padding:
                                        EdgeInsets.all(isSmallScreen ? 8 : 10),
                                    decoration: BoxDecoration(
                                        color: Colors.orange.shade100,
                                        shape: BoxShape.circle),
                                    child: Icon(Icons.warning_amber_rounded,
                                        color: Colors.orange.shade800,
                                        size: isSmallScreen ? 20 : 24)),
                                const SizedBox(width: 15),
                                Expanded(
                                    child: Text(
                                        "Minor Detected. The signature below must be provided by the Guardian: ${kiosk.primaryContactName}",
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.orange.shade900,
                                            fontSize:
                                                isSmallScreen ? 13 : 16))),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),

                  SizedBox(height: isSmallScreen ? 20 : 30),

                  // --- SECTION 2: VERIFICATION ---
                  _buildSectionCard(
                    title: "Identity Verification",
                    icon: Icons.verified_user_rounded,
                    isSmallScreen: isSmallScreen,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- PHOTO CAPTURE ---
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final XFile? capturedImage =
                                      await showDialog<XFile>(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (BuildContext context) =>
                                        const WebcamDialog(),
                                  );
                                  if (capturedImage != null) {
                                    setState(() => currentVisitor.photoFile =
                                        capturedImage);
                                  }
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                      vertical: isSmallScreen ? 15 : 25),
                                  decoration: BoxDecoration(
                                      color: currentVisitor.photoFile == null
                                          ? const Color(0xFFF8FAFC)
                                          : AppColors.success.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color:
                                              currentVisitor.photoFile == null
                                                  ? Colors.grey.shade300
                                                  : AppColors.success,
                                          width: 2)),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                          currentVisitor.photoFile == null
                                              ? Icons.camera_alt_rounded
                                              : Icons.check_circle_rounded,
                                          color:
                                              currentVisitor.photoFile == null
                                                  ? AppColors.primary
                                                  : AppColors.success,
                                          size: isSmallScreen ? 24 : 32),
                                      SizedBox(width: isSmallScreen ? 10 : 15),
                                      // 🟢 Flexible text to prevent overflow on very small screens
                                      Flexible(
                                        child: Text(
                                            currentVisitor.photoFile == null
                                                ? "Tap to Capture Photo"
                                                : "Photo Captured!",
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize:
                                                    isSmallScreen ? 15 : 18,
                                                fontWeight: FontWeight.bold,
                                                color:
                                                    currentVisitor.photoFile ==
                                                            null
                                                        ? AppColors.textDark
                                                        : AppColors.success)),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (currentVisitor.photoFile != null) ...[
                              SizedBox(width: isSmallScreen ? 15 : 20),
                              FutureBuilder<Uint8List>(
                                  future:
                                      currentVisitor.photoFile!.readAsBytes(),
                                  builder: (context, snapshot) {
                                    if (snapshot.hasData) {
                                      return Container(
                                        width: isSmallScreen ? 60 : 80,
                                        height: isSmallScreen ? 60 : 80,
                                        decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                                color: AppColors.success,
                                                width: 3),
                                            image: DecorationImage(
                                                image:
                                                    MemoryImage(snapshot.data!),
                                                fit: BoxFit.cover)),
                                      );
                                    }
                                    return SizedBox(
                                        width: isSmallScreen ? 60 : 80,
                                        height: isSmallScreen ? 60 : 80,
                                        child: const Center(
                                            child:
                                                CircularProgressIndicator()));
                                  })
                            ]
                          ],
                        ),

                        SizedBox(height: isSmallScreen ? 25 : 35),

                        // --- SIGNATURE PAD ---
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                currentVisitor.isMinor
                                    ? "Minor Detected. Guardian (${kiosk.primaryContactName}) please sign:"
                                    : "Please sign inside the box:",
                                style: TextStyle(
                                    fontSize: isSmallScreen ? 14 : 16,
                                    color: AppColors.textGrey,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            TextButton.icon(
                                onPressed: () => _signCtrl.clear(),
                                icon: Icon(Icons.refresh_rounded,
                                    color: Colors.redAccent,
                                    size: isSmallScreen ? 18 : 20),
                                label: Text("Clear",
                                    style: TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: isSmallScreen ? 14 : 16,
                                        fontWeight: FontWeight.bold))),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            // 🟢 Shrink signature pad height on mobile
                            height: isSmallScreen ? 180 : 250,
                            decoration: BoxDecoration(
                                border: Border.all(
                                    color: AppColors.primary.withOpacity(0.2),
                                    width: 2),
                                color: Colors.white),
                            child: Signature(
                                controller: _signCtrl,
                                backgroundColor: Colors.transparent),
                          ),
                        ),

                        SizedBox(height: isSmallScreen ? 25 : 40),

                        // --- SUBMIT BUTTON ---
                        SizedBox(
                          width: double.infinity,
                          // 🟢 Shrink button height on mobile
                          height: isSmallScreen ? 60 : 75,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                elevation: kiosk.isLoading ? 0 : 10,
                                shadowColor: AppColors.primary.withOpacity(0.4),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20))),
                            onPressed: kiosk.isLoading
                                ? null
                                : () async {
                                    if (_signCtrl.isNotEmpty) {
                                      currentVisitor.signBytes =
                                          await _signCtrl.toPngBytes();
                                    }
                                    bool success =
                                        await kiosk.submitCurrentVisitor();
                                    if (success) {
                                      _signCtrl.clear();
                                      _dobCtrl.clear();
                                      _mobileCtrl.clear();
                                    }
                                  },
                            child: kiosk.isLoading
                                ? const CircularProgressIndicator(
                                    color: Colors.white)
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                          kiosk.currentFormIndex ==
                                                  kiosk.totalPax - 1
                                              ? (isSmallScreen
                                                  ? "FINISH"
                                                  : "COMPLETE REGISTRATION")
                                              : (isSmallScreen
                                                  ? "NEXT"
                                                  : "SAVE & NEXT PARTICIPANT"),
                                          style: TextStyle(
                                              fontSize: isSmallScreen ? 16 : 20,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 1)),
                                      SizedBox(width: isSmallScreen ? 10 : 15),
                                      Icon(
                                          kiosk.currentFormIndex ==
                                                  kiosk.totalPax - 1
                                              ? Icons.check_circle_rounded
                                              : Icons.arrow_forward_rounded,
                                          color: Colors.white,
                                          size: isSmallScreen ? 24 : 28)
                                    ],
                                  ),
                          ),
                        )
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- RESPONSIVE LAYOUT HELPER ---
  Widget _buildResponsiveRow(bool isSmallScreen, List<Widget> children) {
    if (isSmallScreen) {
      return Column(
          children:
              children.expand((w) => [w, const SizedBox(height: 15)]).toList()
                ..removeLast());
    } else {
      return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children
              .map((w) => Expanded(child: w))
              .toList()
              .expand((w) => [w, const SizedBox(width: 20)])
              .toList()
            ..removeLast());
    }
  }

  // --- MODERN UI BUILDERS ---
  Widget _buildSectionCard(
      {required String title,
      required IconData icon,
      required Widget child,
      required bool isSmallScreen}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      // 🟢 Shrink padding on mobile
      padding: EdgeInsets.all(isSmallScreen ? 20 : 35),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 20,
                offset: const Offset(0, 10))
          ],
          border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                  padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                  decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon,
                      color: AppColors.primary, size: isSmallScreen ? 20 : 26)),
              SizedBox(width: isSmallScreen ? 10 : 15),
              Text(title,
                  style: TextStyle(
                      fontSize: isSmallScreen ? 18 : 24,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark)),
            ],
          ),
          Padding(
              padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 15 : 25),
              child: const Divider(thickness: 1.5, color: Color(0xFFF1F5F9))),
          child,
        ],
      ),
    );
  }

  Widget _buildModernInput(
      {required String label,
      required IconData icon,
      required Function(String) onChanged,
      bool isNum = false,
      required bool isSmallScreen}) {
    return TextFormField(
        onChanged: onChanged,
        keyboardType: isNum ? TextInputType.number : TextInputType.text,
        decoration: _inputDecoration(label, icon, isSmallScreen));
  }

  InputDecoration _inputDecoration(
      String label, IconData icon, bool isSmallScreen) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
          color: AppColors.textGrey, fontWeight: FontWeight.w600),
      prefixIcon:
          Icon(icon, color: AppColors.primary, size: isSmallScreen ? 20 : 24),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      // 🟢 Shrink input height on mobile
      contentPadding: EdgeInsets.symmetric(
          horizontal: 15, vertical: isSmallScreen ? 15 : 20),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 2)),
    );
  }

  Widget _buildErrorBanner(String msg, bool isSmallScreen) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: EdgeInsets.all(isSmallScreen ? 15 : 20),
      decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.red.shade200, width: 2)),
      child: Row(children: [
        Icon(Icons.error_outline_rounded,
            color: Colors.red, size: isSmallScreen ? 24 : 28),
        SizedBox(width: isSmallScreen ? 10 : 15),
        Expanded(
            child: Text(msg,
                style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: isSmallScreen ? 14 : 16)))
      ]),
    );
  }

  // --- SUCCESS SCREEN ---
  Widget _buildSuccessScreen(KioskProvider kiosk, bool isSmallScreen) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isSmallScreen ? 20 : 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                  padding: EdgeInsets.all(isSmallScreen ? 25 : 35),
                  decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.1),
                      shape: BoxShape.circle),
                  child: Icon(Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: isSmallScreen ? 80 : 120)),
              SizedBox(height: isSmallScreen ? 25 : 35),
              Text("All Forms Completed!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: isSmallScreen ? 28 : 40,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textDark,
                      letterSpacing: 1)),
              SizedBox(height: isSmallScreen ? 10 : 15),
              Text("You are ready for the adventure zone. Have fun!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: isSmallScreen ? 16 : 20,
                      color: AppColors.textGrey,
                      fontWeight: FontWeight.w500)),
              SizedBox(height: isSmallScreen ? 40 : 60),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.textDark,
                    padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 30 : 50,
                        vertical: isSmallScreen ? 20 : 25),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    elevation: 10),
                icon: Icon(Icons.home_rounded,
                    color: Colors.white, size: isSmallScreen ? 24 : 28),
                onPressed: () {
                  kiosk.bookingId = null;
                  Navigator.pop(context);
                },
                label: Text("Return to Home",
                    style: TextStyle(
                        fontSize: isSmallScreen ? 16 : 20,
                        color: Colors.white,
                        fontWeight: FontWeight.bold)),
              )
            ],
          ),
        ),
      ),
    );
  }
}
