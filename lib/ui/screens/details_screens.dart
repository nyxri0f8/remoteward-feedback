import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/feedback/feedback_bloc.dart';
import '../../core/di/injection.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validators.dart';
import '../../data/models/models.dart';
import '../../data/services/device_services.dart';
import '../widgets/common.dart';

/// Shared scaffold for a form step: scrollable body + floating bottom bar.
class _StepBody extends StatelessWidget {
  const _StepBody({required this.children, required this.bottom});
  final List<Widget> children;
  final Widget bottom;
  @override
  Widget build(BuildContext context) => Column(children: [
        // The list ends above the action bar (no overlay), so when the
        // keyboard opens, the focused field scrolls into the visible area
        // instead of hiding behind "Continue".
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, Gap.lg),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            children: children,
          ),
        ),
        bottom,
      ]);
}

// ═══════════════════════ Screen 2 — User details ═══════════════════════

class UserDetailsScreen extends StatefulWidget {
  const UserDetailsScreen({super.key});
  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _email, _contact;
  bool _attempted = false;

  @override
  void initState() {
    super.initState();
    final u = context.read<FeedbackBloc>().state.user;
    _name = TextEditingController(text: u.name);
    _email = TextEditingController(text: u.email);
    _contact = TextEditingController(text: u.contact);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _contact.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() => _attempted = true);
    if (!(_form.currentState?.validate() ?? false)) {
      HapticFeedback.mediumImpact();
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<FeedbackBloc>().add(UserDetailsSubmitted(UserDetails(
        name: _name.text, email: _email.text, contact: _contact.text)));
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      autovalidateMode:
          _attempted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
      child: _StepBody(
        bottom: BottomBar(
          floating: false,
          child: PillButton(label: 'Continue', onPressed: _submit),
        ),
        children: [
          const LargeTitle(
            title: 'Who\'s reporting?',
            caption: 'We\'ll use this to follow up once it\'s fixed.',
          ),
          const SizedBox(height: Gap.xl),
          AutofillGroup(
            child: Group(
              footer: 'Stored only on this phone. Never uploaded.',
              children: [
                FieldRow(
                  label: 'Full name',
                  controller: _name,
                  hint: 'Asha Rao',
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  maxLength: 80,
                  validator: Validators.name,
                ),
                FieldRow(
                  label: 'Email',
                  controller: _email,
                  hint: 'asha@example.com',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                ),
                FieldRow(
                  label: 'Phone',
                  controller: _contact,
                  hint: '+91 98765 43210',
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s()-]'))
                  ],
                  maxLength: 20,
                  validator: Validators.contact,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════ Screen 3 — Issue ═══════════════════════

class _Category {
  const _Category(this.name, this.icon, this.color);
  final String name;
  final IconData icon;
  final Color color;
}

const _categories = [
  _Category('Crash', Icons.bolt_rounded, V.red),
  _Category('Payments', Icons.credit_card_rounded, V.green),
  _Category('Login', Icons.lock_rounded, V.accent),
  _Category('Performance', Icons.speed_rounded, V.orange),
  _Category('UI glitch', Icons.auto_awesome_mosaic_rounded, Color(0xFFBF5AF2)),
  _Category('Wrong data', Icons.data_object_rounded, V.yellow),
  _Category('Other', Icons.more_horiz_rounded, V.text2),
];

const _severityColor = {
  Severity.low: V.green,
  Severity.medium: V.yellow,
  Severity.high: V.orange,
  Severity.critical: V.red,
};

const _severitySub = {
  Severity.low: 'Cosmetic, has a workaround',
  Severity.medium: 'Annoying, but usable',
  Severity.high: 'Blocks an important task',
  Severity.critical: 'Data loss, money or app unusable',
};

String _cap(String s) => s[0].toUpperCase() + s.substring(1);

class IssueScreen extends StatefulWidget {
  const IssueScreen({super.key});
  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen> {
  static const _sep = ' · ';
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title, _desc, _device;
  late Severity _severity;
  late bool _thisDevice;
  _Category? _category;
  bool _attempted = false;
  late final Future<String> _deviceName = sl<DeviceInfoService>().describe();

  @override
  void initState() {
    super.initState();
    final s = context.read<FeedbackBloc>().state;
    _severity = s.severity;
    _thisDevice = s.issueDevice == null;
    _device = TextEditingController(text: s.issueDevice ?? '');
    var title = s.issueTitle;
    final cut = title.indexOf(_sep);
    if (cut > 0) {
      final name = title.substring(0, cut);
      _category = _categories.where((c) => c.name == name).firstOrNull;
      title = title.substring(cut + _sep.length);
    }
    _title = TextEditingController(text: title);
    _desc = TextEditingController(text: s.description)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _device.dispose();
    super.dispose();
  }

  Future<void> _pickCategory() async {
    final c = await showPicker<_Category>(
      context,
      title: 'What\'s it related to?',
      selected: _category,
      options: [
        for (final c in _categories)
          PickerOption(c, c.name, icon: c.icon, color: c.color),
      ],
    );
    if (c != null) setState(() => _category = c);
  }

  Future<void> _pickSeverity() async {
    final s = await showPicker<Severity>(
      context,
      title: 'How serious is it?',
      selected: _severity,
      options: [
        for (final s in Severity.values)
          PickerOption(s, _cap(s.name),
              subtitle: _severitySub[s],
              icon: Icons.circle,
              color: _severityColor[s]),
      ],
    );
    if (s != null) setState(() => _severity = s);
  }

  Future<void> _pickDevice() async {
    final name = await _deviceName;
    if (!mounted) return;
    final thisOne = await showPicker<bool>(
      context,
      title: 'Where did it happen?',
      selected: _thisDevice,
      options: [
        PickerOption(true, 'This phone',
            subtitle: name, icon: Icons.smartphone_rounded, color: V.accent),
        const PickerOption(false, 'Another device',
            subtitle: 'The reporter\'s own phone, tablet or laptop',
            icon: Icons.devices_other_rounded,
            color: V.orange),
      ],
    );
    if (thisOne != null) setState(() => _thisDevice = thisOne);
  }

  void _submit() {
    setState(() => _attempted = true);
    if (_category == null) {
      showVaultToast(context, 'Choose what the issue is related to');
      return;
    }
    if (!(_form.currentState?.validate() ?? false)) {
      HapticFeedback.mediumImpact();
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<FeedbackBloc>().add(IssueSubmitted(
          title: '${_category!.name}$_sep${_title.text.trim()}',
          description: _desc.text,
          severity: _severity,
          issueDevice: _thisDevice ? null : _device.text,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      autovalidateMode:
          _attempted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
      child: _StepBody(
        bottom: BottomBar(
            floating: false,
            child: PillButton(label: 'Continue', onPressed: _submit)),
        children: [
          const LargeTitle(
            title: 'What went wrong?',
            caption: 'The more specific, the faster it gets fixed.',
          ),
          const SizedBox(height: Gap.xl),
          Group(children: [
            PickerRow(
              label: 'Category',
              value: _category?.name ?? 'Choose',
              placeholder: _category == null,
              icon: _category?.icon ?? Icons.category_rounded,
              iconColor: _category?.color ?? (_attempted ? V.red : V.text2),
              onTap: _pickCategory,
            ),
            PickerRow(
              label: 'Severity',
              value: _cap(_severity.name),
              valueColor: _severityColor[_severity],
              icon: Icons.local_fire_department_rounded,
              iconColor: _severityColor[_severity],
              onTap: _pickSeverity,
            ),
            FutureBuilder<String>(
              future: _deviceName,
              builder: (_, snap) => PickerRow(
                label: 'Device',
                value: _thisDevice
                    ? (snap.data?.split(' · ').first ?? 'This phone')
                    : 'Another device',
                icon: _thisDevice ? Icons.smartphone_rounded : Icons.devices_other_rounded,
                iconColor: _thisDevice ? V.accent : V.orange,
                onTap: _pickDevice,
              ),
            ),
          ]),
          AnimatedSize(
            duration: Motion.medium,
            curve: Motion.emphasized,
            alignment: Alignment.topCenter,
            child: _thisDevice
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Group(children: [
                      FieldRow(
                        label: 'Device and OS',
                        controller: _device,
                        hint: 'iPhone 13, iOS 18',
                        textCapitalization: TextCapitalization.words,
                        maxLength: 80,
                        validator: Validators.issueDevice,
                      ),
                    ]),
                  ),
          ),
          const SectionLabel('DETAILS'),
          Group(
            footer: 'Steps to reproduce, what you expected, and what actually happened.',
            children: [
              FieldRow(
                label: 'Title',
                controller: _title,
                hint: 'Pay now shows "failed"',
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                maxLength: 80,
                validator: (v) => Validators.issueTitle(v),
              ),
              FieldRow(
                label: 'Description',
                controller: _desc,
                hint: '1. Opened checkout\n2. Tapped Pay now\n3. Spinner, then "failed"',
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                minLines: 5,
                // Grow with the text instead of scrolling inside the box, so
                // a drag anywhere on the screen scrolls the whole page.
                maxLines: null,
                maxLength: 2000,
                validator: Validators.description,
                trailing: Text('${_desc.text.trim().length}/2000',
                    style: const TextStyle(color: V.text3, fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
