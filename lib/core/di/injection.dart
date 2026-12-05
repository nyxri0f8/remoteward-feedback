import 'package:get_it/get_it.dart';

import '../../data/repositories/repositories.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/csv_export_service.dart';
import '../../data/services/database_service.dart';
import '../../data/services/device_services.dart';

final sl = GetIt.instance;

/// Composition root. Services are lazy singletons; tests can call
/// [sl.reset] and register fakes instead.
void configureDependencies() {
  sl
    // Services
    ..registerLazySingleton<DatabaseService>(DatabaseService.new,
        dispose: (db) => db.close())
    ..registerLazySingleton<AuthService>(FirebaseAuthService.new)
    ..registerLazySingleton<BiometricService>(LocalBiometricService.new)
    ..registerLazySingleton<DeviceInfoService>(PlatformDeviceInfoService.new)
    ..registerLazySingleton<PublicStorageService>(MediaStoreStorageService.new)
    ..registerLazySingleton<MediaPickerService>(ImagePickerService.new)
    ..registerLazySingleton<CsvExportService>(CsvExportService.new)
    // Repositories
    ..registerLazySingleton(() => AuthRepository(sl(), sl()))
    ..registerLazySingleton(() => FeedbackRepository(sl(), sl(), sl()))
    ..registerLazySingleton(() => ExportRepository(sl(), sl(), sl(), sl()));
}
