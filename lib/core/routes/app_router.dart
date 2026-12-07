import 'package:app/features/home/screens/home.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (context, state) {
        return const CupertinoPage(child: HomeScreen());
      },
    ),
  ],
);
