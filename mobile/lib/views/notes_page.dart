
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/note_controller.dart';
import '../models/note_model.dart';

class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final NoteController controller = Get.put(NoteController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Lokal'),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.notes.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value.isNotEmpty &&
            controller.notes.isEmpty) {
          return Center(
            child: Text(controller.errorMessage.value),
          );
        }

        if (controller.notes.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.note_alt_outlined,
                  size: 72,
                  color: Colors.grey,
                ),
                SizedBox(height: 12),
                Text(
                  'Belum ada catatan',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text('Tekan tombol + untuk membuat catatan.'),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.loadNotes,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: controller.notes.length,
            itemBuilder: (context, index) {
              final note = controller.notes[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  title: Text(
                    note.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.content,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          DateFormat('dd MMM yyyy, HH:mm')
                              .format(note.updatedAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showNoteDialog(
                          context,
                          controller,
                          note: note,
                        );
                      } else if (value == 'delete') {
                        _confirmDelete(
                          context,
                          controller,
                          note,
                        );
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Hapus'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  onTap: () => _showNoteDialog(
                    context,
                    controller,
                    note: note,
                  ),
                ),
              );
            },
          ),
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showNoteDialog(context, controller),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Catatan'),
      ),
    );
  }

  // Dialog untuk menambah atau mengedit catatan.
  void _showNoteDialog(
    BuildContext context,
    NoteController controller, {
    NoteModel? note,
  }) {
    final titleController = TextEditingController(
      text: note?.title ?? '',
    );
    final contentController = TextEditingController(
      text: note?.content ?? '',
    );

    final isEdit = note != null;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isEdit ? 'Edit Catatan' : 'Catatan Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Judul catatan',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contentController,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Isi catatan',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final title = titleController.text.trim();
                final content = contentController.text.trim();

                if (title.isEmpty || content.isEmpty) {
                  Get.snackbar(
                    'Perhatian',
                    'Judul dan isi catatan wajib diisi.',
                  );
                  return;
                }

                bool success;

                if (isEdit) {
                  success = await controller.editNote(
                    note: note,
                    title: title,
                    content: content,
                  );
                } else {
                  success = await controller.addNote(
                    title: title,
                    content: content,
                  );
                }

                if (!dialogContext.mounted) return;

                if (success) {
                  Navigator.pop(dialogContext);
                  Get.snackbar(
                    'Berhasil',
                    isEdit
                        ? 'Catatan berhasil diperbarui.'
                        : 'Catatan berhasil ditambahkan.',
                  );
                } else {
                  Get.snackbar(
                    'Gagal',
                    controller.errorMessage.value,
                  );
                }
              },
              child: Text(isEdit ? 'Simpan' : 'Tambah'),
            ),
          ],
        );
      },
    ).then((_) {
      titleController.dispose();
      contentController.dispose();
    });
  }

  // Konfirmasi sebelum menghapus catatan.
  void _confirmDelete(
    BuildContext context,
    NoteController controller,
    NoteModel note,
  ) {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus Catatan?'),
        content: Text(
          'Apakah kamu yakin ingin menghapus "${note.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final success = await controller.removeNote(note.id!);

              if (success) {
                Get.back();
                Get.snackbar(
                  'Berhasil',
                  'Catatan berhasil dihapus.',
                );
              } else {
                Get.snackbar(
                  'Gagal',
                  controller.errorMessage.value,
                );
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}
