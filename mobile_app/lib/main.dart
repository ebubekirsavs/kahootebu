import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

const ink = Color(0xFF17182D);
const purple = Color(0xFF6552E8);
const red = Color(0xFFF06464);
const blue = Color(0xFF4C84DF);
const yellow = Color(0xFFFFC84A);
const green = Color(0xFF34B989);

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bilgi Yarışı',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: purple),
        scaffoldBackgroundColor: const Color(0xFFF7F7FB),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final server = TextEditingController(
    text: 'https://bilgi-yarisi.onrender.com',
  );
  final pin = TextEditingController();
  final name = TextEditingController();
  io.Socket? socket;
  String error = '';

  void join() {
    if (server.text.trim().isEmpty ||
        pin.text.trim().isEmpty ||
        name.text.trim().isEmpty) {
      setState(() => error = 'Sunucu, PIN ve isim bilgilerini doldur');
      return;
    }

    socket?.dispose();
    socket = io.io(
      server.text.trim(),
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );
    socket!.onConnect(
      (_) => socket!.emit('joinRoom', {
        'pin': pin.text.trim(),
        'name': name.text.trim(),
      }),
    );
    socket!.onConnectError(
      (_) => setState(() => error = 'Sunucuya bağlanılamadı'),
    );
    socket!.on(
      'joinError',
      (message) => setState(() => error = message.toString()),
    );
    socket!.on('joined', (data) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PlayerGame(
            socket: socket!,
            pin: data['pin'].toString(),
            name: data['name'].toString(),
          ),
        ),
      );
    });
    socket!.connect();
  }

  void createRoom() {
    if (server.text.trim().isEmpty) {
      setState(() => error = 'Oyun sunucusu adresini gir');
      return;
    }

    socket?.dispose();
    socket = io.io(
      server.text.trim(),
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );
    socket!.onConnect((_) => socket!.emit('createRoom'));
    socket!.onConnectError(
      (_) => setState(() => error = 'Sunucuya bağlanılamadı'),
    );
    socket!.on('roomCreated', (data) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              HostGame(socket: socket!, pin: data['pin'].toString()),
        ),
      );
    });
    socket!.connect();
  }

  @override
  void dispose() {
    server.dispose();
    pin.dispose();
    name.dispose();
    socket?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 470),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    size: 64,
                    color: purple,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Bilgi Yarışı',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: server,
                    decoration: const InputDecoration(
                      labelText: 'Oyun sunucusu',
                      hintText: 'https://site-adresin.com',
                      filled: true,
                      border: OutlineInputBorder(),
                    ),
                    autocorrect: false,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: pin,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      labelText: 'Oyun PIN',
                      filled: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: name,
                    maxLength: 16,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      labelText: 'Oyuncu adı',
                      filled: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: createRoom,
                    style: FilledButton.styleFrom(
                      backgroundColor: ink,
                      minimumSize: const Size.fromHeight(56),
                    ),
                    child: const Text('Oyun oluştur'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: join,
                    style: FilledButton.styleFrom(
                      backgroundColor: purple,
                      minimumSize: const Size.fromHeight(56),
                    ),
                    child: const Text('Oyuna katıl'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HostGame extends StatefulWidget {
  const HostGame({super.key, required this.socket, required this.pin});
  final io.Socket socket;
  final String pin;

  @override
  State<HostGame> createState() => _HostGameState();
}

class _HostGameState extends State<HostGame> {
  List<dynamic> players = [];
  Map<String, dynamic>? question;
  Map<String, dynamic>? result;
  Map<String, dynamic>? finished;

  @override
  void initState() {
    super.initState();
    widget.socket.on(
      'roomState',
      (data) =>
          setState(() => players = List<dynamic>.from(data['players'] ?? [])),
    );
    widget.socket.on(
      'question',
      (data) => setState(() {
        question = Map<String, dynamic>.from(data);
        result = null;
      }),
    );
    widget.socket.on(
      'result',
      (data) => setState(() {
        result = Map<String, dynamic>.from(data);
        question = null;
      }),
    );
    widget.socket.on(
      'finished',
      (data) => setState(() => finished = Map<String, dynamic>.from(data)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (finished != null) {
      final ranked = List<dynamic>.from(finished!['players'] ?? []);
      return Scaffold(
        appBar: AppBar(title: const Text('Oyun bitti')),
        body: rankedList(ranked),
      );
    }

    if (result != null) {
      final ranked = List<dynamic>.from(result!['players'] ?? []);
      return Scaffold(
        appBar: AppBar(title: const Text('Sonuçlar'), centerTitle: true),
        body: Column(
          children: [
            Expanded(child: rankedList(ranked)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                onPressed: () =>
                    widget.socket.emit('nextQuestion', {'pin': widget.pin}),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                child: const Text('Sıradaki soru'),
              ),
            ),
          ],
        ),
      );
    }

    if (question != null) {
      final answers = List<String>.from(question!['answers']);
      return Scaffold(
        appBar: AppBar(
          title: Text('${question!['index'] + 1} / ${question!['total']}'),
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                question!['text'].toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.25,
                  children: List.generate(
                    answers.length,
                    (i) => answerTile(answers[i], i, () {}),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: FilledButton(
                  onPressed: () =>
                      widget.socket.emit('nextQuestion', {'pin': widget.pin}),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  child: const Text('Sonuçları göster'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('PIN ${widget.pin}'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'KATILIM PIN',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              widget.pin,
              style: const TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.w900,
                color: ink,
              ),
            ),
            Expanded(
              child: players.isEmpty
                  ? const Center(child: Text('Oyuncu bekleniyor'))
                  : rankedList(players),
            ),
            FilledButton(
              onPressed: players.isEmpty
                  ? null
                  : () => widget.socket.emit('startGame', {'pin': widget.pin}),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              child: const Text('Oyunu başlat'),
            ),
          ],
        ),
      ),
    );
  }

  Widget rankedList(List<dynamic> ranked) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: List.generate(
        ranked.length,
        (i) => Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(ranked[i]['name'].toString()),
            trailing: Text('${ranked[i]['score'] ?? 0} puan'),
          ),
        ),
      ),
    );
  }
}

