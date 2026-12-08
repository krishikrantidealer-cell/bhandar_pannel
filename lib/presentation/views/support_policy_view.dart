import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';

class SupportPolicyView extends StatefulWidget {
  const SupportPolicyView({super.key});

  @override
  State<SupportPolicyView> createState() => _SupportPolicyViewState();
}

class _SupportPolicyViewState extends State<SupportPolicyView> {
  final _formKey = GlobalKey<FormState>();
  final _emailsCtrl = TextEditingController();
  final _phonesCtrl = TextEditingController();
  final _whatsappNumberCtrl = TextEditingController();
  final _whatsappLinkCtrl = TextEditingController();
  final _cancelSummaryCtrl = TextEditingController();
  final _cancelInstructionsCtrl = TextEditingController();
  final _cancelFeeNoteCtrl = TextEditingController();
  final _cancelResponseWindowCtrl = TextEditingController();
  final _returnSummaryCtrl = TextEditingController();
  final _returnInstructionsCtrl = TextEditingController();
  final _returnExclusionsCtrl = TextEditingController();
  final _returnConditionsCtrl = TextEditingController();
  final _hubInspectionCtrl = TextEditingController();
  final _notAsShownHoursCtrl = TextEditingController();
  final _damagedHoursCtrl = TextEditingController();
  final _generalClaimDaysCtrl = TextEditingController();
  final _refundSummaryCtrl = TextEditingController();
  final _refundInstructionsCtrl = TextEditingController();
  final _manualTransferCtrl = TextEditingController();
  final _refundKycCtrl = TextEditingController();
  final _codExplainCtrl = TextEditingController();
  final _partialExplainCtrl = TextEditingController();
  final _prepaidExplainCtrl = TextEditingController();

