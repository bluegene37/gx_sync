// Gene - Dec, 8, 2026: boot GenexyncApp with genexync package entrypoint
import 'package:genexync/app/genexync_app.dart';
// import 'package:gx_sync/app/gx_sync_app.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
