import 'package:flutter/material.dart';

class OpenSessionDialog extends StatefulWidget {
  final double initialCash;
  const OpenSessionDialog({super.key, required this.initialCash});

  @override
  State<OpenSessionDialog> createState() => _OpenSessionDialogState();

  static Future<double?> show(BuildContext context, double initialCash) {
    return showDialog<double>(
      context: context,
      barrierDismissible: false,
      builder: (context) => OpenSessionDialog(initialCash: initialCash),
    );
  }
}

class _OpenSessionDialogState extends State<OpenSessionDialog> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialCash.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryAmber = Color(0xFFD4A373);
    
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: EdgeInsets.zero,
      contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      title: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: primaryAmber,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.storefront, color: Colors.white),
            const SizedBox(width: 12),
            const Text(
              'Buka Kasir',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Konfirmasi Modal Awal',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Masukkan jumlah uang tunai yang ada di laci kasir saat ini.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: primaryAmber),
            decoration: InputDecoration(
              prefixText: 'Rp ',
              labelText: 'Uang Tunai di Kasir',
              labelStyle: const TextStyle(color: Colors.grey, fontSize: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primaryAmber, width: 2),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('BATAL', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryAmber,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            final val = double.tryParse(_controller.text) ?? 0;
            Navigator.pop(context, val);
          },
          child: const Text('BUKA SESI', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