  bool _loading = true;
  bool _loaded = false;
  bool _saving = false;
  String? _error;
  Map<String, dynamic>? _activeRevision;
  Map<String, dynamic>? _publishedRevision;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _emailsCtrl,
      _phonesCtrl,
      _whatsappNumberCtrl,
      _whatsappLinkCtrl,
      _cancelSummaryCtrl,
      _cancelInstructionsCtrl,
      _cancelFeeNoteCtrl,
      _cancelResponseWindowCtrl,
      _returnSummaryCtrl,
      _returnInstructionsCtrl,
      _returnExclusionsCtrl,
      _returnConditionsCtrl,
      _hubInspectionCtrl,
      _notAsShownHoursCtrl,
      _damagedHoursCtrl,
      _generalClaimDaysCtrl,
      _refundSummaryCtrl,
      _refundInstructionsCtrl,
      _manualTransferCtrl,
      _refundKycCtrl,
      _codExplainCtrl,
      _partialExplainCtrl,
      _prepaidExplainCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _populateFromRevision(Map<String, dynamic> revision) {
    final sp = revision['supportAndPolicies'] is Map
        ? Map<String, dynamic>.from(revision['supportAndPolicies'] as Map)
        : const <String, dynamic>{};
    final emails = ((sp['contactEmails'] as List?) ?? const [])
        .map((e) => e.toString())
        .join(', ');
    final phones = ((sp['phoneNumbers'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => '${e['label'] ?? 'Support'}: ${e['number'] ?? ''}')
        .join('\n');
    final cancel = sp['cancellationPolicy'] is Map
        ? sp['cancellationPolicy'] as Map
        : const {};
    final ret = sp['returnAndExchangePolicy'] is Map
        ? sp['returnAndExchangePolicy'] as Map
        : const {};
    final ref =
        sp['refundPolicy'] is Map ? sp['refundPolicy'] as Map : const {};
    final pay =
        sp['paymentPolicy'] is Map ? sp['paymentPolicy'] as Map : const {};

    _emailsCtrl.text = emails;
    _phonesCtrl.text = phones;
    _whatsappNumberCtrl.text = (sp['whatsappNumber'] ?? '').toString();
    _whatsappLinkCtrl.text = (sp['whatsappLink'] ?? '').toString();
    _cancelSummaryCtrl.text = (cancel['summary'] ?? '').toString();
    _cancelInstructionsCtrl.text = (cancel['instructions'] ?? '').toString();
    _cancelFeeNoteCtrl.text = (cancel['gatewayFeeNote'] ?? '').toString();
    _cancelResponseWindowCtrl.text =
        (cancel['responseWindow'] ?? '').toString();
    _returnSummaryCtrl.text = (ret['summary'] ?? '').toString();
    _returnInstructionsCtrl.text = (ret['instructions'] ?? '').toString();
    _returnExclusionsCtrl.text = (ret['exclusionsNote'] ?? '').toString();
    _returnConditionsCtrl.text =
        (ret['conditionRequirements'] ?? '').toString();
    _hubInspectionCtrl.text = (ret['hubInspectionNote'] ?? '').toString();
    _notAsShownHoursCtrl.text = (ret['notAsShownWindowHours'] ?? '').toString();
    _damagedHoursCtrl.text =
        (ret['damagedDefectiveWindowHours'] ?? '').toString();
    _generalClaimDaysCtrl.text =
        (ret['generalClaimWindowDays'] ?? '').toString();
    _refundSummaryCtrl.text = (ref['summary'] ?? '').toString();
    _refundInstructionsCtrl.text = (ref['instructions'] ?? '').toString();
    _manualTransferCtrl.text = (ref['manualTransferNote'] ?? '').toString();
    _refundKycCtrl.text = (ref['kycNote'] ?? '').toString();
    _codExplainCtrl.text = (pay['codExplanation'] ?? '').toString();
    _partialExplainCtrl.text =
        (pay['partialPaymentExplanation'] ?? '').toString();
    _prepaidExplainCtrl.text = (pay['prepaidExplanation'] ?? '').toString();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loaded = false;
      _error = null;
    });
    try {
      final repo = context.read<BhandarRepository>();
      final list = await repo.getStorefrontRevisions();
      Map<String, dynamic>? draft;
      Map<String, dynamic>? published;
      for (final row in list) {
        if (draft == null && row['status'] == 'DRAFT') {
          draft = await repo.getStorefrontRevision(row['_id'].toString());
        }
        if (published == null && row['status'] == 'PUBLISHED') {
          published = await repo.getStorefrontRevision(row['_id'].toString());
        }
      }
      final chosen = draft ?? published;
      if (mounted) {
        setState(() {
          _activeRevision = chosen;
          _publishedRevision = published;
          _loaded = true;
        });
        if (chosen != null) _populateFromRevision(chosen);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _validateBoundedInteger(String? value, int min, int max) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed < min || parsed > max) {
      return 'Enter a whole number from $min to $max.';
    }
    return null;
  }

  Map<String, dynamic> _buildPayload() {
    final emails = _emailsCtrl.text
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();
    final phones = _phonesCtrl.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) {
      final idx = line.indexOf(':');
      if (idx > 0) {
        return {
          'label': line.substring(0, idx).trim(),
          'number': line.substring(idx + 1).trim().replaceAll(' ', ''),
        };
      }
      return {'label': 'Support', 'number': line.replaceAll(' ', '')};
    }).toList();

