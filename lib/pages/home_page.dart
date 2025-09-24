import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../note_model.dart';
import '../appwrite_service.dart';
import 'add_note_page.dart';
import 'edit_note_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Note> _items = [];
  bool _loading = true;
  late final RealtimeSubscription _sub;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await AppwriteService.I.init();
    await _load();
    _sub = AppwriteService.I.subscribeNotes(() async => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await AppwriteService.I.listNotes();
      setState(() => _items = data);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error cargando: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    try {
      _sub.close();
    } catch (e) {}
    super.dispose();
  }

  Future<void> _delete(Note n) async {
    try {
      await AppwriteService.I.deleteNote(n.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Notas'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 80),
                        const Icon(Icons.note_alt_outlined, size: 96),
                        const SizedBox(height: 12),
                        Center(child: Text('Sin notas', style: Theme.of(context).textTheme.titleMedium)),
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton.icon(
                            onPressed: () async {
                              await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddNotePage()));
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Crear la primera'),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final n = _items[i];
                        return Slidable(
                          key: ValueKey(n.id),
                          endActionPane: ActionPane(
                            motion: const DrawerMotion(),
                            children: [
                              SlidableAction(
                                onPressed: (_) async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text('Eliminar nota'),
                                      content: Text('¿Eliminar "${n.title}"?'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                                        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
                                      ],
                                    ),
                                  );
                                  if (ok == true) await _delete(n);
                                },
                                icon: Icons.delete_outline,
                                label: 'Borrar',
                                backgroundColor: Colors.red,
                              ),
                            ],
                          ),
                          child: Card(
                            child: ListTile(
                              title: Text(
                                n.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                n.content,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => EditNotePage(note: n)),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddNotePage()));
        },
        label: const Text('Nueva nota'),
        icon: const Icon(Icons.note_add),
      ),
    );
  }
}