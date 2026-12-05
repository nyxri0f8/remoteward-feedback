import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/feedback/feedback_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validators.dart';
import '../../data/models/models.dart';
import '../widgets/common.dart';

/// Screen 2 — details of the person giving feedback.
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
          name: _name.text,
          email: _email.text,
          contact: _contact.text,
        )));
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: Form(
          key: _form,
          autovalidateMode: _attempted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, Gap.xl),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              const StepHeader(
                eyebrow: 'Step 1 · Reporter',
                title: 'Who\'s reporting?',
                subtitle: 'We\'ll use these details to follow up on the issue.',
              ),
              const SizedBox(height: Gap.xl),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                  counterText: '',
                ),
                validator: Validators.name,
              ),
              const SizedBox(height: Gap.md),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                ),
                validator: Validators.email,
              ),
              const SizedBox(height: Gap.md),
              TextFormField(
                controller: _contact,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.telephoneNumber],
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s()-]')),
                  LengthLimitingTextInputFormatter(20),
                ],
                decoration: const InputDecoration(
                  labelText: 'Contact number',
                  hintText: '+91 98765 43210',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: Validators.contact,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: Gap.lg),
              const _PrivacyNote(),
            ],
          ),
        ),
      ),
      BottomCta(
        label: 'Continue',
        icon: Icons.arrow_forward_rounded,
        onPressed: _submit,
      ),
    ]);
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.shield_outlined, size: 18, color: c.onSurfaceVariant),
      const SizedBox(width: Gap.sm),
      Expanded(
        child: Text(
          'Stored only on this device. Never uploaded.',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: c.onSurfaceVariant),
        ),
      ),
    ]);
  }
}

/// Screen 3 — the bug / issue description.
class IssueScreen extends StatefulWidget {
  const IssueScreen({super.key});

  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title, _desc, _device;
  late Severity _severity;
  late bool _thisDevice;
  bool _attempted = false;

  static const _suggestions = [
    'App crashed',
    'Payment failed',
    'Login problem',
    'Slow / freezing',
    'UI glitch',
    'Wrong data shown',
  ];

  @override
  void initState() {
    super.initState();
    final s = context.read<FeedbackBloc>().state;
    _severity = s.severity;
    _thisDevice = s.issueDevice == null;
    _device = TextEditingController(text: s.issueDevice ?? '');
    _title = TextEditingController(text: s.issueTitle);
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

  void _submit() {
    setState(() => _attempted = true);
    if (!(_form.currentState?.validate() ?? false)) {
      HapticFeedback.mediumImpact();
      return;
    }
    FocusScope.of(context).unfocus();
    context
        .read<FeedbackBloc>()
        .add(IssueSubmitted(
          title: _title.text,
          description: _desc.text,
          severity: _severity,
          issueDevice: _thisDevice ? null : _device.text,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Column(children: [
      Expanded(
        child: Form(
          key: _form,
          autovalidateMode: _attempted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, Gap.xl),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              const StepHeader(
                eyebrow: 'Step 2 · Issue',
                title: 'What went wrong?',
                subtitle:
                    'Steps to reproduce, what was expected and what actually happened.',
              ),
              const SizedBox(height: Gap.lg),
              Text('How serious is it?',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: Gap.sm),
              SegmentedButton<Severity>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                segments: const [
                  ButtonSegment(value: Severity.low, label: Text('Low')),
                  ButtonSegment(value: Severity.medium, label: Text('Medium')),
                  ButtonSegment(value: Severity.high, label: Text('High')),
                  ButtonSegment(value: Severity.critical, label: Text('Critical')),
                ],
                selected: {_severity},
                onSelectionChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _severity = v.first);
                },
              ),
              const SizedBox(height: Gap.lg),
              Text("What's it related to?",
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: Gap.sm),
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  for (final s in _suggestions)
                    ChoiceChip(
                      label: Text(s),
                      selected: _title.text == s,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _title.text = s);
                      },
                    ),
                ],
              ),
              const SizedBox(height: Gap.lg),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                maxLength: 100,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Issue title',
                  prefixIcon: Icon(Icons.bug_report_outlined),
                  counterText: '',
                ),
                validator: Validators.issueTitle,
              ),
              const SizedBox(height: Gap.md),
              TextFormField(
                controller: _desc,
                minLines: 6,
                maxLines: 12,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                  hintText:
                      '1. Opened the app\n2. Tapped “Pay now”\n3. Screen went blank…',
                  counterText: '${_desc.text.trim().length} / 2000',
                  counterStyle: TextStyle(color: c.onSurfaceVariant),
                ),
                validator: Validators.description,
              ),
              const SizedBox(height: Gap.md),
              Card(
                child: Column(children: [
                  SwitchListTile(
                    value: _thisDevice,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      setState(() => _thisDevice = v);
                    },
                    secondary: const Icon(Icons.smartphone_rounded),
                    title: const Text('Happened on this phone'),
                    subtitle: Text(_thisDevice
                        ? 'Device details are added automatically'
                        : 'Tell us which device had the issue'),
                  ),
                  AnimatedSize(
                    duration: Motion.medium,
                    curve: Motion.emphasized,
                    child: _thisDevice
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(
                                Gap.md, 0, Gap.md, Gap.md),
                            child: TextFormField(
                              controller: _device,
                              maxLength: 80,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Device and OS',
                                hintText: 'e.g. iPhone 13, iOS 18',
                                prefixIcon: Icon(Icons.devices_other_rounded),
                                counterText: '',
                              ),
                              validator: Validators.issueDevice,
                            ),
                          ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
      BottomCta(
        label: 'Continue',
        icon: Icons.arrow_forward_rounded,
        onPressed: _submit,
      ),
    ]);
  }
}