class PlayerGame extends StatefulWidget {
  const PlayerGame({
    super.key,
    required this.socket,
    required this.pin,
    required this.name,
  });
  final io.Socket socket;
  final String pin;
  final String name;

  @override
  State<PlayerGame> createState() => _PlayerGameState();
}

class _PlayerGameState extends State<PlayerGame> {
  Map<String, dynamic>? question;
  Map<String, dynamic>? result;
  Map<String, dynamic>? finished;
  int? selected;
  String feedback = '';

  @override
  void initState() {
    super.initState();
    widget.socket.on(
      'question',
      (data) => setState(() {
        question = Map<String, dynamic>.from(data);
        selected = null;
        feedback = '';
        result = null;
      }),
    );
    widget.socket.on(
      'answerSubmitted',
      (data) => setState(
        () => feedback = data['correct'] == true ? 'Doğru!' : 'Yanlış',
      ),
    );
    widget.socket.on(
      'result',
      (data) => setState(() {
        result = Map<String, dynamic>.from(data);
        question = null;
      }),
    );
    widget.socket.on(
      'finished',
      (data) => setState(() => finished = Map<String, dynamic>.from(data)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (finished != null) {
      final ranked = List<dynamic>.from(finished!['players'] ?? []);
      final rank = ranked.indexWhere((p) => p['name'] == widget.name) + 1;
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_rounded, size: 80, color: yellow),
              const SizedBox(height: 16),
              Text(
                rank == 1 ? 'Birincilik!' : '$rank. oldun',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Text('Oyun tamamlandı'),
            ],
          ),
        ),
      );
    }

    if (question != null) {
      final answers = List<String>.from(question!['answers']);
      return Scaffold(
        appBar: AppBar(
          title: Text('${question!['index'] + 1} / ${question!['total']}'),
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                question!['text'].toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.25,
                  children: List.generate(
                    answers.length,
                    (i) => answerTile(answers[i], i, () {
                      if (selected != null) return;
                      setState(() => selected = i);
                      widget.socket.emit('submitAnswer', {
                        'pin': widget.pin,
                        'answerIndex': i,
                        'elapsed': 2.0,
                      });
                    }),
                  ),
                ),
              ),
              if (feedback.isNotEmpty)
                Text(
                  feedback,
                  style: TextStyle(
                    fontSize: 28,
                    color: feedback == 'Doğru!' ? green : red,
                    fontWeight: FontWeight.w900,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (result != null) {
      final ranked = List<dynamic>.from(result!['players'] ?? []);
      return Scaffold(
        appBar: AppBar(title: const Text('Sonuçlar'), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: List.generate(
            ranked.length,
            (i) => Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(ranked[i]['name'].toString()),
                trailing: Text('${ranked[i]['score']} puan'),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_rounded, size: 64, color: purple),
              const SizedBox(height: 18),
              const Text(
                'Hazır mısın?',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text('${widget.name} olarak katıldın'),
              Text('PIN ${widget.pin}'),
            ],
          ),
        ),
      ),
    );
  }
}

Widget answerTile(String text, int index, VoidCallback onTap) {
  final colors = [red, blue, yellow, green];
  final labels = ['A', 'B', 'C', 'D'];
  return Material(
    color: colors[index],
    borderRadius: BorderRadius.circular(8),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            '${labels[index]}  $text',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: index == 2 ? ink : Colors.white,
            ),
          ),
        ),
      ),
    ),
  );
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      // This call to setState tells the Flutter framework that something has
      // changed in this State, which causes it to rerun the build method below
      // so that the display can reflect the updated values. If we changed
      // _counter without calling setState(), then the build method would not be
      // called again, and so nothing would appear to happen.
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
      appBar: AppBar(
        // TRY THIS: Try changing the color here to a specific color (to
        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
        // change color while the other colors stay the same.
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
        title: Text(widget.title),
      ),
      body: Center(
        // Center is a layout widget. It takes a single child and positions it
        // in the middle of the parent.
        child: Column(
          // Column is also a layout widget. It takes a list of children and
          // arranges them vertically. By default, it sizes itself to fit its
          // children horizontally, and tries to be as tall as its parent.
          //
          // Column has various properties to control how it sizes itself and
          // how it positions its children. Here we use mainAxisAlignment to
          // center the children vertically; the main axis here is the vertical
          // axis because Columns are vertical (the cross axis would be
          // horizontal).
          //
          // TRY THIS: Invoke "debug painting" (choose the "Toggle Debug Paint"
          // action in the IDE, or press "p" in the console), to see the
          // wireframe for each widget.
          mainAxisAlignment: .center,
          children: [
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
