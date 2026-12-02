import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:open_filex/open_filex.dart';
import 'package:rafeg/core/data/request/complaints/complaint_request.dart';
import 'package:rafeg/core/data/response/json_read.dart';
import 'package:rafeg/core/data/response/paged_response.dart';
import 'package:rafeg/core/data/response/provider/complaint_model.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/data_cubit.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/util/route.dart';
import 'package:rafeg/view/professional_services/subscription/widgets/subscription_widgets.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_item.dart';
import 'package:rafeg/view/shared/widgets/dash_list_body.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';
import 'package:rafeg/view/shared/widgets/status_badge.dart';

/// Up to 3 attachments per message (guide section 13).
const _maxAttachments = 3;

extension _StateView on ComplaintState? {
  BadgeTone get tone => switch (this) {
    ComplaintState.open || ComplaintState.inProgress => BadgeTone.info,
    ComplaintState.waitingForReply => BadgeTone.danger,
    ComplaintState.resolved => BadgeTone.success,
    ComplaintState.closed || null => BadgeTone.neutral,
  };
}

String _statusLabel(ComplaintModel complaint) =>
    complaint.status?.labelKey.tr() ?? complaint.statusText;

class _Filter {
  bool openOnly = false;
}

class _ComplaintsCubit extends ListCubit<ComplaintModel> {
  final _Filter filter;

  _ComplaintsCubit._(this.filter)
    : super(
        fetch:
            () => UserCaseState().complaintsUseCase.complaints(
              ComplaintsQuery(
                page: const PageQuery(pageSize: PageQuery.maxPageSize),
                openOnly: filter.openOnly,
              ),
            ),
        parse: ComplaintModel.fromJson,
      );

  factory _ComplaintsCubit() => _ComplaintsCubit._(_Filter());
}

/// Complaints (guide section 13, `BusinessMember`): the ones the business
/// opened to the platform and the customers' complaints the admin shared
/// with it, latest activity first. Not in Figma. Keys unconfirmed
/// (`ComplaintModel`).
class ComplaintsPage extends StatelessWidget {
  const ComplaintsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _ComplaintsCubit(),
      child: const _ComplaintsView(),
    );
  }
}

class _ComplaintsView extends StatefulWidget {
  const _ComplaintsView();

  @override
  State<_ComplaintsView> createState() => _ComplaintsViewState();
}

class _ComplaintsViewState extends State<_ComplaintsView> {
  _ComplaintsCubit get _cubit => context.read<_ComplaintsCubit>();

  @override
  Widget build(BuildContext context) {
    return DashPage(
      title: 'provider.complaints.title'.tr(),
      onAdd: () async {
        await To(context, const NewComplaintPage());
        _cubit.load();
      },
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
            child: DashSwitchRow(
              label: 'provider.complaints.open_only'.tr(),
              value: _cubit.filter.openOnly,
              activeLabel: '',
              inactiveLabel: '',
              onChanged: (value) {
                setState(() => _cubit.filter.openOnly = value);
                _cubit.load();
              },
            ),
          ),
          Expanded(
            child: BlocBuilder<_ComplaintsCubit, ListState<ComplaintModel>>(
              builder:
                  (context, state) => DashListBody<ComplaintModel>(
                    state: state,
                    onRefresh: _cubit.load,
                    emptyKey: 'provider.complaints.empty',
                    itemBuilder:
                        (context, complaint) => DashItemCard(
                          icon: LucideIcons.messageSquareWarning,
                          title:
                              complaint.subject.isEmpty
                                  ? complaint.number
                                  : complaint.subject,
                          badge: StatusBadge(
                            label: _statusLabel(complaint),
                            tone: complaint.status.tone,
                          ),
                          lines: [
                            [
                              complaint.number,
                              complaint.category?.labelKey.tr() ??
                                  complaint.categoryText,
                            ].where((part) => part.isNotEmpty).join(' · '),
                            if (complaint.updatedAt != null)
                              formatDateTime(complaint.updatedAt!),
                          ],
                          onTap:
                              complaint.id == null
                                  ? null
                                  : () async {
                                    await To(
                                      context,
                                      ComplaintDetailsPage(id: complaint.id!),
                                    );
                                    _cubit.load();
                                  },
                        ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Picks up to [_maxAttachments] images (camera or gallery).
class _AttachmentsField extends StatelessWidget {
  final List<String> paths;
  final ValueChanged<List<String>> onChanged;

  const _AttachmentsField({required this.paths, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final path in paths)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  File(path),
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              ),
              PositionedDirectional(
                top: 2,
                end: 2,
                child: Pressable(
                  onTap: () => onChanged([...paths]..remove(path)),
                  child: const CircleAvatar(
                    radius: 10,
                    backgroundColor: AppColors.redDeep,
                    child: Icon(LucideIcons.x, size: 12, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        if (paths.length < _maxAttachments)
          Pressable(
            onTap: () async {
              final picked = await pickImageFromCameraOrGallery(context);
              if (picked != null) onChanged([...paths, picked]);
            },
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.neutralFill,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.fieldBorder),
              ),
              child: const Icon(
                LucideIcons.paperclip,
                size: 20,
                color: AppColors.hint,
              ),
            ),
          ),
      ],
    );
  }
}

/// A new complaint to the platform (`POST business/complaints`, Form):
/// category, subject (200), message (2000), optional booking number of the
/// business, up to 3 attachments.
class NewComplaintPage extends StatelessWidget {
  const NewComplaintPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: const SubmitListener(
        successKey: 'provider.complaints.sent',
        child: _NewComplaintForm(),
      ),
    );
  }
}

class _NewComplaintForm extends StatefulWidget {
  const _NewComplaintForm();

  @override
  State<_NewComplaintForm> createState() => _NewComplaintFormState();
}

class _NewComplaintFormState extends State<_NewComplaintForm> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  final _booking = TextEditingController();
  ComplaintCategory? _category;
  List<String> _attachments = const [];

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    _booking.dispose();
    super.dispose();
  }

