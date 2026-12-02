/// Design sample values still shown where the backend has no source yet.
/// The home and reports read the real endpoints now (`reports/bookings`,
/// `business/bookings`, `limits`, `subscription`); the service provider has
/// no orders (Eng. Ola).
/// TODO: the profile header's city and rating, and the support contacts.
class DashboardMockData {
  DashboardMockData._();

  static const String storeCity = 'الرياض';
  static const double rating = 4.8;

  // TODO: the real support contacts (not in the backend guide yet).
  static const String supportPhone = '920-000-000';
  static const String supportEmail = 'support@app.com';
}
