import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../providers/kiosk_provider.dart';
import 'kiosk_form_screen.dart';

class KioskLoginScreen extends StatefulWidget {
  const KioskLoginScreen({super.key});

  @override
  State<KioskLoginScreen> createState() => _KioskLoginScreenState();
}

class _KioskLoginScreenState extends State<KioskLoginScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _codeCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _isHovered = false;
  late AnimationController _breathingController;

  @override
  void initState() {
    super.initState();
    // Creates a smooth, continuous breathing animation for the logo & cursor
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(
          seconds: 1), // Sped up slightly for a better cursor blink
    )..repeat(reverse: true);

    // 🟢 Listen to focus changes to instantly update UI when tapped!
    _focusNode.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _focusNode.dispose();
    _breathingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kiosk = Provider.of<KioskProvider>(context);
    final size = MediaQuery.of(context).size;
    final bool isLargeScreen = size.width > 900;
    // 🟢 Added a strict mobile check for the PIN boxes
    final bool isMobile = size.width < 500;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // --- MAIN SPLIT LAYOUT ---
          Positioned.fill(
            child: Row(
              children: [
                // Left Side (Hero) - Only on Tablets/Desktops
                if (isLargeScreen) _buildHeroSection(),

                // Right Side (Login) - Passes isMobile for responsive scaling
                _buildLoginSection(context, kiosk, isMobile),
              ],
            ),
          ),

          // --- MODERN FLOATING BACK BUTTON ---
          _buildFloatingBackButton(context, isLargeScreen),
        ],
      ),
    );
  }

  // ==========================================
  // HELPER 1: HERO SECTION
  // ==========================================
  Widget _buildHeroSection() {
    return Expanded(
      flex: 5,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary, Color(0xFF1E3A8A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.only(
            bottomRight: Radius.circular(80),
            topRight: Radius.circular(80),
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -100,
              left: -50,
              child: CircleAvatar(
                  radius: 150, backgroundColor: Colors.white.withOpacity(0.05)),
            ),
            Positioned(
              bottom: -50,
              right: -50,
              child: CircleAvatar(
                  radius: 200, backgroundColor: Colors.white.withOpacity(0.05)),
            ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _breathingController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: 1.0 + (_breathingController.value * 0.05),
                        child: Container(
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 30,
                                  spreadRadius: 10)
                            ],
                          ),
                          child: const Icon(Icons.park_rounded,
                              size: 100, color: Colors.white),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 40),
                  const Text("Adventure Park",
                      style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 2)),
                  const SizedBox(height: 15),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(30)),
                    child: const Text("Digital Waiver Registration",
                        style: TextStyle(
                            fontSize: 18,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // HELPER 2: LOGIN SECTION (RESPONSIVE)
  // ==========================================
  Widget _buildLoginSection(
      BuildContext context, KioskProvider kiosk, bool isMobile) {
    return Expanded(
      flex: 6,
      child: Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            // 🟢 Shrink outer padding on mobile
            padding: EdgeInsets.all(isMobile ? 15.0 : 24.0),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutBack,
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, 80 * (1 - value)),
                  child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                );
              },
              child: Container(
                // 🟢 Let width expand fully on mobile, cap it at 480 on desktop
                width: isMobile ? double.infinity : 480,
                // 🟢 Shrink inner padding on mobile
                padding: EdgeInsets.all(isMobile ? 25 : 50),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(isMobile ? 20 : 30),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 40,
                        offset: const Offset(0, 20))
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.all(isMobile ? 15 : 20),
                      decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.08),
                          shape: BoxShape.circle),
                      child: Icon(Icons.qr_code_scanner_rounded,
                          size: isMobile ? 40 : 60, color: AppColors.primary),
                    ),
                    SizedBox(height: isMobile ? 20 : 30),
                    Text("Welcome Guest!",
                        style: TextStyle(
                            fontSize: isMobile ? 26 : 32, // 🟢 Responsive Font
                            fontWeight: FontWeight.w900,
                            color: AppColors.textDark,
                            letterSpacing: 0.5)),
                    const SizedBox(height: 10),
                    Text(
                      "Please enter the 6-character Booking Code provided by the cashier.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: isMobile ? 14 : 16,
                          color: AppColors.textGrey,
                          height: 1.5,
                          fontWeight: FontWeight.w500),
                    ),
                    SizedBox(height: isMobile ? 30 : 45),

                    // Custom PIN Input (Pass isMobile down)
                    _buildCustomPinInput(context, isMobile),

                    SizedBox(height: isMobile ? 15 : 25),

                    // Error Message
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: kiosk.errorMessage != null ? 1.0 : 0.0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 15, vertical: 10),
                        decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: Colors.red, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              // 🟢 Prevent text overflow if error is long
                              child: Text(kiosk.errorMessage ?? "",
                                  style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: isMobile ? 15 : 25),

                    // Submit Button
                    MouseRegion(
                      onEnter: (_) => setState(() => _isHovered = true),
                      onExit: (_) => setState(() => _isHovered = false),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: double.infinity,
                        height:
                            isMobile ? 55 : 65, // 🟢 Slightly shorter on mobile
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(
                                  _isHovered || _codeCtrl.text.length == 6
                                      ? 0.3
                                      : 0.1),
                              blurRadius: _isHovered ? 20 : 10,
                              offset: const Offset(0, 8),
                            )
                          ],
                        ),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: kiosk.isLoading
                              ? null
                              : () => _handleSubmit(context, kiosk),
                          child: kiosk.isLoading
                              ? const SizedBox(
                                  height: 25,
                                  width: 25,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 3))
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text("START REGISTRATION",
                                        style: TextStyle(
                                            fontSize: isMobile ? 16 : 18,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1)),
                                    const SizedBox(width: 10),
                                    const Icon(Icons.arrow_forward_rounded,
                                        color: Colors.white),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // HELPER 3: PIN INPUT (RESPONSIVE)
  // ==========================================
  Widget _buildCustomPinInput(BuildContext context, bool isMobile) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).requestFocus(_focusNode);
      },
      child: Container(
        // 🟢 Shrink container padding on mobile to fit the boxes
        padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 5 : 10, vertical: isMobile ? 10 : 15),
        decoration: BoxDecoration(
            color: _focusNode.hasFocus
                ? AppColors.primary.withOpacity(0.03)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(isMobile ? 15 : 20),
            border: Border.all(
              color: _focusNode.hasFocus
                  ? AppColors.primary.withOpacity(0.1)
                  : Colors.transparent,
            )),
        child: SizedBox(
          height: isMobile ? 60 : 80, // 🟢 Adjust height for smaller boxes
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  String text = _codeCtrl.text;
                  bool isFocused = text.length == index && _focusNode.hasFocus;
                  bool hasData = text.length > index;

                  return AnimatedBuilder(
                      animation: _breathingController,
                      builder: (context, child) {
                        double pulse =
                            isFocused ? (_breathingController.value * 4) : 0.0;

                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          // 🟢 DYNAMIC SIZING: Shrink boxes drastically on small phones so they don't overflow
                          width: isMobile ? 40 : 55,
                          height: isMobile ? 60 : 80,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: hasData
                                  ? AppColors.primary.withOpacity(0.05)
                                  : (isFocused
                                      ? Colors.white
                                      : const Color(0xFFF1F5F9)),
                              borderRadius:
                                  BorderRadius.circular(isMobile ? 10 : 16),
                              border: Border.all(
                                color: isFocused
                                    ? AppColors.primary
                                    : (hasData
                                        ? AppColors.primary.withOpacity(0.3)
                                        : Colors.transparent),
                                width: isFocused ? 2.5 : 2,
                              ),
                              boxShadow: [
                                if (isFocused)
                                  BoxShadow(
                                      color: AppColors.primary.withOpacity(0.2 +
                                          (_breathingController.value * 0.2)),
                                      blurRadius: 10 + pulse,
                                      spreadRadius: 2 + (pulse / 2))
                              ]),
                          child: isFocused && !hasData
                              ? Container(
                                  // FAKE BLINKING CURSOR
                                  height: isMobile ? 25 : 35,
                                  width: 2.5,
                                  color: AppColors.primary.withOpacity(
                                      _breathingController.value > 0.5
                                          ? 1.0
                                          : 0.0),
                                )
                              : Text(
                                  hasData ? text[index].toUpperCase() : "",
                                  style: TextStyle(
                                      // 🟢 Responsive text inside box
                                      fontSize: isMobile ? 22 : 28,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textDark),
                                ),
                        );
                      });
                }),
              ),
              Opacity(
                opacity: 0.0,
                child: TextField(
                  controller: _codeCtrl,
                  focusNode: _focusNode,
                  keyboardType: TextInputType.visiblePassword,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 6,
                  autofocus: true,
                  cursorColor: Colors.transparent,
                  style: const TextStyle(color: Colors.transparent),
                  decoration: const InputDecoration(
                      border: InputBorder.none, counterText: ""),
                  onChanged: (val) {
                    setState(() {});
                    if (val.length == 6) FocusScope.of(context).unfocus();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // HELPER 4: FLOATING BACK BUTTON
  // ==========================================
  Widget _buildFloatingBackButton(BuildContext context, bool isLargeScreen) {
    // 🟢 Push the button down slightly on mobile to avoid the status bar/notch
    final size = MediaQuery.of(context).size;
    final bool isMobile = size.width < 500;

    return Positioned(
      top: isMobile ? 50 : 40,
      left: isMobile ? 20 : 40,
      child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 500),
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.scale(
              scale: value,
              child: Material(
                color: isLargeScreen
                    ? Colors.white.withOpacity(0.2)
                    : Colors.white,
                shape: const CircleBorder(),
                elevation: isLargeScreen ? 0 : 5,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  customBorder: const CircleBorder(),
                  child: Container(
                    padding: EdgeInsets.all(isMobile ? 12 : 15),
                    child: Icon(Icons.arrow_back_rounded,
                        color:
                            isLargeScreen ? Colors.white : AppColors.textDark,
                        size: isMobile ? 22 : 26),
                  ),
                ),
              ),
            );
          }),
    );
  }

  // ==========================================
  // LOGIC: HANDLE SUBMIT
  // ==========================================
  Future<void> _handleSubmit(BuildContext context, KioskProvider kiosk) async {
    if (_codeCtrl.text.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Please enter a 6-character code"),
          backgroundColor: Colors.orange));
      return;
    }

    FocusScope.of(context).unfocus();

    // Convert to uppercase before sending to API
    bool success = await kiosk.verifyCode(_codeCtrl.text.trim().toUpperCase());
    if (success) {
      _codeCtrl.clear();
      if (mounted) {
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const KioskFormScreen()));
      }
    }
  }
}
