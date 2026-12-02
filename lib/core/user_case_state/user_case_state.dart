import 'package:rafeg/core/data/datasource/auth/auth_data_source.dart';
import 'package:rafeg/core/data/datasource/auth/auth_mock_data_source.dart';
import 'package:rafeg/core/data/datasource/branches/branches_data_source.dart';
import 'package:rafeg/core/data/datasource/catalog/catalog_data_source.dart';
import 'package:rafeg/core/data/datasource/bookings/bookings_data_source.dart';
import 'package:rafeg/core/data/datasource/branch_items/branch_items_data_source.dart';
import 'package:rafeg/core/data/repo/branch_items/branch_items_repo.dart';
import 'package:rafeg/core/domain/usecase/branch_items/branch_items_use_case.dart';
import 'package:rafeg/core/data/datasource/offers/offers_data_source.dart';
import 'package:rafeg/core/data/datasource/raw_api.dart';
import 'package:rafeg/core/data/datasource/ads/ads_data_source.dart';
import 'package:rafeg/core/data/datasource/driver/driver_data_source.dart';
import 'package:rafeg/core/domain/usecase/driver/driver_use_case.dart';
import 'package:rafeg/core/domain/usecase/ads/ads_use_case.dart';
import 'package:rafeg/core/data/datasource/complaints/complaints_data_source.dart';
import 'package:rafeg/core/data/repo/complaints/complaints_repo.dart';
import 'package:rafeg/core/domain/usecase/complaints/complaints_use_case.dart';
import 'package:rafeg/core/data/datasource/reports/reports_data_source.dart';
import 'package:rafeg/core/data/repo/reports/reports_repo.dart';
import 'package:rafeg/core/domain/usecase/reports/reports_use_case.dart';
import 'package:rafeg/core/data/datasource/staff/staff_data_source.dart';
import 'package:rafeg/core/data/datasource/subscription/subscription_data_source.dart';
import 'package:rafeg/core/data/repo/subscription/subscription_repo.dart';
import 'package:rafeg/core/domain/usecase/subscription/subscription_use_case.dart';
import 'package:rafeg/core/data/repo/bookings/bookings_repo.dart';
import 'package:rafeg/core/data/repo/offers/offers_repo.dart';
import 'package:rafeg/core/data/repo/staff/staff_repo.dart';
import 'package:rafeg/core/domain/usecase/bookings/bookings_use_case.dart';
import 'package:rafeg/core/domain/usecase/offers/offers_use_case.dart';
import 'package:rafeg/core/domain/usecase/staff/staff_use_case.dart';
import 'package:rafeg/core/data/repo/catalog/catalog_repo.dart';
import 'package:rafeg/core/domain/usecase/catalog/catalog_use_case.dart';
import 'package:rafeg/core/data/repo/branches/branches_repo.dart';
import 'package:rafeg/core/domain/usecase/branches/branches_use_case.dart';
import 'package:rafeg/core/data/datasource/notifications/notifications_data_source.dart';
import 'package:rafeg/core/data/datasource/registration/registration_data_source.dart';
import 'package:rafeg/core/data/repo/notifications/notifications_repo.dart';
import 'package:rafeg/core/domain/usecase/notifications/notifications_use_case.dart';
import 'package:rafeg/core/data/datasource/registration/registration_mock_data_source.dart';
import 'package:rafeg/core/data/repo/auth/auth_repo.dart';
import 'package:rafeg/core/data/repo/registration/registration_repo.dart';
import 'package:rafeg/core/domain/usecase/auth/auth_use_case.dart';
import 'package:rafeg/core/domain/usecase/registration/registration_use_case.dart';
import 'package:rafeg/core/server/dio_helper.dart';
import 'package:rafeg/core/server/servise.dart';

/// Builds every use case with its repo and data source, e.g.
///
/// ```dart
/// final authUseCase = AuthUseCase(
///   AuthRepoImpl(AuthDataSourceImpl(DioClient())),
/// );
/// ```
///
/// Cubits read their use case from here: `UserCaseState().authUseCase`.
class UserCaseState {
  static final UserCaseState _instance = UserCaseState._();

  factory UserCaseState() => _instance;

  UserCaseState._();

  final authUseCase = AuthUseCase(
    AuthRepoImpl(
      useMockData ? AuthMockDataSource() : AuthDataSourceImpl(DioClient()),
    ),
  );

  final registrationUseCase = RegistrationUseCase(
    RegistrationRepoImpl(
      useMockData
          ? RegistrationMockDataSource()
          : RegistrationDataSourceImpl(DioClient()),
    ),
  );

  final notificationsUseCase = NotificationsUseCase(
    NotificationsRepoImpl(NotificationsDataSourceImpl(DioClient())),
  );

  final branchesUseCase = BranchesUseCase(
    BranchesRepoImpl(BranchesDataSourceImpl(DioClient())),
  );

  final catalogUseCase = CatalogUseCase(
    CatalogRepoImpl(CatalogDataSourceImpl(DioClient())),
  );

  final offersUseCase = OffersUseCase(
    OffersRepoImpl(OffersDataSourceImpl(RawApi(DioClient()))),
  );

  final bookingsUseCase = BookingsUseCase(
    BookingsRepoImpl(BookingsDataSourceImpl(RawApi(DioClient()))),
  );

  final branchItemsUseCase = BranchItemsUseCase(
    BranchItemsRepoImpl(BranchItemsDataSourceImpl(RawApi(DioClient()))),
  );

  final staffUseCase = StaffUseCase(
    StaffRepoImpl(StaffDataSourceImpl(RawApi(DioClient()))),
  );

  final subscriptionUseCase = SubscriptionUseCase(
    SubscriptionRepoImpl(SubscriptionDataSourceImpl(RawApi(DioClient()))),
  );

  final complaintsUseCase = ComplaintsUseCase(
    ComplaintsRepoImpl(ComplaintsDataSourceImpl(RawApi(DioClient()))),
  );

  final adsUseCase = AdsUseCase(AdsDataSource(RawApi(DioClient())));

  final reportsUseCase = ReportsUseCase(
    ReportsRepoImpl(ReportsDataSourceImpl(RawApi(DioClient()))),
  );

  final driverUseCase = DriverUseCase(DriverDataSource(RawApi(DioClient())));
}
