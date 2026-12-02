/// Test server while true. Each environment's address comes from Eng. Ola.
bool testMode = true;

/// Serves auth and registration from local mock data instead of the backend
/// (the only data sources that read it). Off: they hit the test server.
bool useMockData = false;

/// Endpoints of the Rafeg backend. Paths are relative to [domain]. Paths
/// containing `{param}` should be built with [ApiService.path].
class ApiService {
  ApiService._();

  /// The test server hosts the live Swagger:
  /// https://api.rfeej.com/swagger/index.html (copy in
  /// `docs/api/swagger-v1.json`).
  static const String _testUrl = 'https://api.rfeej.com';

  // TODO: the production address, from Eng. Ola (test server until then).
  static const String _productionUrl = _testUrl;

  static String url = testMode ? _testUrl : _productionUrl;
  static String domain = '$url/api/';

  /// Replaces `{key}` placeholders, e.g.
  /// `ApiService.path(ApiService.someDetails, {'id': 5})`.
  static String path(String endpoint, Map<String, Object> params) {
    var result = endpoint;
    params.forEach((key, value) {
      result = result.replaceAll('{$key}', Uri.encodeComponent('$value'));
    });
    return result;
  }

  // Auth
  static String login = "auth/login";
  static String refreshToken = "auth/refresh";
  static String logout = "auth/logout";
  static String changePassword = "auth/change-password";

  /// Sends a WhatsApp code; `otpType` is `Register` or `ResetPassword`.
  static String sendOtp = "auth/otp/send";

  /// New password after forgetting it, with the code (no separate verify).
  static String resetPassword = "auth/reset-password";

  // Service-provider registration (guide section 9)
  /// Active platform categories, in order; `businessType` is optional.
  static String platformCategories = "public/platform-categories";

  /// Active areas grouped by governorate (for every address form).
  static String areas = "public/areas";

  /// New business (Form with files), after an OTP of type `Register`.
  static String businessRegistration = "public/business-registration";

  /// The owner's own request: GET its status / PUT to edit and resubmit.
  static String myRegistration = "business/registration";

  /// The signed-in user's data and permissions (Swagger: GET /api/auth/me).
  /// Called on app start and after every login/refresh to pick the interface
  /// and to show or hide pages and buttons by permission.
  static String me = "auth/me";

  // Notifications (any signed-in user; the admin's `admin/notification-events`
  // are web-only)
  /// My notifications, paged, newest first (`unreadOnly` optional).
  static String notifications = "notifications";

  /// Unread count, for the bell.
  static String notificationsUnreadCount = "notifications/unread-count";

  /// PATCH: marks one notification as read.
  static String notificationRead = "notifications/{id}/read";

  /// PATCH: marks all notifications as read.
  static String notificationsReadAll = "notifications/read-all";

  /// Registers this device for push (Firebase token).
  static String notificationDevices = "notifications/devices";

  /// Unregisters this device; called before logging out.
  static String notificationDevicesUnregister =
      "notifications/devices/unregister";

  /// GET: the events that concern me and their channels / PUT: change them
  /// (mandatory ones can't be changed).
  static String notificationPreferences = "notifications/preferences";

  // Service provider: business profile, branches, hours, closures (guide
  // section 10)
  /// GET: the business data (any member) / PUT (Form, `EditProfile`): edit it.
  /// Type, license and documents can't be edited from here.
  static String businessProfile = "business/profile";

  /// GET: branches (a branch employee sees only theirs) / POST
  /// (`ManageBranches`): add one, checked against the plan limit. A new branch
  /// stays closed until its working hours are set.
  static String branches = "business/branches";

  /// GET: details with working hours / PUT: edit / DELETE: only when no
  /// employee is linked to it (`ManageBranches`).
  static String branchDetails = "business/branches/{id}";

  /// PUT (`ManageBranches`): the whole week's hours, replacing the old ones.
  static String branchWorkingHours = "business/branches/{id}/working-hours";

  /// PATCH (`ManageBranchAvailability`): open or close the branch now.
  static String branchStatus = "business/branches/{id}/status";

