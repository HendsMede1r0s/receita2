import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';

/// Uma extensão/subclasse de ValueNotifier que adiciona suporte a Undo e Redo.
class UndoRedoNotifier<T> extends ValueNotifier<T> {
  final List<T> _undoStack = [];
  final List<T> _redoStack = [];
  final int maxHistory;

  UndoRedoNotifier(T value, {this.maxHistory = 10}) : super(value);

  /// Sobrescrevemos o setter do valor para capturar as mudanças no histórico.
  @override
  set value(T newValue) {
    // Se o valor não mudou, não fazemos nada (evita duplicados no histórico)
    if (super.value == newValue) return;

    // Adiciona o valor atual ao histórico de desfazer antes de aplicar o novo
    _undoStack.add(super.value);
    
    // Limita o tamanho do histórico para evitar estouro de memória
    if (_undoStack.length > maxHistory) {
      _undoStack.removeAt(0);
    }

    // Sempre que um novo valor é definido diretamente, a pilha de refazer é limpa
    _redoStack.clear();

    super.value = newValue;
  }

  /// Verifica se é possível desfazer
  bool get canUndo => _undoStack.isNotEmpty;

  /// Verifica se é possível refazer
  bool get canRedo => _redoStack.isNotEmpty;

  /// Desfaz a última alteração
  void undo() {
    if (!canUndo) return;

    // Remove o último estado do passado e coloca o estado atual no futuro
    final previous = _undoStack.removeLast();
    _redoStack.add(super.value);

    // Atualiza o valor sem passar pelo setter customizado (usando super.value)
    // para não estragar as pilhas de histórico
    super.value = previous;
    notifyListeners();
  }

  /// Refaz a última alteração desfeita
  void redo() {
    if (!canRedo) return;

    // Remove o último estado do futuro e coloca o estado atual no passado
    final next = _redoStack.removeLast();
    _undoStack.add(super.value);

    super.value = next;
    notifyListeners();
  }

  /// Limpa todo o histórico
  void clearHistory() {
    _undoStack.clear();
    _redoStack.clear();
  }
}




void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: CounterScreen());
  }
}

class CounterScreen extends StatefulWidget {
  const CounterScreen({super.key});

  @override
  State<CounterScreen> createState() => _CounterScreenState();
}

class _CounterScreenState extends State<CounterScreen> {
  // Inicializa o nosso Notifier customizado
  late final UndoRedoNotifier<int> _counter;

  @override
  void initState() {
    _counter = UndoRedoNotifier<int>(0, maxHistory: 10);
    super.initState();
  }

  @override
  void dispose() {
    _counter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Undo/Redo Notifier')),
      body: Center(
        child: ValueListenableBuilder<int>(
          valueListenable: _counter,
          builder: (context, value, child) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Valor Atual: $value', style: const TextStyle(fontSize: 24)),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Botão Desfazer
                    IconButton(
                      icon: const Icon(Icons.undo),
                      onPressed: _counter.canUndo ? () => setState(() => _counter.undo()) : null,
                    ),
                    // Botão Refazer
                    IconButton(
                      icon: const Icon(Icons.redo),
                      onPressed: _counter.canRedo ? () => setState(() => _counter.redo()) : null,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        // Incrementa o valor (o setter customizado vai salvar o histórico automaticamente)
        onPressed: () => _counter.value++,
        child: const Icon(Icons.add),
      ),
    );
  }
}