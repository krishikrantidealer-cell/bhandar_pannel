import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../core/network/api_client.dart';

class PricingPolicyView extends StatefulWidget {
  const PricingPolicyView({super.key});

  @override
  State<PricingPolicyView> createState() => _PricingPolicyViewState();
}

class _PricingPolicyViewState extends State<PricingPolicyView> {
  bool _loading = true;
  bool _loaded = false;
  bool _versionConflict = false;
  bool _saving = false;
  String? _error;
  int _version = 0;
  int _policyVersion = 1;

  String _badgeMode = 'FLOOR';
  String _partialMode = 'NEAREST_RUPEE';
  String _shippingMode = 'PROVIDER_RATE';
  String _shippingStrategy = 'FREE_ONLY_IF_ALL_QUALIFY';
  String _codMode = 'PROVIDER_RATE';
  String _codStrategy = 'FREE_ONLY_IF_ALL_QUALIFY';

  final _partialPctCtrl = TextEditingController(text: '10');
  final _defaultShippingCtrl = TextEditingController(text: '0');
  final _freeThresholdCtrl = TextEditingController(text: '0');
  final _defaultCodCtrl = TextEditingController(text: '0');
  final _cancellationFeePctCtrl = TextEditingController(text: '3');
  final _cancellationFeeGstPctCtrl = TextEditingController();
  final _cancellationFeeReasonsCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  List<Map<String, dynamic>> _audits = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _partialPctCtrl.dispose();
    _defaultShippingCtrl.dispose();
    _freeThresholdCtrl.dispose();
    _defaultCodCtrl.dispose();
    _cancellationFeePctCtrl.dispose();
    _cancellationFeeGstPctCtrl.dispose();
    _cancellationFeeReasonsCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loaded = false;
      _versionConflict = false;
      _error = null;
    });
    try {
      final repo = context.read<BhandarRepository>();
      final res = await repo.getPricingPolicy();
      final data = res['data'];
      if (data is! Map || data['version'] is! int) {
        throw StateError('The pricing policy response is missing its version.');
      }
      final rawAudits =
          res['audits'] is List ? res['audits'] as List : const [];
      if (!mounted) return;
      setState(() {
        _version = (data['version'] as num?)?.toInt() ?? 0;
        _policyVersion = (data['policyVersion'] as num?)?.toInt() ?? 1;
        _badgeMode = (data['discountBadgeRoundingMode'] ?? 'FLOOR').toString();
        _partialMode =
            (data['partialAdvanceRoundingMode'] ?? 'NEAREST_RUPEE').toString();
        _shippingMode =
            (data['shippingChargeMode'] ?? 'PROVIDER_RATE').toString();
        _shippingStrategy =
            (data['mixedCartShippingStrategy'] ?? 'FREE_ONLY_IF_ALL_QUALIFY')
                .toString();
        _codMode = (data['codChargeMode'] ?? 'PROVIDER_RATE').toString();
        _codStrategy =
            (data['mixedCartCodStrategy'] ?? 'FREE_ONLY_IF_ALL_QUALIFY')
                .toString();
        _partialPctCtrl.text =
            (data['defaultPartialPaymentPercentage'] ?? 10).toString();
        _defaultShippingCtrl.text =
            (data['defaultShippingCharge'] ?? 0).toString();
        _freeThresholdCtrl.text =
            (data['freeShippingThreshold'] ?? 0).toString();
        _defaultCodCtrl.text = (data['defaultCodCharge'] ?? 0).toString();
        _cancellationFeePctCtrl.text =
            (data['cancellationGatewayFeePercentage'] ?? 3).toString();
        _cancellationFeeGstPctCtrl.text =
            data['cancellationGatewayFeeGstPercentage']?.toString() ?? '';
        _cancellationFeeReasonsCtrl.text =
            (data['cancellationFeeEligibleReasonCodes'] as List? ?? const [])
                .join(', ');
        _audits = rawAudits
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loaded = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_loaded || _loading || _saving || _versionConflict) return;
    final fields = {
      'defaultPartialPaymentPercentage': (
        _partialPctCtrl,
        'Partial advance',
        10,
        99,
        false
      ),
      'defaultShippingCharge': (
        _defaultShippingCtrl,
        'Shipping charge',
        0,
        50000,
        false
      ),
      'freeShippingThreshold': (
        _freeThresholdCtrl,
        'Free shipping threshold',
        0,
        1000000,
        false
      ),
      'defaultCodCharge': (_defaultCodCtrl, 'COD surcharge', 0, 10000, false),
      'cancellationGatewayFeePercentage': (
        _cancellationFeePctCtrl,
        'Cancellation gateway fee',
        0,
        100,
        false
      ),
      'cancellationGatewayFeeGstPercentage': (
        _cancellationFeeGstPctCtrl,
        'Gateway fee GST',
        0,
        100,
        true
      ),
    };
    final amounts = <String, double?>{};
    for (final entry in fields.entries) {
      final (controller, label, minimum, maximum, optional) = entry.value;
      final text = controller.text.trim();
      if (optional && text.isEmpty) {
        amounts[entry.key] = null;
        continue;
      }
      final amount = double.tryParse(text);
      if (amount == null ||
          !amount.isFinite ||
          amount < minimum ||
          amount > maximum) {
        setState(
            () => _error = '$label: enter a number from $minimum to $maximum.');
        return;
      }
      amounts[entry.key] = amount;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = context.read<BhandarRepository>();
      await repo.updatePricingPolicy({
        'version': _version,
        ...amounts,
        'discountBadgeRoundingMode': _badgeMode,
        'partialAdvanceRoundingMode': _partialMode,
        'taxMode': 'INCLUSIVE',
        'shippingChargeMode': _shippingMode,
        'mixedCartShippingStrategy': _shippingStrategy,
        'codChargeMode': _codMode,
        'mixedCartCodStrategy': _codStrategy,
        'cancellationFeeEligibleReasonCodes': _cancellationFeeReasonsCtrl.text
            .split(',')
            .map((code) => code.trim().toUpperCase())
            .where((code) => code.isNotEmpty)
            .toList(),
        if (_reasonCtrl.text.trim().isNotEmpty)
          'reason': _reasonCtrl.text.trim(),
      });
      if (!mounted) return;
      _reasonCtrl.clear();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pricing policy updated successfully')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _versionConflict =
            error is ApiException && error.code == 'POLICY_VERSION_CONFLICT';
        _error = _versionConflict
            ? 'The policy changed after you opened it. Reload the current policy before saving again. Reloading replaces unsaved edits.'
            : error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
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
                  Text('Pricing & Charge Rules',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text('Policy Version $_policyVersion (Tax Mode: INCLUSIVE)',
                      style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
              FilledButton.icon(
                onPressed:
                    _saving || !_loaded || _versionConflict ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Saving...' : 'Save Policy'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
            if (!_loaded || _versionConflict)
              TextButton(
                onPressed: _saving ? null : _load,
                child:
                    Text(_versionConflict ? 'Reload current policy' : 'Retry'),
              ),
          ],
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _dropdown(
                  'Discount Badge Rounding',
                  _badgeMode,
                  const ['FLOOR', 'ROUND', 'CEIL'],
                  (v) => setState(() => _badgeMode = v!)),
              _dropdown(
                  'Partial Advance Rounding',
                  _partialMode,
                  const ['NEAREST_RUPEE', 'FLOOR_RUPEE', 'CEIL_RUPEE', 'PAISE'],
                  (v) => setState(() => _partialMode = v!)),
              _numberField('Default Partial % (10-99)', _partialPctCtrl),
              _dropdown(
                  'Customer Shipping Mode',
                  _shippingMode,
                  const [
                    'PROVIDER_RATE',
                    'FLAT',
                    'FREE',
                    'FREE_ABOVE_THRESHOLD'
                  ],
                  (v) => setState(() => _shippingMode = v!)),
              _numberField(
                  'Default Shipping Charge (INR)', _defaultShippingCtrl),
              _numberField('Free Shipping Threshold (INR)', _freeThresholdCtrl),
              _dropdown(
                  'Mixed-Cart Shipping Strategy',
                  _shippingStrategy,
                  const [
                    'FREE_IF_ANY_QUALIFIES',
                    'FREE_ONLY_IF_ALL_QUALIFY',
                    'ALLOCATE_AND_WAIVE_QUALIFYING'
                  ],
                  (v) => setState(() => _shippingStrategy = v!)),
              _dropdown(
                  'Customer COD Surcharge Mode',
                  _codMode,
                  const ['PROVIDER_RATE', 'FLAT', 'FREE'],
                  (v) => setState(() => _codMode = v!)),
              _numberField('Default COD Surcharge (INR)', _defaultCodCtrl),
              _dropdown(
                  'Mixed-Cart COD Strategy',
                  _codStrategy,
                  const [
                    'FREE_IF_ANY_QUALIFIES',
                    'FREE_ONLY_IF_ALL_QUALIFY',
                    'ALLOCATE_AND_WAIVE_QUALIFYING'
                  ],
                  (v) => setState(() => _codStrategy = v!)),
              _numberField(
                  'Cancellation Gateway Fee %', _cancellationFeePctCtrl),
              _numberField('GST % on Gateway Fee (blank disables)',
                  _cancellationFeeGstPctCtrl),
              SizedBox(
                width: 480,
                child: TextField(
                  controller: _cancellationFeeReasonsCtrl,
                  decoration: const InputDecoration(
                    labelText:
                        'Fee-applicable cancellation reason codes (comma-separated)',
                    hintText: 'Leave blank to keep deduction disabled',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _cancellationFeeGstPctCtrl.text.trim().isEmpty ||
                    _cancellationFeeReasonsCtrl.text.trim().isEmpty
                ? 'Cancellation fee deduction is disabled until both a GST rate and approved fee reason codes are configured.'
                : 'Policy is configured. Module 8 will use it for explicit Admin-approved offline refund deductions.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 480,
            child: TextField(
              controller: _reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Change Reason (Audit Log)',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Recent Policy Audits',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final audit in _audits)
            ListTile(
              dense: true,
              title: Text(
                  'Version ${audit['policyVersion']} • ${audit['changedAt'] ?? ''}'),
              subtitle: Text((audit['reason'] ?? '').toString().isEmpty
                  ? 'Updated by ${audit['actorId'] ?? 'ADMIN'}'
                  : '${audit['reason']}'),
            ),
        ],
      ),
    );
  }

  Widget _dropdown(String label, String value, List<String> options,
      ValueChanged<String?> onChanged) {
    return SizedBox(
      width: 280,
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: options.contains(value) ? value : options.first,
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
        items: options
            .map((opt) => DropdownMenuItem(
                value: opt,
                child: Text(opt, maxLines: 1, overflow: TextOverflow.ellipsis)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _numberField(String label, TextEditingController controller) {
    return SizedBox(
      width: 220,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }
}
