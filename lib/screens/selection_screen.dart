import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../core/app_colors.dart';
import 'pos/pos_booking_screen.dart';
import 'kiosk/kiosk_login_screen.dart';
import 'pos/booking_history_screen.dart';

class SelectionScreen extends StatefulWidget {
  const SelectionScreen({super.key});

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _entryController;
  late Animation<double> _headerOpacity;
  late Animation<Offset> _headerSlide;

  @override
  void initState() {
    super.initState();
    // 🟢 Cinematic 1.5-second entry animation
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _headerOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _entryController,
          curve: const Interval(0.0, 0.4, curve: Curves.easeOut)),
    );

    // Header drops down slightly
    _headerSlide =
        Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero).animate(
      CurvedAnimation(
          parent: _entryController,
          curve: const Interval(0.0, 0.4, curve: Curves.easeOutCubic)),
    );

    _entryController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isMobile = size.width < 700;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      // 🟢 Stack removed. Directly using Center for the main content.
      body: Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(
              horizontal: 20, vertical: isMobile ? 40 : 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // --- HEADER ---
              SlideTransition(
                position: _headerSlide,
                child: FadeTransition(
                  opacity: _headerOpacity,
                  child: Column(
                    children: [
                      Text(
                        "Adventure Park Management",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: isMobile ? 32 : 42,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textDark,
                            letterSpacing: 1),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        "Select a module to continue",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: isMobile ? 16 : 20,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: isMobile ? 40 : 70),

              // --- STAGGERED CARDS ---
              Wrap(
                spacing: isMobile ? 25 : 40,
                runSpacing: isMobile ? 25 : 40,
                alignment: WrapAlignment.center,
                children: [
                  // 1. TICKET COUNTER
                  _buildAnimatedModuleCard(
                    context,
                    index: 0,
                    title: "Ticket Counter",
                    subtitle: "Create Bookings & Take Payments",
                    lottiePath: 'assets/lotties/ticket.json',
                    color: AppColors.primary,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const PosBookingScreen())),
                  ),

                  // 2. GUEST REGISTRATION
                  _buildAnimatedModuleCard(
                    context,
                    index: 1,
                    title: "Guest Sign-In",
                    subtitle: "Digital Waiver Registration",
                    lottiePath: 'assets/lotties/waiver.json',
                    color: AppColors.success,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const KioskLoginScreen())),
                  ),

                  // 3. BOOKING HISTORY
                  _buildAnimatedModuleCard(
                    context,
                    index: 2,
                    title: "Booking History",
                    subtitle: "View Records & Print Receipts",
                    lottiePath: 'assets/lotties/history.json',
                    color: Colors.orange,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BookingHistoryScreen())),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // PREMIUM STAGGERED CARD BUILDER
  // ==========================================
  Widget _buildAnimatedModuleCard(
    BuildContext context, {
    required int index,
    required String title,
    required String subtitle,
    required String lottiePath,
    required Color color,
    required VoidCallback onTap,
  }) {
    bool isHovered = false;
    bool isPressed = false;

    final double start = 0.2 + (index * 0.15);
    final double end = start + 0.4 > 1.0 ? 1.0 : start + 0.4;

    final Animation<Offset> cardSlide =
        Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(
            CurvedAnimation(
                parent: _entryController,
                curve: Interval(start, end, curve: Curves.easeOutCubic)));

    final Animation<double> cardOpacity = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(
            parent: _entryController,
            curve: Interval(start, end, curve: Curves.easeOut)));

    return StatefulBuilder(builder: (context, setState) {
      final size = MediaQuery.of(context).size;
      final bool isMobile = size.width < 700;

      return SlideTransition(
        position: cardSlide,
        child: FadeTransition(
          opacity: cardOpacity,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => isHovered = true),
            onExit: (_) => setState(() => isHovered = false),
            child: GestureDetector(
              onTapDown: (_) => setState(() => isPressed = true),
              onTapCancel: () => setState(() => isPressed = false),
              onTapUp: (_) {
                setState(() => isPressed = false);
                onTap();
              },
              child: AnimatedScale(
                scale: isPressed ? 0.96 : (isHovered ? 1.04 : 1.0),
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: isMobile ? size.width * 0.9 : 340,
                  height: isMobile ? 280 : 380,
                  padding: EdgeInsets.all(isMobile ? 25 : 35),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                        color: isHovered
                            ? color.withOpacity(0.5)
                            : Colors.transparent,
                        width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: color.withOpacity(isHovered ? 0.2 : 0.04),
                          blurRadius: isHovered ? 40 : 15,
                          spreadRadius: isHovered ? 5 : 0,
                          offset: Offset(0, isHovered ? 20 : 8))
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: isMobile ? 110 : 140,
                        width: isMobile ? 110 : 140,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                            color: isHovered
                                ? color.withOpacity(0.15)
                                : color.withOpacity(0.05),
                            shape: BoxShape.circle),
                        child: Lottie.asset(
                          lottiePath,
                          fit: BoxFit.contain,
                          // 🟢 Added errorBuilder so the app won't crash if the Lottie file isn't found
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(Icons.broken_image,
                                size: 50, color: color);
                          },
                        ),
                      ),
                      SizedBox(height: isMobile ? 25 : 35),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: isMobile ? 22 : 26,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textDark),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: isMobile ? 14 : 16,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                            height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
