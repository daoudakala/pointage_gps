import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/consent_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/permission_info_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/notifications/presentation/demandes_traitees_screen.dart';
import '../../features/notifications/presentation/mes_demandes_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/notifications/presentation/validation_queue_screen.dart';
import '../../features/organisation/presentation/organisation_screen.dart';
import '../../features/organisation/presentation/utilisateurs_screen.dart';
import '../../features/presence/presentation/history_screen.dart';
import '../../features/presence/presentation/zones_screen.dart';
import '../../features/rapports/presentation/dashboard_screen.dart';
import '../../features/rapports/presentation/recherche_screen.dart';
import '../../features/rapports/presentation/roster_screen.dart';
import '../../features/rapports/presentation/serviteurs_stats_screen.dart';
import '../../features/programmes/presentation/programmes_screen.dart';
import '../../features/presence/presentation/saisie_manuelle_screen.dart';
import '../../features/auth/presentation/change_password_screen.dart';
import 'splash_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
    GoRoute(path: '/consent', builder: (context, state) => const ConsentScreen()),
    GoRoute(path: '/permission-info', builder: (context, state) => const PermissionInfoScreen()),
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/history', builder: (context, state) => const HistoryScreen()),
    GoRoute(path: '/notifications', builder: (context, state) => const NotificationsScreen()),
    GoRoute(path: '/demandes', builder: (context, state) => const MesDemandesScreen()),
    GoRoute(path: '/validation', builder: (context, state) => const ValidationQueueScreen()),
    GoRoute(path: '/dashboard', builder: (context, state) => const DashboardScreen()),
    GoRoute(path: '/recherche', builder: (context, state) => const RechercheScreen()),
    GoRoute(path: '/organisation', builder: (context, state) => const OrganisationScreen()),
    GoRoute(path: '/utilisateurs', builder: (context, state) => const UtilisateursScreen()),
    GoRoute(path: '/zones', builder: (context, state) => const ZonesScreen()),
    GoRoute(path: '/roster', builder: (context, state) => const RosterScreen()),
    GoRoute(path: '/demandes-traitees', builder: (context, state) => const DemandesTraiteesScreen()),
    GoRoute(path: '/serviteurs-stats', builder: (context, state) => const ServiteursStatsScreen()),
    GoRoute(path: '/programmes', builder: (context, state) => const ProgrammesScreen()),
    GoRoute(path: '/saisie-manuelle', builder: (context, state) => const SaisieManuelleScreen()),
    GoRoute(path: '/changer-mot-de-passe', builder: (context, state) => const ChangePasswordScreen()),
  ],
);