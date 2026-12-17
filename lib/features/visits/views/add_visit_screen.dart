import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/visit_controller.dart';

class AddVisitScreen extends StatefulWidget {
  const AddVisitScreen({super.key});

  @override
  State<AddVisitScreen> createState() => _AddVisitScreenState();
}

class _AddVisitScreenState extends State<AddVisitScreen> {
  static const _outcomes = [
    'Interested',
    'Not Interested',
    'Follow-up Required',
  ];

  final _formKey = GlobalKey<FormState>();
  final _shopNameController = TextEditingController();
  final _noteController = TextEditingController();
  final _visitController = Get.find<VisitController>();
  String? _outcome;

  @override
  void dispose() {
    _shopNameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveVisit() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await _visitController.addVisit(
      shopName: _shopNameController.text,
      outcome: _outcome!,
      note: _noteController.text,
    );
    if (!saved || !mounted) return;

    Get.back<void>();
    Get.snackbar(
      'Visit saved',
      'Your visit was saved on this device.',
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: const Color(0xFF176B5B),
      colorText: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add visit')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  Text(
                    'Record a visit',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Capture the outcome while you’re with the customer.',
                    style: TextStyle(color: Color(0xFF687772), height: 1.4),
                  ),
                  const SizedBox(height: 26),
                  TextFormField(
                    controller: _shopNameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Shop name',
                      hintText: 'Enter the customer or shop name',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Shop name is required.'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    initialValue: _outcome,
                    decoration: const InputDecoration(
                      labelText: 'Visit outcome',
                      prefixIcon: Icon(Icons.fact_check_outlined),
                    ),
                    items: _outcomes
                        .map((outcome) => DropdownMenuItem(
                              value: outcome,
                              child: Text(outcome),
                            ))
                        .toList(growable: false),
                    onChanged: (value) => setState(() => _outcome = value),
                    validator: (value) => value == null ? 'Choose an outcome.' : null,
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _noteController,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 4,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                      hintText: 'Add any details to remember',
                      alignLabelWithHint: true,
                      prefixIcon: Padding(
                        padding: EdgeInsets.only(bottom: 62),
                        child: Icon(Icons.notes_rounded),
                      ),
                    ),
                  ),
                  Obx(() {
                    final message = _visitController.errorMessage.value;
                    if (message == null) return const SizedBox(height: 20);
                    return Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Text(
                        message,
                        style: const TextStyle(
                          color: Color(0xFFB3261E),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }),
                  Obx(() {
                    final saving = _visitController.isSaving.value;
                    return SizedBox(
                      height: 54,
                      child: FilledButton.icon(
                        onPressed: saving ? null : _saveVisit,
                        icon: saving
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(saving ? 'Saving…' : 'Save visit'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF176B5B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
