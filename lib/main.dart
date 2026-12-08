
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://axsgjdhmxwmipqqxhvlf.supabase.co',
    publishableKey: 'sb_publishable_4VzF-3lyLpgZBO3JZ9_v-w_r_xmCXtv',
  );

  runApp(const KisLicit());
}

final db = Supabase.instance.client;

class KisLicit extends StatelessWidget {
  const KisLicit({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KisLicit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.green,
        scaffoldBackgroundColor: const Color(0xFF101010),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;

  Future<void> login(bool register) async {
    setState(() => loading = true);

    try {
      if (register) {
        final result = await db.auth.signUp(
          email: email.text.trim(),
          password: password.text,
        );

        if (result.session == null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ellenőrizd az e-mail-fiókodat!'),
            ),
          );
          return;
        }
      } else {
        await db.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const AuctionPage(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.gavel,
                  size: 85,
                  color: Colors.greenAccent,
                ),
                const Text(
                  'KisLicit',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.bold,
                    color: Colors.greenAccent,
                  ),
                ),
                const Text('Licitálj! Nyerj! Spórolj!'),
                const SizedBox(height: 35),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'E-mail-cím',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Jelszó',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: loading ? null : () => login(false),
                  child: const Text('Bejelentkezés'),
                ),
                TextButton(
                  onPressed: loading ? null : () => login(true),
                  child: const Text('Regisztráció'),
                ),
                if (loading)
                  const CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuctionPage extends StatefulWidget {
  const AuctionPage({super.key});

  @override
  State<AuctionPage> createState() => _AuctionPageState();
}

class _AuctionPageState extends State<AuctionPage> {
  Future<List<Map<String, dynamic>>> loadAuctions() async {
    return await db
        .from('auctions')
        .select('*, products(*)');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KisLicit'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {}),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await db.auth.signOut();
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const LoginPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder(
        future: loadAuctions(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Hiba: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final auctions = snapshot.data!;

          if (auctions.isEmpty) {
            return const Center(
              child: Text('Jelenleg nincs elérhető aukció.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: auctions.length,
            itemBuilder: (context, index) {
              final a = auctions[index];
              final p = a['products'];

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.gavel,
                        size: 45,
                        color: Colors.greenAccent,
                      ),
                      Text(
                        p?['name'] ?? 'Termék',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        p?['description'] ?? '',
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${a['current_price']} Ft',
                        style: const TextStyle(
                          fontSize: 32,
                          color: Colors.greenAccent,
                        ),
                      ),
                      Text(
                        a['status'] == 'active'
                            ? 'Élő aukció'
                            : a['status'] == 'pending'
                                ? 'Hamarosan indul'
                                : 'Lezárva',
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
