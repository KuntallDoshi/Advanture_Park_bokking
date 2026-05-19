import 'dart:convert';
import 'package:advanture_project/models/visitor_model.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../core/api_constants.dart';
import '../models/activity_model.dart';
import 'package:http_parser/http_parser.dart';

class ApiService {
  // 1. Fetch Activities
  static Future<List<Activity>> getActivities() async {
    try {
      final response = await http.get(Uri.parse(
          '${ApiConstants.baseUrl}${ApiConstants.activitiesEndpoint}'));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);

        // 🟢 Because your Node controller returns: res.json({ success: true, data });
        if (body['success'] == true) {
          List data = body['data'];
          return data.map((e) => Activity.fromJson(e)).toList();
        }
      }
      return [];
    } catch (e) {
      print("Error fetching activities: $e");
      return [];
    }
  }

  // 2. Create Booking (Cashier POS)
  static Future<Map<String, dynamic>> createBookingAndPay(
      Map<String, dynamic> payload) async {
    try {
      final response = await http.post(
        Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.createBookingEndpoint}'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(payload),
      );

      return jsonDecode(response.body);
    } catch (e) {
      print("Create Booking Error: $e");
      return {"success": false, "error": e.toString()};
    }
  }

  static Future<Map<String, dynamic>?> getBookingByRef(String code) async {
    try {
      final response = await http.get(
        Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.getBookingRefEndpoint}/$code'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        // Backend returns errors like { "error": "Invalid Booking Code" }
        final errorBody = jsonDecode(response.body);
        return {"error": errorBody['error'] ?? "Invalid Code"};
      }
    } catch (e) {
      print("Get Booking Error: $e");
      return null;
    }
  }

