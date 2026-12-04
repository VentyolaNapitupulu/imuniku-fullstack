import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/api_client.dart';
import 'services/repository.dart';
import 'viewmodels/auth_view_model.dart';
import 'views/children_page.dart';
import 'views/login_page.dart';
import 'theme/app_theme.dart';
import 'views/shell_page.dart'; 

void main() => runApp(const ImuniKuApp());

class ImuniKuApp extends StatelessWidget {
  const ImuniKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>(create: (_) => ApiClient()),
        ProxyProvider<ApiClient, ImunikuRepository>(update: (_, api, __) => ImunikuRepository(api)),
        ChangeNotifierProxyProvider<ImunikuRepository, AuthViewModel>(
          create: (ctx) => AuthViewModel(ctx.read<ImunikuRepository>()),
          update: (_, repo, previous) => previous ?? AuthViewModel(repo),
        ),
      ],
      child: MaterialApp(
        title: 'ImuniKu',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: Consumer<AuthViewModel>(
          builder: (_, auth, __) => auth.isLoggedIn ? const ChildrenPage() : const LoginPage(),
        ),
      ),
    );
  }
}
