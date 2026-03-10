class ApiConstants {
  // Replace this with your actual local IP address where Laravel is running!
  // Android Emulator requires 10.0.2.2 to access localhost, 
  // but since we are dealing with physical devices or specific IPs, use the network IP.
  static const String baseUrl = "http://192.168.8.106/e-wallets/public";
  
  static const String checkoutEndpoint = "$baseUrl/api/ecommerce/checkout";
  static const String confirmOtpEndpoint = "$baseUrl/api/ecommerce/confirm-otp";
}
