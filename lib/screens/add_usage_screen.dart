import 'package:flutter/material.dart';
import '../models/water_usage.dart';
import '../services/usage_repository.dart';

class AddUsageScreen extends StatefulWidget {
  final WaterUsage? usage;
  const AddUsageScreen({super.key, this.usage});
  @override
  State<AddUsageScreen> createState() => _AddUsageScreenState();
}

class _AddUsageScreenState extends State<AddUsageScreen> {
  final formKey = GlobalKey<FormState>();
  late TextEditingController amountController;
  late TextEditingController noteController;
  String category = 'shower';
  bool saving = false;

  final categories = ['shower', 'laundry', 'garden', 'kitchen'];

  String get amountLabel {
    switch (category) {
      case 'shower': case 'garden': return 'Duration (minutes)';
      case 'laundry': return 'Number of Loads';
      case 'kitchen': return 'Water Used (litres)';
      default: return 'Amount';
    }
  }

  @override
  void initState() {
    super.initState();
    category = widget.usage?.category ?? 'shower';
    String initial = '';
    final u = widget.usage;
    if (u is ShowerUsage) initial = u.minutes.toString();
    if (u is GardenUsage) initial = u.minutes.toString();
    if (u is LaundryUsage) initial = u.loads.toString();
    if (u is KitchenUsage) initial = u.measuredLitres.toString();
    amountController = TextEditingController(text: initial);
    noteController = TextEditingController(text: u?.note ?? '');
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);

    final id = widget.usage?.id ?? UsageRepository.instance.nextId();
    final date = widget.usage?.date ?? DateTime.now();
    final note = noteController.text;
    final value = double.parse(amountController.text);

    WaterUsage record;
    switch (category) {
      case 'shower': record = ShowerUsage(id, date, value.toInt(), note); break;
      case 'laundry': record = LaundryUsage(id, date, value.toInt(), note); break;
      case 'garden': record = GardenUsage(id, date, value.toInt(), note); break;
      case 'kitchen': default: record = KitchenUsage(id, date, value, note); break;
    }

    if (widget.usage != null) {
      await UsageRepository.instance.update(record);
    } else {
      await UsageRepository.instance.add(record);
    }

    if (!mounted) return;
    Navigator.pop(context, record);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.usage == null ? 'Add Water Usage' : 'Edit Water Usage')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: categories.map((item) => DropdownMenuItem(value: item, child: Text(item[0].toUpperCase() + item.substring(1)))).toList(),
                onChanged: (value) { if (value != null) { setState(() { category = value; amountController.clear(); }); } },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: amountController,
                keyboardType: category == 'kitchen' ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.number,
                decoration: InputDecoration(labelText: amountLabel),
                validator: (v) {
                  final val = double.tryParse(v ?? '');
                  if (val == null || val <= 0) return 'Enter a valid number > 0';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(controller: noteController, maxLines: 3, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
              const SizedBox(height: 25),
              ElevatedButton(
                onPressed: saving ? null : save,
                child: saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save Usage'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}