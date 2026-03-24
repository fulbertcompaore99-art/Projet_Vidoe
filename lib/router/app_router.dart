import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/main_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/video_player_screen.dart';
import '../models/video_model.dart';

class AuthNotifier extends ChangeNotifier {
  AuthNotifier() {
    FirebaseAuth.instance.authStateChanges().listen((_) {
      notifyListeners();
    });
  }
}

class AppRouter {
  static final AuthNotifier _authNotifier = AuthNotifier();

  static final GoRouter router = GoRouter(
    initialLocation: '/login',
    refreshListenable: _authNotifier,
    redirect: (BuildContext context, GoRouterState state) {
      final isLoggedIn  = FirebaseAuth.instance.currentUser != null;
      final isAuthRoute = state.matchedLocation == '/login'
          || state.matchedLocation == '/register'
          || state.matchedLocation == '/forgot-password';
      if (!isLoggedIn && !isAuthRoute) return '/login';
      if (isLoggedIn  && isAuthRoute)  return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login',          builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register',       builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/forgot-password',builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(path: '/home',           builder: (_, __) => const MainScreen()),
      GoRoute(path: '/profile',        builder: (_, __) => const ProfileScreen()),
      GoRoute(
        path: '/player',
        builder: (context, state) {
          final video = state.extra as VideoModel;
          return VideoPlayerScreen(video: video);
        },
      ),
    ],
  );
}