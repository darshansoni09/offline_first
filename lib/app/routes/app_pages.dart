import 'package:get/get.dart';

import '../../features/visits/bindings/visit_binding.dart';
import '../../features/visits/views/add_visit_screen.dart';
import '../../features/visits/views/visits_screen.dart';
import 'app_routes.dart';

abstract final class AppPages {
  static final pages = <GetPage<void>>[
    GetPage<void>(
      name: AppRoutes.visits,
      page: () => const VisitsScreen(),
      binding: VisitBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.addVisit,
      page: () => const AddVisitScreen(),
    ),
  ];
}
