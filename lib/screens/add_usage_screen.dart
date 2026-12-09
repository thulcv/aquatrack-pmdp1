import 'package:flutter/material.dart';
import '../models/water_usage.dart';
import '../services/database_helper.dart';

class AddUsageScreen extends StatefulWidget {
  final WaterUsage? existing; // null = create, otherwise = edit
  const AddUsageScreen({super.key, this.existing});
  @override
  State<AddUsageScreen> createState() => _AddUsageScreenState();
}

class _AddUsageScreenState extends State<AddUsageScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _category;
  late DateTime _date;
  late final TextEditingController _qty;
  late final TextEditingController _note;
  bool _saving = false;

  static const _units = {
    'shower': 'minutes',
    'laundry': 'loads',
    'garden': 'minutes',
    'kitchen': 'litres',
  };

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _category = e?.category ?? 'shower';
    _date = e?.date ?? DateTime.now();
    _qty = TextEditingController(text: e == null ? '' : _fmt(e.quantity));
    _note = TextEditingController(text: e?.note ?? '');
  }

  @override
  void dispose() {
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = DatabaseHelper.instance;
      final householdId = widget.existing?.householdId ?? (await db.getDefaultHousehold()).id!;
      final usage = WaterUsage.build(
        category: _category,
        quantity: double.parse(_qty.text.trim()),
        id: widget.existing?.id,
        householdId: householdId,
        date: _date,
        note: _note.text.trim(),
      );
      if (widget.existing == null) {
        await db.insertUsage(usage); // CREATE
      } else {
        await db.updateUsage(usage); // UPDATE
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit Usage' : 'Add Usage')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _units.keys
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _qty,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Amount (${_units[_category]})'),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  if (n == null || n <= 0) return 'Enter a number greater than 0';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Date'),
                subtitle: Text(_date.toIso8601String().substring(0, 10)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _pickDate,
              ),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving...' : (editing ? 'Update' : 'Save')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}