import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() {
  runApp(const MyApp());
}

class Tarefa {
  String titulo;
  bool concluida;

  Tarefa({required this.titulo, this.concluida = false});

  Map<String, dynamic> toJson() =>
      {'titulo': titulo, 'concluida': concluida};

  factory Tarefa.fromJson(Map<String, dynamic> json) =>
      Tarefa(titulo: json['titulo'], concluida: json['concluida']);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'To-Do Pro',
      themeMode: ThemeMode.dark,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF2979FF),
          secondary: Colors.blueAccent,
          surface: Color(0xFF1E1E1E),
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: const HomePage(),
    );
  }
}

enum Filtro { todas, pendentes, concluidas }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final controller = TextEditingController();
  List<Tarefa> tarefas = [];
  Filtro filtroAtual = Filtro.todas;

  @override
  void initState() {
    super.initState();
    carregarTarefas();
  }

  Future<void> salvarTarefas() async {
    final prefs = await SharedPreferences.getInstance();
    final data = tarefas.map((t) => jsonEncode(t.toJson())).toList();
    await prefs.setStringList('tarefas', data);
  }

  Future<void> carregarTarefas() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList('tarefas');

    if (data != null) {
      setState(() {
        tarefas =
            data.map((e) => Tarefa.fromJson(jsonDecode(e))).toList();
      });
    }
  }

  void adicionarTarefa() {
    if (controller.text.trim().isEmpty) return;

    setState(() {
      tarefas.add(Tarefa(titulo: controller.text.trim()));
    });

    controller.clear();
    salvarTarefas();
  }

  void removerTarefa(int index) {
    final removida = tarefas[index];

    setState(() {
      tarefas.removeAt(index);
    });

    salvarTarefas();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Removida: ${removida.titulo}")),
    );
  }

  void toggleTarefa(int index, bool? value) {
    setState(() {
      tarefas[index].concluida = value ?? false;
    });
    salvarTarefas();
  }

  void editarTarefa(int index) {
    final editController =
        TextEditingController(text: tarefas[index].titulo);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("Editar tarefa"),
        content: TextField(
          controller: editController,
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            child: const Text("Cancelar"),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            child: const Text("Salvar"),
            onPressed: () {
              setState(() {
                tarefas[index].titulo = editController.text.trim();
              });
              salvarTarefas();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  List<Tarefa> get tarefasFiltradas {
    switch (filtroAtual) {
      case Filtro.pendentes:
        return tarefas.where((t) => !t.concluida).toList();
      case Filtro.concluidas:
        return tarefas.where((t) => t.concluida).toList();
      default:
        return tarefas;
    }
  }

  int get total => tarefas.length;
  int get concluidas => tarefas.where((t) => t.concluida).length;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.of(context).size.width;

    if (largura < 600) return _mobileLayout();
    if (largura < 1000) return _tabletLayout();
    return _desktopLayout();
  }

  // 📱 MOBILE
  Widget _mobileLayout() {
    return Scaffold(
      appBar: AppBar(
        title: const Text("To-Do Pro"),
        backgroundColor: Colors.transparent,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: adicionarTarefa,
        backgroundColor: const Color(0xFF2979FF),
        child: const Icon(Icons.add, color: Colors.black),
      ),
      body: Column(
        children: [
          _buildInput(),
          _buildInfo(),
          Expanded(child: _buildLista()),
        ],
      ),
    );
  }

  // 📲 TABLET
  Widget _tabletLayout() {
    return Scaffold(
      appBar: AppBar(title: const Text("To-Do Pro")),
      body: Row(
        children: [
          Expanded(child: _buildLista()),
          SizedBox(width: 300, child: _buildPainel()),
        ],
      ),
    );
  }

  // 💻 DESKTOP
  Widget _desktopLayout() {
    return Scaffold(
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(child: _buildLista()),
          SizedBox(width: 300, child: _buildPainel()),
        ],
      ),
    );
  }

  Widget _buildInput() {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: "Digite uma tarefa...",
          hintStyle: const TextStyle(color: Colors.grey),
          prefixIcon:
              const Icon(Icons.edit, color: Color.fromARGB(255, 0, 0, 0)),
          filled: true,
          fillColor: const Color(0xFF2A2A2A),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
        ),
        onSubmitted: (_) => adicionarTarefa(),
      ),
    );
  }

  Widget _buildInfo() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          Text(
            "Total: $total | Concluídas: $concluidas",
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              filtroBtn("Todas", Filtro.todas),
              filtroBtn("Pendentes", Filtro.pendentes),
              filtroBtn("Concluídas", Filtro.concluidas),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLista() {
    return tarefasFiltradas.isEmpty
        ? const Center(
            child: Text("Nada aqui 👀",
                style: TextStyle(color: Colors.white54)),
          )
        : ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: tarefasFiltradas.length,
            itemBuilder: (context, index) {
              final tarefa = tarefasFiltradas[index];
              final realIndex = tarefas.indexOf(tarefa);

              return Dismissible(
                key: Key(tarefa.titulo + index.toString()),
                onDismissed: (_) => removerTarefa(realIndex),
                background: Container(color: Colors.red),
                child: Card(
                  color: const Color(0xFF2A2A2A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: ListTile(
                    onLongPress: () => editarTarefa(realIndex),
                    leading: Checkbox(
                      value: tarefa.concluida,
                      activeColor: const Color(0xFF2979FF),
                      checkColor: const Color.fromARGB(255, 255, 255, 255),
                      onChanged: (v) =>
                          toggleTarefa(realIndex, v),
                    ),
                    title: Text(
                      tarefa.titulo,
                      style: TextStyle(
                        color: tarefa.concluida
                            ? Colors.grey
                            : Colors.white,
                        decoration: tarefa.concluida
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
  }

  Widget _buildPainel() {
    return Container(
      padding: const EdgeInsets.all(20),
      color: const Color(0xFF1E1E1E),
      child: Column(
        children: [
          const Text("Resumo",
              style: TextStyle(color: Colors.white)),
          Text("Total: $total",
              style: const TextStyle(color: Colors.white70)),
          Text("Concluídas: $concluidas",
              style: const TextStyle(color: Colors.white70)),
          _buildInput(),
          _buildInfo(),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 200,
      color: const Color(0xFF121212),
      child: Column(
        children: [
          const SizedBox(height: 40),
          _menuItem("Todas", Filtro.todas),
          _menuItem("Pendentes", Filtro.pendentes),
          _menuItem("Concluídas", Filtro.concluidas),
        ],
      ),
    );
  }

  Widget _menuItem(String texto, Filtro filtro) {
    return ListTile(
      title: Text(texto,
          style: const TextStyle(color: Colors.white)),
      onTap: () => setState(() => filtroAtual = filtro),
    );
  }

  Widget filtroBtn(String texto, Filtro filtro) {
    final ativo = filtroAtual == filtro;

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: ativo
            ? const Color.fromARGB(255, 0, 0, 0)
            : Colors.grey[800],
      ),
      onPressed: () => setState(() => filtroAtual = filtro),
      child: Text(texto),
    );
  }
}