  void _send() {
    FocusScope.of(context).unfocus();
    final category = _category;
    // The request can't be built without it; the rest is the backend's 400.
    if (category == null) {
      showMessage('provider.complaints.pick_category'.tr(), value: false);
      return;
    }
    context.read<SubmitCubit>().run(
      () => UserCaseState().complaintsUseCase.create(
        ComplaintRequest(
          category: category,
          subject: _subject.text.trim(),
          message: _message.text.trim(),
          bookingNumber: _booking.text.trim(),
          attachments: [for (final path in _attachments) File(path)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 18);
    return DashPage(
      title: 'provider.complaints.new'.tr(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        children: [
          DashField(
            label: 'provider.complaints.category'.tr(),
            child: DashChoiceChips<ComplaintCategory>(
              options: ComplaintCategory.forServiceProvider,
              labelOf: (category) => category.labelKey.tr(),
              isSelected: (category) => category == _category,
              onTap: (category) => setState(() => _category = category),
            ),
          ),
          gap,
          DashField(
            label: 'provider.complaints.subject'.tr(),
            child: DashTextInput(
              controller: _subject,
              hint: 'provider.complaints.subject_hint'.tr(),
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
            ),
          ),
          gap,
          DashField(
            label: 'provider.complaints.message'.tr(),
            child: DashTextInput(
              controller: _message,
              hint: 'provider.complaints.message_hint'.tr(),
              maxLines: 5,
              inputFormatters: [LengthLimitingTextInputFormatter(2000)],
            ),
          ),
          gap,
          DashField(
            label: 'provider.complaints.booking_number'.tr(),
            optional: true,
            child: DashTextInput(
              controller: _booking,
              hint: 'provider.complaints.booking_number_hint'.tr(),
              textDirection: TextDirection.ltr,
            ),
          ),
          gap,
          DashField(
            label: 'provider.complaints.attachments'.tr(),
            optional: true,
            child: _AttachmentsField(
              paths: _attachments,
              onChanged: (paths) => setState(() => _attachments = paths),
            ),
          ),
          const SizedBox(height: 24),
          DashFormActions(
            saveLabel: 'provider.complaints.send'.tr(),
            onSave: _send,
          ),
        ],
      ),
    );
  }
}

typedef _DetailsCubit = DataCubit<ComplaintModel>;

/// A complaint with its conversation (`GET business/complaints/{id}`):
/// messages in order, the admin as "فريق رفيج", protected attachments
/// downloaded with the token, and a reply box (`POST {id}/messages`, Form,
/// up to 3 attachments; on a shared complaint it reaches the customer).
class ComplaintDetailsPage extends StatelessWidget {
  final int id;

  const ComplaintDetailsPage({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create:
              (_) => _DetailsCubit(
                fetch: () => UserCaseState().complaintsUseCase.complaint(id),
                parse:
                    (data) =>
                        ComplaintModel.fromJson(JsonRead.object(data) ?? {}),
              ),
        ),
        BlocProvider(create: (_) => SubmitCubit()),
      ],
      child: _DetailsView(id: id),
    );
  }
}

class _DetailsView extends StatefulWidget {
  final int id;

  const _DetailsView({required this.id});