// 4. Upload Individual Visitor with Signature and Photo
  static Future<bool> uploadDetailedVisitor(String bookingId, Visitor v) async {
    try {
      var request = http.MultipartRequest(
          'POST',
          Uri.parse(
              '${ApiConstants.baseUrl}${ApiConstants.uploadVisitorEndpoint}'));

      // 1. Attach Text Fields
      request.fields['bookingId'] = bookingId;
      request.fields['name'] = v.name;
      request.fields['gender'] = v.gender;
      request.fields['dob'] = v.dob;
      request.fields['weight'] = v.weight;
      request.fields['bloodGroup'] = v.bloodGroup;
      request.fields['nationality'] = v.nationality;
      request.fields['mobileNo'] = v.mobileNo;
      request.fields['relation'] = v.relation;
      request.fields['isMinor'] = v.isMinor.toString();

      // 2. Attach Signature Image
      if (v.signBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'sign',
          v.signBytes!,
          filename: 'signature_${DateTime.now().millisecondsSinceEpoch}.png',
          contentType: MediaType('image', 'png'),
        ));
      }

      // 3. Attach Photo
      if (v.photoFile != null) {
        final photoBytes = await v.photoFile!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'photo',
          photoBytes,
          filename: 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg',
          contentType: MediaType('image', 'jpeg'),
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return true;
      } else {
        print("Upload Failed: ${response.body}");
        return false;
      }
    } catch (e) {
      print("Upload Error: $e");
      return false;
    }
  }

  static Future<List<dynamic>> getReports(
      {String? search, String? startDate, String? endDate}) async {
    // Build query parameters for filtering
    String queryString = "?";
    if (search != null && search.isNotEmpty) queryString += "search=$search&";
    if (startDate != null) queryString += "startDate=$startDate&";
    if (endDate != null) queryString += "endDate=$endDate&";

    final url = Uri.parse(
        '${ApiConstants.baseUrl}${ApiConstants.reportsEndpoint}$queryString');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        // Return the raw list of bookings
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to load reports: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint("Error fetching reports: $e");
      return []; // Return empty list on error to prevent UI crashes
    }
  }

  // 5. Mark Booking as Completed
  static Future<bool> completeKioskRegistration(String bookingId) async {
    try {
      final response = await http.post(
        Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.completeFormsEndpoint}'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"bookingId": bookingId}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

// 6. Tell Node.js to wake up the POS Machine
  static Future<void> initiatePosPayment(
      double amount, String bookingRef, String tid, String actionId) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/register/pos/initiate'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "amount": amount,
          "bookingRef": bookingRef,
          "tid": tid,
          "actionId": actionId, // 🟢 Send the actionId to Node.js
        }),
      );

      if (response.statusCode != 200) {
        throw Exception("Failed to initiate POS Machine");
      }
    } catch (e) {
      print("Initiate POS Error: $e");
      throw Exception("Error communicating with POS Server");
    }
  }

  // 7. Ask Node.js if the payment is successful yet
  // 7. Ask Node.js if the payment is successful yet
  static Future<Map<String, dynamic>?> checkPosStatus(
    String bookingRef,
    String tid, // 🟢 ADDED: We must tell Node.js which machine to check!
  ) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/register/pos/status'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "bookingRef": bookingRef,
          "tid": tid, // 🟢 ADDED: Pass the TID to your backend
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print("Check POS Status Error: $e");
      return null;
    }
  }

  static Future<bool> cancelPosPayment(String bookingRef, String tid) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/register/pos/cancel'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "bookingRef": bookingRef,
          "tid": tid,
        }),
      );

      if (response.statusCode == 200) {
        return true;
      }
      return false;
    } catch (e) {
      print("Cancel POS Error: $e");
      return false;
    }
  }

  static Future<Map<String, dynamic>?> uploadPdfsToServer(
      String bookingRef, Uint8List receiptBytes, Uint8List waiverBytes) async {
    try {
      // 🟢 Make sure this matches the route you set up in Node.js!
      // If you added it to reports, use /reports/upload-pdfs
      var request = http.MultipartRequest(
          'POST', Uri.parse('${ApiConstants.baseUrl}/reports/upload-pdfs'));

      request.fields['bookingRef'] = bookingRef;

      // Attach Receipt
      request.files.add(http.MultipartFile.fromBytes(
        'receipt',
        receiptBytes,
        filename: 'receipt_$bookingRef.pdf',
        contentType: MediaType('application', 'pdf'),
      ));

      // Attach Waiver
      request.files.add(http.MultipartFile.fromBytes(
        'waiver',
        waiverBytes,
        filename: 'waiver_$bookingRef.pdf',
        contentType: MediaType('application', 'pdf'),
      ));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print("Upload Failed: ${response.body}");
        return null;
      }
    } catch (e) {
      print("Upload Error: $e");
      return null;
    }
  }

  // 🟢 ADDED: Booking Code પરથી બુકિંગ ની વિગતો લાવવા માટે
  static Future<Map<String, dynamic>?> getTopUpBookingByRef(String ref) async {
    try {
      // 🟢 Note: this uses your existing getBookingByRef endpoint logic,
      // but you can point it to a specific topup fetch route if you made one.
      final response = await http.get(
        Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.getBookingRefEndpoint}/$ref'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final errorBody = jsonDecode(response.body);
        return {"error": errorBody['error'] ?? "Invalid Code"};
      }
    } catch (e) {
      debugPrint("Error fetching booking for top-up: $e");
      return {"error": "Server error while fetching booking."};
    }
  }

// 🟢 1. Add paymentMethod parameter
  static Future<bool> topUpExistingBooking({
    required String bookingRef,
    required List<Map<String, dynamic>> newActivities,
    required double additionalAmount,
    required String paymentMethod, // 👈 આ ઉમેરો
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/booking/topup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'bookingRef': bookingRef,
          'newActivities': newActivities,
          'additionalAmount': additionalAmount,
          'paymentMethod': paymentMethod, // 👈 અને અહિયાં બોડી માં મોકલો
        }),
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        debugPrint("TopUp Failed: ${response.body}");
        return false;
      }
    } catch (e) {
      debugPrint("Error topping up booking: $e");
      return false;
    }
  }
}
