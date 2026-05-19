import 'package:flutter/material.dart';
import '../models/visitor_model.dart';
import '../services/api_service.dart';

class KioskProvider extends ChangeNotifier {
  bool isLoading = false;
  String? errorMessage;
  String? bookingId;
  int totalPax = 0;
  String primaryContactName = "";
  String primaryContactMobile = ""; // 🟢 NEW: Store Guardian Mobile

  List<Visitor> visitors = [];
  int currentFormIndex = 0;

  Future<bool> verifyCode(String code) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final booking = await ApiService.getBookingByRef(code);

      if (booking != null && !booking.containsKey('error')) {
        bookingId = booking['_id'];
        totalPax = booking['paxCount'] ?? 1;

        // 🟢 Fetch Guardian Details from POS Booking
        if (booking['contactDetails'] != null) {
          primaryContactName =
              booking['contactDetails']['fullName'] ?? "Guardian";
          primaryContactMobile = booking['contactDetails']['mobileNo'] ?? "";
        } else {
          primaryContactName = "Guardian";
        }

        visitors = List.generate(totalPax, (index) => Visitor());
        currentFormIndex = 0;

        isLoading = false;
        notifyListeners();
        return true;
      } else {
        errorMessage = booking?['error'] ?? "Invalid Code. Please try again.";
        isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      errorMessage = "Server error. Check your connection.";
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitCurrentVisitor() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      Visitor current = visitors[currentFormIndex];

      // 2. Call the API
      bool success =
          await ApiService.uploadDetailedVisitor(bookingId!, current);

      if (success) {
        if (currentFormIndex < totalPax - 1) {
          currentFormIndex++;
        } else {
          await ApiService.completeKioskRegistration(bookingId!);
          currentFormIndex = -1;
        }
        isLoading = false;
        notifyListeners();
        return true;
      } else {
        errorMessage = "Failed to save data. Please try again.";
        isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      errorMessage = "Connection error.";
      isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
