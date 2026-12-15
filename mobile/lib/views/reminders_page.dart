
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/reminder_controller.dart';

class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ReminderController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengingat Menabung'),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.reminders.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.notifications_none,
                  size: 72,
                  color: Colors.grey,
                ),
                SizedBox(height: 12),
                Text(
                  'Belum ada pengingat',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text('Tambahkan jadwal menabung pertamamu.'),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.reminders.length,
          itemBuilder: (context, index) {
            final reminder = controller.reminders[index];

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.savings_outlined),
                ),
                title: Text(
                  reminder.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  DateFormat('dd MMM yyyy, HH:mm')
                      .format(reminder.scheduledAt),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: reminder.isActive,
                      onChanged: (value) async {
                        await controller.toggleReminder(
                          reminder.id,
                          value,
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      onPressed: () async {
                        await controller.deleteReminder(reminder.id);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showReminderDialog(context, controller),
        icon: const Icon(Icons.add_alarm),
        label: const Text('Tambah Pengingat'),
      ),
    );
  }

  void _showReminderDialog(
    BuildContext context,
    ReminderController controller,
  ) {
    final titleController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(
      const Duration(hours: 1),
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Pengingat Baru'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Judul pengingat',
                      hintText: 'Contoh: Menabung Rp20.000',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month),
                    title: const Text('Tanggal dan waktu'),
                    subtitle: Text(
                      DateFormat('dd MMM yyyy, HH:mm')
                          .format(selectedDate),
                    ),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365),
                        ),
                      );

                      if (date == null || !context.mounted) return;

                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(
                          selectedDate,
                        ),
                      );

                      if (time == null || !context.mounted) return;

                      setState(() {
                        selectedDate = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        );
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final title = titleController.text.trim();

                    if (title.isEmpty) {
                      Get.snackbar(
                        'Perhatian',
                        'Judul pengingat wajib diisi.',
                      );
                      return;
                    }

                    if (!selectedDate.isAfter(DateTime.now())) {
                      Get.snackbar(
                        'Perhatian',
                        'Pilih waktu yang akan datang.',
                      );
                      return;
                    }

                    try {
                      await controller.addReminder(
                        title: title,
                        scheduledAt: selectedDate,
                      );

                      if (!dialogContext.mounted) return;

                      Navigator.pop(dialogContext);

                      Get.snackbar(
                        'Berhasil',
                        'Pengingat berhasil ditambahkan.',
                      );
                    } catch (e) {
                      Get.snackbar(
                        'Gagal',
                        'Pengingat tidak berhasil diproses: $e',
                      );
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    ).then((_) => titleController.dispose());
  }
}
