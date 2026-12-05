import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../design/widgets.dart';
import '../../state/app_controller.dart';

enum _AdminSection { people, assignments, newAccount }

/// Administrator console: staff accounts, roles and departments, and the
/// triage queue where a complaint is assigned to a department and person.
class AdminConsolePage extends StatefulWidget {
  const AdminConsolePage({
    required this.controller,
    required this.onChanged,
    super.key,
  });

  final AppController controller;

  /// Called after an assignment so the operations queue reloads too.
  final VoidCallback onChanged;

  @override
  State<AdminConsolePage> createState() => _AdminConsolePageState();
}

class _AdminConsolePageState extends State<AdminConsolePage> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();

  _AdminSection _section = _AdminSection.people;

  List<AdminUserRecord> _users = const <AdminUserRecord>[];
  bool _usersLoading = true;
  String? _usersError;
  UserRole? _roleFilter;

  UserRole _newRole = UserRole.staff;
  String? _newDepartmentId;
  bool _creating = false;
  String? _createError;

  List<ComplaintSummary> _queue = const <ComplaintSummary>[];
  bool _queueLoading = true;
  String? _queueError;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _loadQueue();
  }

  @override
  void dispose() {
    _search.dispose();
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _usersLoading = true;
      _usersError = null;
    });
    try {
      final users = await widget.controller.api.listUsers(
        role: _roleFilter?.apiValue,
        q: _search.text,
      );
      if (!mounted) return;
      setState(() {
        _users = users;
        _usersLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _usersError = e.message;
        _usersLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _usersError = 'Could not load campus accounts.';
        _usersLoading = false;
      });
    }
  }

  Future<void> _loadQueue() async {
    setState(() {
      _queueLoading = true;
      _queueError = null;
    });
    try {
      final page = await widget.controller.api.listComplaints(
        status: 'REPORTED',
        sort: 'priority',
        size: 50,
      );
      if (!mounted) return;
      setState(() {
        _queue = page.items;
        _queueLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _queueError = e.message;
        _queueLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _queueError = 'Could not load the triage queue.';
        _queueLoading = false;
      });
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait<void>(<Future<void>>[_loadUsers(), _loadQueue()]);
  }

  Future<void> _editUser(AdminUserRecord account) async {
    final self = widget.controller.currentUser?.id == account.id;
    final result = await showDialog<_AccountEditResult>(
      context: context,
      builder: (_) => _AccountEditorDialog(
        account: account,
        departments: widget.controller.departments,
        isSelf: self,
      ),
    );
    if (result == null || !mounted) return;
    try {
      await widget.controller.api.updateUser(
        account.id,
        role: result.role,
        departmentId: result.departmentId,
        active: result.active,
      );
      if (!mounted) return;
      _showMessage('${account.fullName} updated. Their sessions were refreshed.');
      await _loadUsers();
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
    } catch (_) {
      if (mounted) _showMessage('Could not update that account.');
    }
  }

  /// Replaces a forgotten password with a new one-time password, so a
  /// supervisor who lost theirs does not need a duplicate account.
  Future<void> _resetPassword(AdminUserRecord account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Reset password for ${account.fullName}?'),
        content: Text(
          'Their current password stops working immediately and their other '
          'sessions are signed out. You will see a new one-time password once.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey<String>('confirm-reset-password'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reset password'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final reset = await widget.controller.api.resetPassword(account.id);
      if (!mounted) return;
      await _loadUsers();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => _TemporaryPasswordDialog(
          title: 'Password reset',
          intro: 'The old password no longer works and their other sessions '
              'were signed out. Give them this one-time password; they must '
              'change it at their next sign-in.',
          user: reset.user,
          temporaryPassword: reset.temporaryPassword,
        ),
      );
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
    } catch (_) {
      if (mounted) _showMessage('Could not reset that password.');
    }
  }

  Future<void> _createAccount() async {
    if (_creating) return;
    final fullName = _name.text.trim();
    final email = _email.text.trim();
    if (fullName.isEmpty || email.isEmpty) {
      setState(() => _createError = 'A name and a college email are required.');
      return;
    }
    if (_newRole == UserRole.staff && _newDepartmentId == null) {
      setState(() => _createError = 'Choose the department for this staff member.');
      return;
    }
    setState(() {
      _creating = true;
      _createError = null;
    });
    try {
      final created = await widget.controller.api.createUser(
        email: email,
        fullName: fullName,
        role: _newRole,
        departmentId: _newDepartmentId,
      );
      if (!mounted) return;
      _name.clear();
      _email.clear();
      setState(() {
        _creating = false;
        _newDepartmentId = null;
      });
      await _loadUsers();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => _TemporaryPasswordDialog(
          title: 'Account created',
          intro: 'Give them this one-time password; they must change it at first sign-in.',
          user: created.user,
          temporaryPassword: created.temporaryPassword,
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _creating = false;
          _createError = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _creating = false;
          _createError = 'Could not create that account.';
        });
      }
    }
  }

  Future<void> _assign(ComplaintSummary issue) async {
    final choice = await showDialog<_AssignChoice>(
      context: context,
      builder: (_) => _AssignComplaintDialog(
        controller: widget.controller,
        complaint: issue,
      ),
    );
    if (choice == null || !mounted) return;
    try {
      await widget.controller.api.transitionComplaint(
        issue.id,
        toStatus: 'ASSIGNED',
        version: issue.version,
        departmentId: choice.departmentId,
        assignedTo: choice.assignedTo,
        note: choice.note,
      );
      if (!mounted) return;
      widget.onChanged();
      await _loadQueue();
      if (mounted) _showMessage('${issue.code} assigned.');
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
      if (e.isConflict) await _loadQueue();
    } catch (_) {
      if (mounted) _showMessage('Could not assign that complaint.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SegmentedButton<_AdminSection>(
              segments: const <ButtonSegment<_AdminSection>>[
                ButtonSegment<_AdminSection>(
                  value: _AdminSection.people,
                  icon: Icon(Icons.groups_2_outlined),
                  label: Text('People'),
                ),
                ButtonSegment<_AdminSection>(
                  value: _AdminSection.assignments,
                  icon: Icon(Icons.assignment_ind_outlined),
                  label: Text('Assign'),
                ),
                ButtonSegment<_AdminSection>(
                  value: _AdminSection.newAccount,
                  icon: Icon(Icons.person_add_alt_1_outlined),
                  label: Text('New'),
                ),
              ],
              selected: <_AdminSection>{_section},
              showSelectedIcon: false,
              onSelectionChanged: (selection) {
                setState(() => _section = selection.first);
              },
            ),
            const SizedBox(height: 16),
            switch (_section) {
              _AdminSection.people => _buildPeople(context),
              _AdminSection.assignments => _buildAssignments(context),
              _AdminSection.newAccount => _buildNewAccount(context),
            },
          ],
        ),
      ),
    );
  }

  Widget _buildPeople(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Campus accounts', style: text.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Every account, its role and its department. Tap a person to change them.',
          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey<String>('admin-search'),
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _loadUsers(),
          decoration: const InputDecoration(
            hintText: 'Search by name or email',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              ChoiceChip(
                label: const Text('Everyone'),
                selected: _roleFilter == null,
                onSelected: (_) {
                  setState(() => _roleFilter = null);
                  _loadUsers();
                },
              ),
              for (final role in UserRole.values) ...<Widget>[
                const SizedBox(width: 6),
                ChoiceChip(
                  label: Text(role.label),
                  selected: _roleFilter == role,
                  onSelected: (_) {
                    setState(() => _roleFilter = role);
                    _loadUsers();
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_usersError != null)
          StatusBanner(message: _usersError!, onAction: _loadUsers)
        else if (_usersLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_users.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('No accounts match this filter.'),
          )
        else
          for (final account in _users)
            _AccountRow(
              account: account,
              isSelf: widget.controller.currentUser?.id == account.id,
              onTap: () => _editUser(account),
              onReset: () => _resetPassword(account),
            ),
      ],
    );
  }

  Widget _buildAssignments(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Waiting for triage', style: text.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Reported complaints that no department owns yet. Assign each one to a '
          'department, and optionally to a staff member.',
          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        if (_queueError != null)
          StatusBanner(message: _queueError!, onAction: _loadQueue)
        else if (_queueLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_queue.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text('Nothing is waiting for triage right now.'),
          )
        else
          for (final issue in _queue)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${issue.code} · ${issue.severity.label}',
                      style: text.bodyMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(issue.title, style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      '${issue.locationName} · ${issue.categoryName}',
                      style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            issue.isOverdue ? 'SLA overdue' : formatRelativeTime(issue.createdAt),
                            style: text.bodyMedium?.copyWith(
                              color: issue.isOverdue ? colors.error : colors.onSurfaceVariant,
                              fontWeight: issue.isOverdue ? FontWeight.w700 : null,
                            ),
                          ),
                        ),
                        FilledButton.icon(
                          key: ValueKey<String>('assign-${issue.id}'),
                          onPressed: () => _assign(issue),
                          icon: const Icon(Icons.alt_route_rounded, size: 18),
                          label: const Text('Assign'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildNewAccount(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final departments = widget.controller.departments;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('New account', style: text.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Create a staff, supervisor or administrator account. The password is '
          'generated here and shown once; the person must change it at first sign-in.',
          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        if (_createError != null) ...<Widget>[
          StatusBanner(message: _createError!),
          const SizedBox(height: 10),
        ],
        TextField(
          key: const ValueKey<String>('new-name'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('new-email'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'College email',
            hintText: 'name@bmu.edu.in',
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<UserRole>(
          initialValue: _newRole,
          decoration: const InputDecoration(labelText: 'Role'),
          items: <DropdownMenuItem<UserRole>>[
            for (final role in <UserRole>[
              UserRole.staff,
              UserRole.supervisor,
              UserRole.admin,
            ])
              DropdownMenuItem<UserRole>(value: role, child: Text(role.label)),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _newRole = value);
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          initialValue: _newDepartmentId,
          decoration: InputDecoration(
            labelText: _newRole == UserRole.staff
                ? 'Department'
                : 'Department (optional)',
          ),
          items: <DropdownMenuItem<String?>>[
            if (_newRole != UserRole.staff)
              const DropdownMenuItem<String?>(value: null, child: Text('No department')),
            for (final d in departments)
              DropdownMenuItem<String?>(value: d.id, child: Text('${d.name} (${d.code})')),
          ],
          onChanged: (value) => setState(() => _newDepartmentId = value),
        ),
        const SizedBox(height: 18),
        PrimaryAction(
          label: 'Create account',
          icon: Icons.person_add_alt_1_rounded,
          busy: _creating,
          onPressed: _createAccount,
        ),
      ],
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.account,
    required this.isSelf,
    required this.onTap,
    required this.onReset,
  });

  final AdminUserRecord account;
  final bool isSelf;
  final VoidCallback onTap;

  /// A new one-time password for this person, shown once. Hidden on your own
  /// account: another administrator has to do that, so the server says the same.
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                backgroundColor: account.active
                    ? colors.primaryContainer
                    : colors.surfaceContainerHighest,
                child: Icon(
                  account.active ? Icons.person_outline_rounded : Icons.person_off_outlined,
                  color: account.active ? colors.onPrimaryContainer : colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isSelf ? '${account.fullName} (you)' : account.fullName,
                      style: text.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account.email,
                      style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(account.role.label, style: text.bodySmall),
                        ),
                        if (account.departmentName != null)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(account.departmentName!, style: text.bodySmall),
                          ),
                        if (!account.active)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: colors.errorContainer,
                            label: Text(
                              'Disabled',
                              style: text.bodySmall?.copyWith(color: colors.onErrorContainer),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!isSelf)
                IconButton(
                  key: ValueKey<String>('reset-password-${account.id}'),
                  tooltip: 'Reset password',
                  onPressed: onReset,
                  icon: const Icon(Icons.key_rounded, size: 20),
                ),
              const SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountEditResult {
  const _AccountEditResult({
    required this.role,
    required this.departmentId,
    required this.active,
  });

  final UserRole role;
  final String? departmentId;
  final bool active;
}

class _AccountEditorDialog extends StatefulWidget {
  const _AccountEditorDialog({
    required this.account,
    required this.departments,
    required this.isSelf,
  });

  final AdminUserRecord account;
  final List<DepartmentModel> departments;
  final bool isSelf;

  @override
  State<_AccountEditorDialog> createState() => _AccountEditorDialogState();
}

class _AccountEditorDialogState extends State<_AccountEditorDialog> {
  late UserRole _role = widget.account.role;
  late String? _departmentId = widget.account.departmentId;
  late bool _active = widget.account.active;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final departmentRequired = _role == UserRole.staff;

    return AlertDialog(
      title: Text(widget.account.fullName),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(widget.account.email, style: text.bodyMedium),
            const SizedBox(height: 14),
            if (widget.isSelf) ...<Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'This is your own account. Ask another administrator to change '
                  'your role or disable it.',
                  style: text.bodyMedium,
                ),
              ),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<UserRole>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: <DropdownMenuItem<UserRole>>[
                for (final role in UserRole.values)
                  DropdownMenuItem<UserRole>(value: role, child: Text(role.label)),
              ],
              onChanged: widget.isSelf
                  ? null
                  : (value) {
                      if (value != null) setState(() => _role = value);
                    },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _departmentId,
              decoration: InputDecoration(
                labelText: departmentRequired ? 'Department' : 'Department (optional)',
                errorText: departmentRequired && _departmentId == null
                    ? 'Staff need a department'
                    : null,
              ),
              items: <DropdownMenuItem<String?>>[
                if (!departmentRequired)
                  const DropdownMenuItem<String?>(value: null, child: Text('No department')),
                for (final d in widget.departments)
                  DropdownMenuItem<String?>(
                    value: d.id,
                    child: Text('${d.name} (${d.code})'),
                  ),
              ],
              onChanged: (value) => setState(() => _departmentId = value),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Account is active'),
              subtitle: const Text('A disabled account cannot sign in.'),
              value: _active,
              onChanged: widget.isSelf
                  ? null
                  : (value) => setState(() => _active = value),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey<String>('save-account'),
          onPressed: departmentRequired && _departmentId == null
              ? null
              : () => Navigator.pop(
                    context,
                    _AccountEditResult(
                      role: _role,
                      departmentId: _departmentId,
                      active: _active,
                    ),
                  ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _TemporaryPasswordDialog extends StatelessWidget {
  const _TemporaryPasswordDialog({
    required this.title,
    required this.intro,
    required this.user,
    required this.temporaryPassword,
  });

  final String title;
  final String intro;
  final AdminUserRecord user;
  final String temporaryPassword;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '${user.fullName} can sign in with ${user.email}. $intro',
              style: text.bodyMedium,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: SelectableText(
                temporaryPassword,
                style: text.titleMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'It is shown only now and cannot be looked up again.',
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: temporaryPassword));
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Copy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class _AssignChoice {
  const _AssignChoice({required this.departmentId, required this.assignedTo, required this.note});

  final String departmentId;
  final String? assignedTo;
  final String? note;
}

class _AssignComplaintDialog extends StatefulWidget {
  const _AssignComplaintDialog({required this.controller, required this.complaint});

  final AppController controller;
  final ComplaintSummary complaint;

  @override
  State<_AssignComplaintDialog> createState() => _AssignComplaintDialogState();
}

class _AssignComplaintDialogState extends State<_AssignComplaintDialog> {
  final TextEditingController _note = TextEditingController();
  late String? _departmentId = widget.complaint.departmentId;
  List<StaffMemberModel> _staff = const <StaffMemberModel>[];
  bool _staffLoading = false;
  String? _assignedTo;
  String? _staffError;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _loadStaff() async {
    final departmentId = _departmentId;
    setState(() {
      _staff = const <StaffMemberModel>[];
      _assignedTo = null;
      _staffError = null;
      _staffLoading = departmentId != null;
    });
    if (departmentId == null) return;
    try {
      final staff = await widget.controller.api.listStaff(departmentId: departmentId);
      if (!mounted) return;
      setState(() {
        _staff = staff;
        _staffLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _staffError = e.message;
        _staffLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _staffError = 'Could not load that department.';
        _staffLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final departments = widget.controller.departments;
    final departmentId = _departmentId;

    return AlertDialog(
      title: Text('Assign ${widget.complaint.code}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(widget.complaint.title, style: text.bodyMedium),
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              initialValue: departmentId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Department'),
              items: <DropdownMenuItem<String?>>[
                for (final d in departments)
                  DropdownMenuItem<String?>(
                    value: d.id,
                    child: Text('${d.name} (${d.code})'),
                  ),
              ],
              onChanged: (value) {
                setState(() => _departmentId = value);
                _loadStaff();
              },
            ),
            const SizedBox(height: 12),
            if (departmentId != null) ...<Widget>[
              if (_staffError != null)
                Text(_staffError!, style: text.bodyMedium?.copyWith(color: colors.error))
              else
                DropdownButtonFormField<String?>(
                  initialValue: _assignedTo,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Assign to'),
                  items: <DropdownMenuItem<String?>>[
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        _staffLoading ? 'Loading staff...' : 'Department pool (unassigned)',
                      ),
                    ),
                    for (final member in _staff)
                      DropdownMenuItem<String?>(
                        value: member.id,
                        child: Text('${member.fullName} · ${member.role.label}'),
                      ),
                  ],
                  onChanged: _staffLoading
                      ? null
                      : (value) => setState(() => _assignedTo = value),
                ),
            ],
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('assign-note'),
              controller: _note,
              minLines: 1,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Why this department owns the issue',
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey<String>('confirm-assign'),
          onPressed: departmentId == null
              ? null
              : () => Navigator.pop(
                    context,
                    _AssignChoice(
                      departmentId: departmentId,
                      assignedTo: _assignedTo,
                      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
                    ),
                  ),
          child: const Text('Assign'),
        ),
      ],
    );
  }
}