  /// GET: current and upcoming temporary closures (`IncludePast` for old
  /// ones) / POST: add one; no `branchId` = every branch
  /// (`ManageBranchAvailability`).
  static String closures = "business/closures";

  /// DELETE (`ManageBranchAvailability`).
  static String closureDetails = "business/closures/{id}";

  // Services = the business's catalog (guide section 10). Reads need
  // `BusinessMember`, every change `ManageCatalog`.
  /// GET: the category tree (main ones with their sub-categories) with item
  /// counts / POST (Form): add one; no `ParentCategoryId` = a main category.
  static String catalogCategories = "business/catalog/categories";

  /// PUT (Form; `RemoveImage = true` deletes the image) / DELETE (only when
  /// empty).
  static String catalogCategoryDetails = "business/catalog/categories/{id}";

  /// PUT: the whole order at once (after drag and drop).
  static String catalogCategoriesOrder = "business/catalog/categories/order";

  /// PATCH `{isActive}`: hiding a category hides its items and sub-categories.
  static String catalogCategoryStatus =
      "business/catalog/categories/{id}/status";

  /// GET: items, paged (`categoryId`, `isActive`, `search`) / POST: add one
  /// with its options (checked against the plan limit); images afterwards.
  static String catalogItems = "business/catalog/items";

  /// GET: the full item with images and option groups / PUT: edit it with its
  /// options (with `id` = edited, new = added, missing = deleted) / DELETE
  /// (refused while the item is in an active offer).
  static String catalogItemDetails = "business/catalog/items/{id}";

  /// PUT: the items' order at once.
  static String catalogItemsOrder = "business/catalog/items/order";

  /// PATCH `{isActive}`: hide or show an item.
  static String catalogItemStatus = "business/catalog/items/{id}/status";

  /// POST (Form, `Files`): upload one or more images (limit `MaxItemImages`).
  static String catalogItemImages = "business/catalog/items/{id}/images";

  /// DELETE: one image.
  static String catalogItemImageDetails =
      "business/catalog/items/{id}/images/{imageId}";

  // Per-branch prices and availability of the services
  /// GET (`BusinessMember`): the items in this branch with their actual price
  /// and availability (`categoryId`, `onlyUnavailable`, `search`).
  static String branchItems = "business/branches/{branchId}/items";

  /// PUT `{priceOverride}` (`ManageCatalog`): a branch price; null = back to
  /// the base price.
  static String branchItemPrice =
      "business/branches/{branchId}/items/{itemId}/price";

  /// PATCH `{mode, until?}` (`ManageBranchAvailability`).
  static String branchItemAvailability =
      "business/branches/{branchId}/items/{itemId}/availability";

  /// PATCH `{mode, until?, itemIds}` (`ManageBranchAvailability`).
  static String branchItemsAvailability =
      "business/branches/{branchId}/items/availability";

  // Offers (guide section 10): reads `BusinessMember`, changes `ManageOffers`
  /// GET: paged (`period`, `offerType`, `branchId`) / POST: add (checks the
  /// active-offers limit).
  static String offers = "business/offers";

  /// GET: with targets and branches / PUT (targets and branches replaced) /
  /// DELETE.
  static String offerDetails = "business/offers/{id}";

  /// PATCH `{isActive}` (activating checks the limit).
  static String offerStatus = "business/offers/{id}/status";

  /// POST (Form `File`, replaces the old one) / DELETE.
  static String offerImage = "business/offers/{id}/image";

  // Bookings
  /// GET: paged (`status`, `activeOnly`, `branchId`, `serviceStaffId`,
  /// `fromDate`/`toDate` UTC by appointment, `search` = number or phone).
  static String bookings = "business/bookings";

  /// GET: with services, their providers and the address (home service).
  static String bookingDetails = "business/bookings/{id}";

  /// POST: confirm a pending booking (before `holdExpiresAt`).
  static String bookingConfirm = "business/bookings/{id}/confirm";

