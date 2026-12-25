// Gene - Dec, 23, 2026: import PlatformDispatcher for global uncaught error logging
import 'dart:ui';

// Gene - Dec, 25, 2026: use path URLs on web for clean go_router links
import 'package:flutter_web_plugins/url_strategy.dart';
// Gene - Dec, 8, 2026: boot GenexyncApp with genexync package entrypoint
import 'package:genexync/app/genexync_app.dart';
// import 'package:gx_sync/app/gx_sync_app.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  // Gene - Dec, 23, 2026: log uncaught framework and async errors
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    return true;
  };
  await initializeGenexyncBackend();
  runApp(const GenexyncApp());
  // await initializeGxSyncBackend();
  // runApp(const GxSyncApp());
}

// void main() {
//   runApp(const MyApp());
// }

// Gene - Dec, 20, 2026: comment out unused starter counter widgets
// class MyApp extends StatelessWidget {
//   const MyApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Flutter Demo',
//       theme: ThemeData(
//         colorScheme: .fromSeed(seedColor: Colors.deepPurple),
//       ),
//       home: const MyHomePage(title: 'Flutter Demo Home Page'),
//     );
//   }
// }
//
// class MyHomePage extends StatefulWidget {
//   const MyHomePage({super.key, required this.title});
//   final String title;
//   @override
//   State<MyHomePage> createState() => _MyHomePageState();
// }
//
// class _MyHomePageState extends State<MyHomePage> {
//   int _counter = 0;
//   void _incrementCounter() => setState(() => _counter++);
//   @override
//   Widget build(BuildContext context) => Scaffold(
//         appBar: AppBar(title: Text(widget.title)),
//         body: Center(child: Text('$_counter')),
//         floatingActionButton: FloatingActionButton(
//           onPressed: _incrementCounter,
//           child: const Icon(Icons.add),
//         ),
//       );
// }
