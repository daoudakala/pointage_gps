import 'package:flutter/material.dart';

import 'core/router/app_router.dart';

class PointageGpsApp extends StatelessWidget {
  const PointageGpsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Pointage GPS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1F3864)),
        useMaterial3: true,
      ),
      routerConfig: appRouter,
    );
  }
}