  /// POST `{reason}`: reject a pending booking.
  static String bookingReject = "business/bookings/{id}/reject";

  /// POST `{reason}`: cancel a confirmed booking.
  static String bookingCancel = "business/bookings/{id}/cancel";

  /// POST: done (after the appointment starts).
  static String bookingComplete = "business/bookings/{id}/complete";

  /// POST: the customer didn't come (after the appointment starts).
  static String bookingNoShow = "business/bookings/{id}/no-show";

  /// GET (`isSaved = false` = defaults) / PUT: the booking settings.
  static String bookingSettings = "business/booking-settings";

  /// GET / PUT: where a service is given, home fee and distance, buffer.
  static String serviceSettings =
      "business/catalog/items/{itemId}/service-settings";

  // Service providers (the people customers book)
  /// GET: paged (`isActive`, `catalogItemId`, `branchId`) / POST: add with
  /// services (plan limit); hours afterwards.
  static String serviceStaff = "business/service-staff";

  /// GET: with services and hours / PUT (services replaced) / DELETE (refused
  /// with upcoming bookings).
  static String serviceStaffDetails = "business/service-staff/{id}";

  /// PUT: the whole week, each period in a branch.
  static String serviceStaffHours = "business/service-staff/{id}/working-hours";

  /// PATCH `{isActive}` (stopping is refused with upcoming bookings).
  static String serviceStaffStatus = "business/service-staff/{id}/status";

  /// POST (Form `File`) / DELETE.
  static String serviceStaffPhoto = "business/service-staff/{id}/photo";

  /// GET (`serviceStaffId`, `includePast`) / POST (refused over bookings).
  static String serviceStaffTimeOffs = "business/service-staff/time-offs";

  /// DELETE.
  static String serviceStaffTimeOffDetails =
      "business/service-staff/time-offs/{id}";

  // Team accounts (`ManageStaff`)
  /// GET: the roles the current user may give.
  static String staffRoles = "business/staff/roles";

  /// GET: paged (`staffRole`, `branchId`, `isActive`, `search`) / POST: add
  /// (plan limit).
  static String staff = "business/staff";

  /// GET / PUT (name, role, branch) / DELETE (removes from the business; the
  /// account stays).
  static String staffDetails = "business/staff/{id}";

  /// PATCH `{isActive}`: stop (immediately) or resume the membership.
  static String staffStatus = "business/staff/{id}/status";

  /// PUT: the images' order; the first is the main image.
  static String catalogItemImagesOrder =
      "business/catalog/items/{id}/images/order";

  // Subscription & add-ons (guide section 9, owner: `ManageSubscription`)
  /// Active plans with their prices (one per period) and limits
  /// (`businessType` optional).
  static String plans = "public/plans";

  /// Active add-ons (`businessType` optional).
  static String publicAddOns = "public/addons";

  /// Automatic discounts active now; `planId = null` = every paid plan.
  static String discounts = "public/discounts";

  /// GET: the current subscription, the scheduled one and the request
  /// awaiting payment / POST `{planPriceId, discountCode?}`: subscribe or
  /// change plan (upgrade at once, downgrade at the end of the current one).
  static String subscription = "business/subscription";

  /// GET: paged history.
  static String subscriptionHistory = "business/subscription/history";

  /// POST `{planPriceId, discountCode?}`: the exact price before confirming.
  static String subscriptionQuote = "business/subscription/quote";

  /// DELETE: cancels the scheduled downgrade.
  static String subscriptionScheduled = "business/subscription/scheduled";

  /// GET: add-ons available (priced for the remaining period) and bought /
  /// POST `{addOnId, units}`: buy one (returns the payment when priced).
  static String businessAddOns = "business/add-ons";

  /// GET (`BusinessMember`): each plan limit with used / remaining and
  /// `canAdd` (false = hide the add button).
  static String limits = "business/limits";

  /// GET `{From?, To?, BranchId?}` (`yyyy-MM-dd`, Kuwait dates; empty = the
  /// last 30 days): the service provider's bookings report (completed,
  /// cancelled, no-show, income, peak, services, providers). The service
  /// provider has no orders: this is its only report (Eng. Ola).
  static String bookingsReport = "business/reports/bookings";