  @override
  State<_DetailsView> createState() => _DetailsViewState();
}

class _DetailsViewState extends State<_DetailsView> {
  final _reply = TextEditingController();
  List<String> _attachments = const [];

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _open(ComplaintAttachment attachment) async {
    if (attachment.id == null) return;
    showBoatToast();
    final result = await UserCaseState().complaintsUseCase.attachment(
      widget.id,
      attachment.id!,
      attachment.fileName,
    );
    closeAllLoading();
    final file = result.data;
    if (!result.isSuccess || file == null) {
      showMessage(SubmitCubit.messageOf(result), value: false);
      return;
    }
    final opened = await OpenFilex.open(file.path);
    if (opened.type != ResultType.done) {
      showMessage('provider.complaints.cant_open'.tr(), value: false);
    }
  }

  void _send() {
    FocusScope.of(context).unfocus();
    if (_reply.text.trim().isEmpty) return;
    context.read<SubmitCubit>().run(
      () => UserCaseState().complaintsUseCase.reply(
        widget.id,
        ComplaintReplyRequest(
          message: _reply.text.trim(),
          attachments: [for (final path in _attachments) File(path)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = context.read<_DetailsCubit>();
    return SubmitListener(
      successKey: 'provider.complaints.replied',
      onSuccess: (context, _) {
        _reply.clear();
        setState(() => _attachments = const []);
        details.load();
      },
      child: BlocBuilder<_DetailsCubit, DataState<ComplaintModel>>(
        builder:
            (context, state) => DashPage(
              title: state.value?.number ?? 'provider.complaints.title'.tr(),
              body: DataBody<ComplaintModel>(
                state: state,
                onRefresh: () async {
                  await details.load();
                },
                builder:
                    (context, complaint) => Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(15, 15, 15, 15),
                            children: [
                              DashCard(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            complaint.subject,
                                            style: AppTextStyles.cairo(
                                              14,
                                              weight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        StatusBadge(
                                          label: _statusLabel(complaint),
                                          tone: complaint.status.tone,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      [
                                        complaint.category?.labelKey.tr() ??
                                            complaint.categoryText,
                                        if (complaint.bookingNumber != null)
                                          complaint.bookingNumber!,
                                      ].join(' · '),
                                      style: AppTextStyles.cairo(
                                        11,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              for (final message in complaint.messages)
                                _Bubble(message: message, onOpen: _open),
                            ],
                          ),
                        ),
                        if (complaint.canReply) _replyBox(),
                      ],
                    ),
              ),
            ),
      ),
    );
  }

  Widget _replyBox() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        10 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.fieldBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_attachments.isNotEmpty) ...[
            _AttachmentsField(
              paths: _attachments,
              onChanged: (paths) => setState(() => _attachments = paths),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              if (_attachments.isEmpty)
                Pressable(
                  onTap: () async {
                    final picked = await pickImageFromCameraOrGallery(context);
                    if (picked != null) setState(() => _attachments = [picked]);
                  },
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      LucideIcons.paperclip,
                      size: 20,
                      color: AppColors.hint,
                    ),
                  ),
                ),
              Expanded(
                child: DashTextInput(
                  controller: _reply,
                  hint: 'provider.complaints.reply_hint'.tr(),
                  maxLines: 3,
                  inputFormatters: [LengthLimitingTextInputFormatter(2000)],
                ),
              ),
              Pressable(
                onTap: _send,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    LucideIcons.sendHorizontal,
                    size: 22,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ComplaintMessage message;
  final ValueChanged<ComplaintAttachment> onOpen;

  const _Bubble({required this.message, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final mine = message.fromBusiness;
    final sender =
        mine
            ? 'provider.complaints.you'.tr()
            : message.fromAdmin
            ? 'provider.complaints.rafeg_team'.tr()
            : (message.senderName ?? 'provider.complaints.customer'.tr());
    return Align(
      alignment:
          mine
              ? AlignmentDirectional.centerStart
              : AlignmentDirectional.centerEnd,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color:
              mine
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.fieldBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sender,
              style: AppTextStyles.cairo(
                10.5,
                weight: FontWeight.w800,
                color: mine ? AppColors.primary : AppColors.secondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              message.text,
              style: AppTextStyles.cairo(12.5, lineHeight: 20),
            ),
            for (final attachment in message.attachments)
              Pressable(
                onTap: () => onOpen(attachment),
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.paperclip,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          attachment.fileName,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cairo(
                            11,
                            weight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (message.at != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  formatDateTime(message.at!),
                  style: AppTextStyles.cairo(9.5, color: AppColors.hint),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