    return {
      'supportAndPolicies': {
        'contactEmails': emails,
        'phoneNumbers': phones,
        'whatsappNumber': _whatsappNumberCtrl.text.trim().replaceAll(' ', ''),
        'whatsappLink': _whatsappLinkCtrl.text.trim(),
        'cancellationPolicy': {
          'summary': _cancelSummaryCtrl.text.trim(),
          'instructions': _cancelInstructionsCtrl.text.trim(),
          'gatewayFeeNote': _cancelFeeNoteCtrl.text.trim(),
          'responseWindow': _cancelResponseWindowCtrl.text.trim(),
        },
        'returnAndExchangePolicy': {
          'summary': _returnSummaryCtrl.text.trim(),
          'instructions': _returnInstructionsCtrl.text.trim(),
          'exclusionsNote': _returnExclusionsCtrl.text.trim(),
          'conditionRequirements': _returnConditionsCtrl.text.trim(),
          'hubInspectionNote': _hubInspectionCtrl.text.trim(),
          'notAsShownWindowHours':
              int.tryParse(_notAsShownHoursCtrl.text.trim()),
          'damagedDefectiveWindowHours':
              int.tryParse(_damagedHoursCtrl.text.trim()),
          'generalClaimWindowDays':
              int.tryParse(_generalClaimDaysCtrl.text.trim()),
        },
        'refundPolicy': {
          'summary': _refundSummaryCtrl.text.trim(),
          'instructions': _refundInstructionsCtrl.text.trim(),
          'manualTransferNote': _manualTransferCtrl.text.trim(),
          'kycNote': _refundKycCtrl.text.trim(),
        },
        'paymentPolicy': {
          'codExplanation': _codExplainCtrl.text.trim(),
          'partialPaymentExplanation': _partialExplainCtrl.text.trim(),
          'prepaidExplanation': _prepaidExplainCtrl.text.trim(),
        },
      },
    };
  }

  Future<void> _seedDefaults() async {
    if (!_loaded || _loading || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = context.read<BhandarRepository>();
      final rev = await repo.seedSupportPolicyDefaults();
      if (mounted) {
        setState(() => _activeRevision = rev);
        _populateFromRevision(rev);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Loaded verified support & policy defaults into draft.')),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _saveDraft() async {
    if (!_loaded || _loading || _saving) return false;
    if (!_formKey.currentState!.validate()) return false;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = context.read<BhandarRepository>();
      final payload = _buildPayload();
      Map<String, dynamic> updated;
      if (_activeRevision != null && _activeRevision!['status'] == 'DRAFT') {
        updated = await repo.updateStorefrontDraft(
          _activeRevision!['_id'].toString(),
          {
            ...payload,
            'version': (_activeRevision!['version'] as num?)?.toInt() ?? 0,
          },
        );
      } else {
        updated = await repo.createStorefrontDraft(payload);
      }
      if (mounted) {
        setState(() => _activeRevision = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Support & policy draft saved.')),
        );
      }
      return true;
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _publish() async {
    final saved = await _saveDraft();
    if (!saved || !mounted) return;
    final rev = _activeRevision;
    if (rev == null || rev['status'] != 'DRAFT') return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = context.read<BhandarRepository>();
      final published = await repo.publishStorefrontRevision(
        rev['_id'].toString(),
        (rev['version'] as num?)?.toInt() ?? 0,
      );
      if (mounted) {
        setState(() {
          _activeRevision = published;
          _publishedRevision = published;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Published support & policy content.')),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _unpublish() async {
    if (!_loaded || _loading || _saving) return;
    final pub = _publishedRevision;
    if (pub == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = context.read<BhandarRepository>();
      final draft = await repo.unpublishStorefrontRevision(
        pub['_id'].toString(),
        (pub['version'] as num?)?.toInt() ?? 0,
      );
      if (mounted) {
        setState(() {
          _activeRevision = draft;
          _publishedRevision = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unpublished revision back to draft.')),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = (_activeRevision?['status'] ?? 'NONE').toString();
    final version = _activeRevision?['version'] ?? '-';
    final publishedAt =
        _publishedRevision?['publishedAt']?.toString() ?? 'Not published';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Public Support Contacts & Store Policies',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Revision: $status · Version: $version · Published: $publishedAt',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _saving || !_loaded || _loading
                          ? null
                          : _seedDefaults,
                      child: const Text('Seed Verified Defaults'),
                    ),
                    OutlinedButton(
                      onPressed:
                          _saving || !_loaded || _loading ? null : _saveDraft,
                      child: const Text('Save Draft'),
                    ),
                    FilledButton(
                      onPressed:
                          _saving || !_loaded || _loading ? null : _publish,
                      child: const Text('Publish Live'),
                    ),
                    if (_publishedRevision != null)
                      TextButton(
                        onPressed:
                            _saving || !_loaded || _loading ? null : _unpublish,
                        child: const Text('Unpublish'),
                      ),
                  ],
                ),
              ],
            ),
            if (_loading) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(
                      color: Color(0xFFEF4444), fontWeight: FontWeight.w600)),
            ],
            if (!_loading && !_loaded)
              TextButton(onPressed: _load, child: const Text('Retry')),
            const SizedBox(height: 20),
            TextFormField(
              controller: _emailsCtrl,
              decoration: const InputDecoration(
                labelText: 'Support Email Addresses (comma-separated)',
                hintText:
                    'support@krishibhandar.com, support@essentialbiosciences.com',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'At least one email is required'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phonesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Phone Numbers (Label: +91XXXXXXXXXX per line)',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'At least one phone number is required'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _whatsappNumberCtrl,
              decoration:
                  const InputDecoration(labelText: 'WhatsApp Number (+91...)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _whatsappLinkCtrl,
              decoration: const InputDecoration(
                  labelText: 'WhatsApp HTTPS Link (https://wa.me/...)'),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty) return null;
                final uri = Uri.tryParse(t);
                if (uri == null || uri.scheme != 'https') {
                  return 'Must be a valid https:// URL';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _cancelSummaryCtrl,
              decoration: const InputDecoration(
                  labelText: 'Cancellation Policy Summary'),
            ),
            TextFormField(
              controller: _cancelInstructionsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText:
                      'Cancellation Instructions (offline before dispatch)'),
            ),
            TextFormField(
              controller: _cancelFeeNoteCtrl,
              decoration:
                  const InputDecoration(labelText: 'Cancellation Fee Note'),
            ),
            TextFormField(
              controller: _cancelResponseWindowCtrl,
              decoration: const InputDecoration(
                  labelText: 'Cancellation Contact Window'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _returnSummaryCtrl,
              decoration:
                  const InputDecoration(labelText: 'Return & Exchange Summary'),
            ),
            TextFormField(
              controller: _returnInstructionsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText:
                      'Return & Exchange Instructions (24h/48h/7d, hub inspection)'),
            ),
            TextFormField(
              controller: _returnExclusionsCtrl,
              decoration: const InputDecoration(
                  labelText: 'Non-Refundable Exclusions (Seeds & Live Plants)'),
            ),
            TextFormField(
              controller: _returnConditionsCtrl,
              decoration: const InputDecoration(
                  labelText: 'Return Condition Requirements'),
            ),
            TextFormField(
                controller: _hubInspectionCtrl,
                decoration: const InputDecoration(
                    labelText: 'Hub Receipt and Inspection Policy')),
            TextFormField(
                controller: _notAsShownHoursCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Not-as-shown claim window (hours)'),
                validator: (v) => _validateBoundedInteger(v, 1, 720)),
            TextFormField(
                controller: _damagedHoursCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Damaged/defective claim window (hours)'),
                validator: (v) => _validateBoundedInteger(v, 1, 720)),
            TextFormField(
                controller: _generalClaimDaysCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'General claim window (days)'),
                validator: (v) => _validateBoundedInteger(v, 1, 90)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _refundSummaryCtrl,
              decoration: const InputDecoration(
                  labelText: 'Refund Summary (Manual Bank Transfer)'),
            ),
            TextFormField(
              controller: _refundInstructionsCtrl,
              maxLines: 2,
              decoration:
                  const InputDecoration(labelText: 'Refund Instructions'),
            ),
            TextFormField(
              controller: _manualTransferCtrl,
              decoration:
                  const InputDecoration(labelText: 'Manual Bank Transfer Note'),
            ),
            TextFormField(
              controller: _refundKycCtrl,
              decoration: const InputDecoration(
                  labelText: 'Offline KYC Verification Note'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _prepaidExplainCtrl,
              decoration: const InputDecoration(
                  labelText: 'Prepaid Payment Explanation'),
            ),
            TextFormField(
              controller: _codExplainCtrl,
              decoration:
                  const InputDecoration(labelText: 'COD Payment Explanation'),
            ),
            TextFormField(
              controller: _partialExplainCtrl,
              decoration: const InputDecoration(
                  labelText:
                      'Partial Payment Explanation (10% online / 90% offline)'),
            ),
          ],
        ),
      ),
    );
  }
}
