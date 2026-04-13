import 'package:flutter/material.dart';

import '../../../core/employee_api.dart';

class EmployeeInterviewFeedbackScreen extends StatefulWidget {
  final String interviewId;
  const EmployeeInterviewFeedbackScreen({super.key, required this.interviewId});

  @override
  State<EmployeeInterviewFeedbackScreen> createState() =>
      _EmployeeInterviewFeedbackScreenState();
}

class _EmployeeInterviewFeedbackScreenState
    extends State<EmployeeInterviewFeedbackScreen> {
  final _likedCtrl = TextEditingController();
  final _improvementsCtrl = TextEditingController();
  int _rating = 4;
  bool _loading = false;

  @override
  void dispose() {
    _likedCtrl.dispose();
    _improvementsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_likedCtrl.text.trim().isEmpty || _improvementsCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir tous les champs.')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await EmployeeApi.instance.createInterviewFeedback(
        interviewId: widget.interviewId,
        rating: _rating,
        liked: _likedCtrl.text.trim(),
        improvements: _improvementsCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback entretien')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Text('Note'),
              Expanded(
                child: Slider(
                  min: 1,
                  max: 5,
                  divisions: 4,
                  value: _rating.toDouble(),
                  onChanged: (v) => setState(() => _rating = v.round()),
                ),
              ),
              Text('$_rating/5'),
            ],
          ),
          TextField(
            controller: _likedCtrl,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Points positifs'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _improvementsCtrl,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Améliorations'),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Envoyer'),
          ),
        ],
      ),
    );
  }
}