  // Complaints (guide section 13, `BusinessMember`): the ones the business
  // opened and the customers' complaints the admin shared with it.
  /// GET paged (`status`, `openOnly`, `category`, `search`) / POST (Form:
  /// `Category`, `Subject`, `Message`, `OrderNumber?`, `BookingNumber?`,
  /// up to 3 `Attachments`).
  static String complaints = "business/complaints";

  /// GET: the complaint with its messages (without the admin's notes).
  static String complaintDetails = "business/complaints/{id}";

  /// POST (Form: `Message`, up to 3 `Attachments`): a reply (reaches the
  /// customer on a shared complaint).
  static String complaintMessages = "business/complaints/{id}/messages";

  /// GET: a protected attachment (downloaded with the token).
  static String complaintAttachment =
      "business/complaints/{id}/attachments/{attachmentId}";

  // Ads (guide section 13): reads `BusinessMember`, changes `ManageAds`.
  /// GET: the ad packages with their prices (for the form).
  static String adPackages = "business/ads/packages";

  /// GET paged (`status`, `search`) / POST (draft).
  static String ads = "business/ads";

  /// GET (with `canEdit`, `canSubmit`, `canDelete`, `canPay`,
  /// `canRequestRevision`) / PUT / DELETE.
  static String adDetails = "business/ads/{id}";

  /// POST: send for review (needs an image, a category and a package).
  static String adSubmit = "business/ads/{id}/submit";

  /// POST: withdraw from review (back to draft).
  static String adWithdraw = "business/ads/{id}/withdraw";

  /// POST (Form `File`): add an image.
  static String adImages = "business/ads/{id}/images";

  /// DELETE: an image.
  static String adImageDetails = "business/ads/{id}/images/{imageId}";

  /// PUT `{imageIds}`: the order (the first is the main one).
  static String adImagesOrder = "business/ads/{id}/images/order";

  /// POST `{adPackagePriceId?}`: payment link (first activation or renewal).
  static String adPay = "business/ads/{id}/pay";

  /// POST: ask to change an active ad's content / DELETE: cancel it.
  static String adRevision = "business/ads/{id}/revision";

  /// GET (`From`, `To`): impressions and clicks day by day.
  static String adStats = "business/ads/{id}/stats";

  // Driver (guide sections 6–8). Every driver endpoint needs the driver's
  // delivery company to be approved (403 with a message otherwise).
  /// GET: the driver, their company, vehicle, `isOnline` and active count.
  static String driverMe = "driver/me";

  /// PUT `{isOnline, latitude?, longitude?}`: online needs the location.
  static String driverStatus = "driver/status";

  /// POST `{latitude, longitude}`: about every 30 s while online.
  static String driverLocation = "driver/location";

  /// GET: the current delivery offer (`data = null` when there is none).
  static String driverCurrentOffer = "driver/offers/current";

  /// POST: accept before `expiresAt` (409 when expired or withdrawn).
  static String driverOfferAccept = "driver/offers/{assignmentId}/accept";

  /// POST: reject (the offer goes to the next driver at once).
  static String driverOfferReject = "driver/offers/{assignmentId}/reject";

  /// GET: the active deliveries with the branch and the customer in full.
  static String driverDeliveries = "driver/deliveries";

  /// POST `{latitude, longitude}`: one delivery step; `{step}` is
  /// `arrived-branch`, `picked-up`, `arrived-customer` or `delivered`.
  static String driverDeliveryStep = "driver/deliveries/{orderId}/{step}";

  /// POST `{reason, latitude, longitude}`: drop the delivery (before pickup).
  static String driverDeliveryCancel = "driver/deliveries/{orderId}/cancel";

  /// GET: a payment's status (the result screen); `id` is a number.
  static String paymentDetails = "payments/{id}";

  /// GET: a receipt.
  static String receiptDetails = "receipts/{receiptNumber}";
}
