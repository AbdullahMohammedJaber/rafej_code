/// Business permission names as `auth/me` returns them in `permissions`
/// (real sample: an approved owner has all of them; a business still under
/// review has none, `[]`). Check with `HelperAuth.me?.hasPermission(..)`.
class BusinessPermission {
  BusinessPermission._();

  static const editProfile = 'Business.EditProfile';
  static const manageSubscription = 'Business.ManageSubscription';
  static const manageBranches = 'Business.ManageBranches';
  static const manageStaff = 'Business.ManageStaff';
  static const manageCatalog = 'Business.ManageCatalog';
  static const manageOffers = 'Business.ManageOffers';
  static const manageAds = 'Business.ManageAds';
  static const manageBranchAvailability = 'Business.ManageBranchAvailability';
  static const manageOrders = 'Business.ManageOrders';
  static const manageBookings = 'Business.ManageBookings';
  static const manageDrivers = 'Business.ManageDrivers';
  static const viewFinance = 'Business.ViewFinance';
  static const viewReports = 'Business.ViewReports';
}
