import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

const Color bg = Color(0xFF10131B);
const Color panel = Color(0xFF1B2030);
const Color accent = Color(0xFF8B72FF);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Object? startupError;
  try {
    await Firebase.initializeApp();
  } catch (e) {
    startupError = e;
  }
  runApp(VKDeskApp(startupError: startupError));
}

class VKDeskApp extends StatelessWidget {
  const VKDeskApp({super.key, this.startupError});
  final Object? startupError;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'VK Desk',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
          colorScheme: ColorScheme.fromSeed(
            seedColor: accent,
            brightness: Brightness.dark,
          ),
          cardColor: panel,
        ),
        home: startupError == null
            ? const AuthGate()
            : StartupErrorPage(error: startupError.toString()),
      );
}

class StartupErrorPage extends StatelessWidget {
  const StartupErrorPage({super.key, required this.error});
  final String error;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 64, color: Colors.orange),
                  const SizedBox(height: 16),
                  const Text('VK Desk no pudo conectar con Firebase',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  const Text('Este mensaje ayuda a identificar el problema. Comparte el texto con soporte:', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  SelectableText(error, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return snapshot.data == null ? const LoginPage() : const HomePage();
        },
      );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  bool register = false;
  bool busy = false;
  bool hidePassword = true;
  String? error;

  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.length < 6 ||
        (register && name.text.trim().isEmpty)) {
      setState(() => error = 'Completa los campos. La contraseña debe tener al menos 6 caracteres.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      UserCredential result;
      if (register) {
        result = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.text.trim(), password: password.text);
        await result.user!.updateDisplayName(name.text.trim());
        await createProfile(result.user!, name.text.trim());
      } else {
        result = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.text.trim(), password: password.text);
        await createProfile(result.user!, result.user!.displayName ?? email.text.trim());
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = authMessage(e.code));
    } catch (e) {
      setState(() => error = 'No se pudo completar: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> signInGoogle() async {
    setState(() { busy = true; error = null; });
    try {
      final account = await GoogleSignIn().signIn();
      if (account == null) return;
      final tokens = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: tokens.accessToken, idToken: tokens.idToken);
      final user = (await FirebaseAuth.instance.signInWithCredential(credential)).user!;
      await createProfile(user, user.displayName ?? 'Empleado');
    } on FirebaseAuthException catch (e) {
      setState(() => error = authMessage(e.code));
    } catch (e) {
      setState(() => error = 'No se pudo iniciar con Google: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> createProfile(User user, String displayName) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final doc = await ref.get();
    if (!doc.exists) {
      await ref.set({
        'name': displayName,
        'email': user.email ?? '',
        'role': 'employee',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  String authMessage(String code) => switch (code) {
        'email-already-in-use' => 'Ese correo ya está registrado.',
        'invalid-email' => 'El correo no es válido.',
        'weak-password' => 'La contraseña es demasiado sencilla.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Correo o contraseña incorrectos.',
        'network-request-failed' => 'Revisa tu conexión a internet.',
        'operation-not-allowed' => 'Activa este método en Firebase Authentication.',
        _ => 'Error de acceso ($code).',
      };

  @override
  void dispose() { email.dispose(); password.dispose(); name.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.layers_rounded, color: accent, size: 58),
                      const SizedBox(height: 12),
                      const Text('VK Desk', textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(register ? 'Crear cuenta de empleado' : 'Inicia sesión para continuar', textAlign: TextAlign.center),
                      const SizedBox(height: 24),
                      if (register) ...[
                        TextField(controller: name, textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'Nombre del empleado', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person_outline))),
                        const SizedBox(height: 12),
                      ],
                      TextField(controller: email, keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Correo electrónico', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email_outlined))),
                      const SizedBox(height: 12),
                      TextField(controller: password, obscureText: hidePassword,
                        decoration: InputDecoration(labelText: 'Contraseña', border: const OutlineInputBorder(), prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword), icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off)))),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(error!, style: const TextStyle(color: Colors.redAccent)),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(onPressed: busy ? null : submit,
                        child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(register ? 'Crear cuenta' : 'Iniciar sesión')),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(onPressed: busy ? null : signInGoogle,
                        icon: const Icon(Icons.g_mobiledata, size: 28), label: const Text('Continuar con Google')),
                      TextButton(onPressed: busy ? null : () => setState(() { register = !register; error = null; }),
                        child: Text(register ? 'Ya tengo cuenta · Iniciar sesión' : 'Crear cuenta nueva')),
                      const SizedBox(height: 8),
                      const Text('Versión beta de pruebas', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white54)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  final db = FirebaseFirestore.instance;
  User get user => FirebaseAuth.instance.currentUser!;

  Future<void> addOrder() async {
    final client = TextEditingController();
    final description = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo pedido'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: client, decoration: const InputDecoration(labelText: 'Nombre del cliente')),
          TextField(controller: description, decoration: const InputDecoration(labelText: 'Descripción del trabajo')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (ok == true && client.text.trim().isNotEmpty) {
      await db.collection('orders').add({
        'client': client.text.trim(), 'description': description.text.trim(),
        'status': 'Sin diseñador', 'designerUid': '', 'createdBy': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pedido guardado.')));
    }
    client.dispose(); description.dispose();
  }

  Future<void> claim(String id) async {
    final ref = db.collection('orders').doc(id);
    await db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data()?['status'] != 'Sin diseñador') {
        throw Exception('Este pedido ya fue tomado.');
      }
      tx.update(ref, {
        'status': 'En diseño', 'designerUid': user.uid,
        'designerName': user.displayName ?? user.email ?? 'Diseñador',
        'claimedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [dashboard(), orders(), design(), sales(), profile()];
    return Scaffold(
      appBar: AppBar(title: const Text('VK Desk', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [IconButton(tooltip: 'Cerrar sesión', onPressed: () async {
          await GoogleSignIn().signOut(); await FirebaseAuth.instance.signOut();
        }, icon: const Icon(Icons.logout))]),
      body: SafeArea(child: pages[tab]),
      floatingActionButton: tab == 1 ? FloatingActionButton.extended(onPressed: addOrder, icon: const Icon(Icons.add), label: const Text('Nuevo pedido')) : null,
      bottomNavigationBar: NavigationBar(backgroundColor: panel, selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Pedidos'),
          NavigationDestination(icon: Icon(Icons.design_services_outlined), label: 'Diseño'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Ventas'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Cuenta'),
        ]),
    );
  }

  Widget heading(String title, String subtitle) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      Text(subtitle, style: const TextStyle(color: Colors.white60)),
    ]),
  );

  Widget dashboard() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: db.collection('orders').snapshots(),
    builder: (context, snapshot) {
      final docs = snapshot.data?.docs ?? [];
      if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
      return ListView(children: [
        heading('Panel principal', 'Información sincronizada con Firebase'),
        Card(child: ListTile(leading: const Icon(Icons.assignment, color: accent), title: const Text('Pedidos registrados'), trailing: Text('${docs.length}'))),
        Card(child: ListTile(leading: const Icon(Icons.palette, color: accent), title: const Text('En diseño'), trailing: Text('${docs.where((d) => d.data()['status'] == 'En diseño').length}'))),
        Card(child: ListTile(leading: const Icon(Icons.check_circle, color: accent), title: const Text('Diseños terminados'), trailing: Text('${docs.where((d) => d.data()['status'] == 'Diseño terminado').length}'))),
        heading('Tu cuenta', user.displayName ?? user.email ?? ''),
      ]);
    },
  );

  Widget orders() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: db.collection('orders').orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final docs = snapshot.data!.docs;
      return ListView(children: [
        heading('Pedidos', 'Pedidos compartidos entre usuarios'),
        if (docs.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Todavía no hay pedidos. Pulsa “Nuevo pedido” para crear uno.')),
        ...docs.map((doc) {
          final data = doc.data();
          return Card(child: ListTile(
            leading: const Icon(Icons.shopping_bag_outlined, color: accent),
            title: Text(data['client'] ?? 'Cliente'),
            subtitle: Text('${data['description'] ?? ''}\n${data['status'] ?? ''}'),
            isThreeLine: true,
          ));
        }),
      ]);
    },
  );

  Widget design() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: db.collection('orders').orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final docs = snapshot.data!.docs;
      return ListView(children: [
        heading('Centro de Diseño', 'Los pedidos se actualizan entre dispositivos'),
        ...docs.map((doc) {
          final data = doc.data();
          final available = data['status'] == 'Sin diseñador';
          return Card(child: ListTile(
            title: Text('Pedido · ${data['client'] ?? 'Cliente'}'),
            subtitle: Text('${data['description'] ?? ''}\n${data['status'] ?? ''}'),
            isThreeLine: true,
            trailing: available ? FilledButton(
              onPressed: () => claim(doc.id).catchError((e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
              }), child: const Text('Hacer diseño')) : const Icon(Icons.lock_outline),
          ));
        }),
      ]);
    },
  );

  Widget sales() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: db.collection('sales').snapshots(),
    builder: (context, snapshot) {
      final docs = snapshot.data?.docs ?? [];
      double total = 0;
      for (final doc in docs) { total += ((doc.data()['total'] as num?) ?? 0).toDouble(); }
      return ListView(children: [
        heading('Ventas y estadísticas', 'Resumen básico de ventas guardadas'),
        Card(child: ListTile(leading: const Icon(Icons.attach_money, color: accent), title: const Text('Ventas registradas'), trailing: Text('${docs.length}'))),
        Card(child: ListTile(leading: const Icon(Icons.trending_up, color: accent), title: const Text('Ingresos acumulados'), trailing: Text('\$${total.toStringAsFixed(2)}'))),
        const Padding(padding: EdgeInsets.all(18), child: Text('Esta beta todavía no incluye caja completa ni estadísticas anuales por producto.')),
      ]);
    },
  );

  Widget profile() => FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    future: db.collection('users').doc(user.uid).get(),
    builder: (context, snapshot) {
      final data = snapshot.data?.data() ?? {};
      return ListView(children: [
        heading('Mi cuenta', 'Sesión activa'),
        Card(child: ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(data['name'] ?? user.displayName ?? 'Empleado'), subtitle: Text(user.email ?? ''))),
        Card(child: ListTile(title: const Text('Rol'), subtitle: Text(data['role'] ?? 'employee'))),
        const Padding(padding: EdgeInsets.all(18), child: Text('Versión beta: usa únicamente cuentas y datos de prueba.')),
      ]);
    },
  );
}
