class ApiConstants {
  // Use your actual local IP or live domain
  static const String serverUrl = "https://api.climbquest.dizitalbizcard.in";
  static const String baseUrl = "$serverUrl/api";

  // Endpoints
  static const String activitiesEndpoint = "/activities";
  static const String reportsEndpoint = "/reports";
  // Pos (Device A) Endpoints
  static const String createBookingEndpoint = "/register/booking/create";
  static const String paymentSuccessEndpoint =
      "/register/booking/payment-success";

  // Kiosk (Device B) Endpoints
  static const String getBookingRefEndpoint = "/register/booking/ref";
  static const String uploadVisitorEndpoint = "/register/visitor";
  static const String completeFormsEndpoint =
      "/register/booking/complete-forms";
}
