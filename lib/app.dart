import 'package:material_ui/material_ui.dart';
import 'package:pawlog/core/theme/app_theme.dart';

class PawLogApp extends StatelessWidget {
  const PawLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PawLog',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const Scaffold(
        body: Center(
          child: Text('PawLog'),
        ),
      ),
    );
  }
}
