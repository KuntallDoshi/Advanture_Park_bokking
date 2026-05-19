import 'package:flutter/material.dart';
import '../models/activity_model.dart';
import '../services/api_service.dart';

class PosProvider extends ChangeNotifier {
  bool isLoading = false;

  // Inputs
  String bookingDate = "";
  int paxCount = 1;
  String primaryName = "";

  String primaryMobile = "";
  String primaryEmail = "";

  String? generatedBookingRef;

  // 🟢 DYNAMIC LIST FROM DATABASE
  List<Activity> activities = [];

  // Constructor fetches data immediately
  PosProvider() {
    loadActivities();
  }

  // Fetch from Node.js
  Future<void> loadActivities() async {
    isLoading = true;
    notifyListeners();

    activities = await ApiService.getActivities();

    isLoading = false;
    notifyListeners();
  }

// 🟢 NEW: Increment/Decrement Logic
  void incrementActivity(int index) {
    activities[index].quantity++;
    notifyListeners();
  }

  void decrementActivity(int index) {
    if (activities[index].quantity > 0) {
      activities[index].quantity--;
      notifyListeners();
    }
  }

  // 🟢 CHANGED: Calculate total using specific quantities
  double get totalAmount {
    double total = 0;
    for (var act in activities) {
      total += (act.price * act.quantity);
    }
    return total;
  }

  // 🟢 CHANGED: Now returns a String (Error Message) or null (Success)
  Future<String?> checkoutAndGenerateCode({required String payMethod}) async {
    isLoading = true;
    notifyListeners();

    try {
      // 1. Prepare Selected Activities
      List<Map<String, dynamic>> selectedActs = [];
      for (var act in activities) {
        if (act.quantity > 0) {
          for (int i = 0; i < act.quantity; i++) {
            selectedActs.add({"activityId": act.id, "slot": "Anytime"});
          }
        }
      }

      // 2. Prepare Payload for Node.js
      final payload = {
        "date": bookingDate,
        "paxCount": paxCount,
        "contactDetails": {
          "fullName": primaryName,
          "email": primaryEmail,
          "mobileNo": primaryMobile
        },
        "activities": selectedActs,
        "posMethod": payMethod,
      };

      // 3. Call Node.js
      final response = await ApiService.createBookingAndPay(payload);

      if (response['success'] == true) {
        generatedBookingRef = response['bookingRef']; // Server returns "4099"
        isLoading = false;
        notifyListeners();
        return null; // SUCCESS
      } else {
        isLoading = false;
        notifyListeners();
        return response['error'] ?? "API Error: Failed to create booking";
      }
    } catch (e) {
      isLoading = false;
      notifyListeners();
      return "Server Error: Make sure Node.js is running. ($e)";
    }
  }

  void reset() {
    paxCount = 1;
    primaryName = "";

    primaryMobile = "";
    primaryEmail = "";
    generatedBookingRef = null;

    // 🟢 CHANGED: Reset quantities to 0
    for (var act in activities) {
      act.quantity = 0;
    }
    notifyListeners();
  }
}
