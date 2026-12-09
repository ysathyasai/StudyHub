import 'package:flutter/material.dart';
import 'package:studyhub/models/note_model.dart';
import 'package:studyhub/services/note_service.dart';
import 'package:studyhub/services/auth_service.dart';
import 'package:studyhub/screens/notes/note_editor_screen.dart';

class NotesScreen extends StatefulWidget {
  final Stream<List<NoteModel>>? notesStream;

  const NotesScreen({super.key, this.notesStream});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _searchController = TextEditingController();
  late final Stream<List<NoteModel>> _ownerNotes = _loadNotes();
  bool _isSearching = false;

  static Stream<List<NoteModel>> _loadNotes() async* {
    final user = await AuthService().getCurrentUser();
    if (user == null) {
      yield const <NoteModel>[];
    } else {
      yield* NoteService().getNotesStream(user.uid);
    }
  }

  void _clearSearch() => setState(_searchController.clear);

  void _closeSearch() {
    setState(() {
      _searchController.clear();
      _isSearching = false;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            _isSearching
                ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search notes',
                    border: InputBorder.none,
                    suffixIcon:
                        _searchController.text.isEmpty
                            ? null
                            : IconButton(
                              onPressed: _clearSearch,
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.clear),
                            ),
                  ),
                )
                : const Text('Notes'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            tooltip: _isSearching ? 'Close search' : 'Search notes',
            onPressed:
                _isSearching
                    ? _closeSearch
                    : () => setState(() => _isSearching = true),
          ),
        ],
      ),
      body: StreamBuilder<List<NoteModel>>(
        stream: widget.notesStream ?? _ownerNotes,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final notes = snapshot.data ?? const <NoteModel>[];
          final query = _searchController.text.trim().toLowerCase();
          final visibleNotes =
              query.isEmpty
                  ? notes
                  : notes
                      .where(
                        (note) =>
                            note.title.toLowerCase().contains(query) ||
                            note.content.toLowerCase().contains(query) ||
                            note.tags.any(
                              (tag) => tag.toLowerCase().contains(query),
                            ),
                      )
                      .toList(growable: false);

          if (notes.isNotEmpty && visibleNotes.isEmpty) {
            return const Center(child: Text('No matching notes'));
          }

          return notes.isEmpty
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.note_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No notes yet',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap + to create your first note',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
              )
              : ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: visibleNotes.length,
                itemBuilder: (context, index) {
                  final note = visibleNotes[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NoteEditorScreen(note: note),
                            ),
                          ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.outline.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    note.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                if (note.isFavorite)
                                  const Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                    size: 20,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              note.content,
                              style: Theme.of(
                                context,
                              ).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (note.tags.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                children:
                                    note.tags
                                        .take(3)
                                        .map(
                                          (tag) => Chip(
                                            label: Text(tag),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 0,
                                            ),
                                            labelStyle:
                                                Theme.of(
                                                  context,
                                                ).textTheme.bodySmall,
                                          ),
                                        )
                                        .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NoteEditorScreen()),
            ),
        child: const Icon(Icons.add),
      ),
    );
  }
}
