import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/name_key.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_icon_action.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_progress.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/section_heading.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_validation.dart';
import '../../accounts/presentation/account_presentation.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_queries.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/presentation/ledger_refresh.dart';
import '../data/csv_file_picker_provider.dart';
import '../data/csv_import_engine_provider.dart';
import '../data/import_repository_provider.dart';
import '../data/import_storage_preflight_provider.dart';
import '../domain/csv_amount_parser.dart';
import '../domain/csv_date_parser.dart';
import '../domain/csv_encoding.dart';
import '../domain/csv_file_picker.dart';
import '../domain/csv_header_matcher.dart';
import '../domain/csv_import_engine.dart';
import '../domain/csv_layout.dart';
import '../domain/csv_models.dart';
import '../domain/csv_parser.dart';
import '../domain/csv_validation.dart';
import '../domain/import_hash.dart';
import '../domain/import_iban.dart';
import '../domain/import_models.dart';
import '../domain/import_snapshot.dart';
import '../domain/import_storage_preflight.dart';
import '../domain/import_templates.dart';
import 'import_pending_file.dart';
import 'import_presentation.dart';
import 'import_queries.dart';
import 'import_wizard_widgets.dart';

enum _ImportStep { file, account, mapping, review, result }

extension _ImportStepPresentation on _ImportStep {
  int get number => index + 1;

  String title(AppLocalizations l10n) {
    return switch (this) {
      _ImportStep.file => l10n.importStepFile,
      _ImportStep.account => l10n.importStepAccount,
      _ImportStep.mapping => l10n.importStepMapping,
      _ImportStep.review => l10n.importStepReview,
      _ImportStep.result => l10n.importStepResult,
    };
  }
}

/// Five-step CSV import wizard: file/detection, account, mapping, review,
/// atomic commit & result.
class ImportWizardScreen extends ConsumerStatefulWidget {
  const ImportWizardScreen({
    super.key,
    this.initialFile,
    this.clock,
    this.engine,
    this.filePicker,
    this.storagePreflight,
  });

  final CsvPickedFile? initialFile;
  final DateTime Function()? clock;
  final CsvImportEngine? engine;
  final CsvFilePicker? filePicker;
  final ImportStoragePreflight? storagePreflight;

  @override
  ConsumerState<ImportWizardScreen> createState() => _ImportWizardScreenState();
}

class _ImportWizardScreenState extends ConsumerState<ImportWizardScreen>
    with SingleTickerProviderStateMixin {
  late final CsvImportEngine _engine;
  late final CsvFilePicker _filePicker;
  late final ImportStoragePreflight _storagePreflight;
  late final DateTime Function() _clock;
  late final TabController _filterTabController;

  _ImportStep _step = _ImportStep.file;
  CsvPickedFile? _file;
  String? _fileSha256;
  CsvParseConfig _config = const CsvParseConfig();
  CsvParsedLayout? _layout;
  CsvImportMapping _mapping = const CsvImportMapping();
  bool _titleDirectional = false;
  bool _payeeDirectional = false;
  bool _showAdvanced = false;
  bool _mappingChangedFromAuto = false;
  bool _storagePreflightBlocked = false;
  bool _commitPreflightRunning = false;

  bool _loadingReference = true;
  bool _referenceLoaded = false;
  Object? _referenceError;
  List<Account> _allAccounts = <Account>[];
  List<Account> _accounts = <Account>[];
  List<Category> _categories = <Category>[];
  List<ImportMappingTemplate> _mappingTemplates = <ImportMappingTemplate>[];
  ImportMappingTemplate? _appliedTemplate;
  bool _appliedTemplateIsPrefix = false;
  CsvImportMapping? _appliedTemplateMapping;
  CsvDateFormat? _appliedTemplateDateFormat;
  CsvNumberFormat? _appliedTemplateNumberFormat;
  Future<void>? _initialReferenceLoad;
  bool _saveAccountIban = true;

  bool _loadingLayout = false;
  Object? _layoutError;
  CsvCancelToken? _layoutToken;
  int _layoutGeneration = 0;

  String? _accountId;
  ImportBatch? _duplicateFileBatch;
  Set<String> _activeSlots = <String>{};
  Map<String, String?> _lastUsedCategoryIds = <String, String?>{};

  bool _previewLoading = false;
  Object? _previewError;
  CsvValidationResult? _previewResult;
  int _previewGeneration = 0;

  bool _reviewLoading = false;
  Object? _reviewError;
  CsvValidationResult? _reviewResult;
  CsvCancelToken? _reviewToken;
  int _reviewGeneration = 0;
  int _reviewProcessed = 0;
  int _reviewTotal = 0;
  int _reviewTabIndex = 0;

  final Map<int, String?> _categoryOverrides = <int, String?>{};
  int? _lastCorrectedRecordIndex;

  bool _committing = false;
  int _commitProcessed = 0;
  int _commitTotal = 0;
  Object? _commitError;
  ImportBatch? _committedBatch;
  CsvValidationResult? _committedValidation;
  bool _resultUndone = false;
  Object? _resultUndoError;
  bool _forcePop = false;

  DateTime get _now => _clock();

  CsvParsedLayout? _cachedIbanLayout;
  CsvImportMapping? _cachedIbanMapping;
  CsvOwnIbanAnalysis? _cachedIbanAnalysis;

  CsvOwnIbanAnalysis? get _ownIbanAnalysis {
    final CsvParsedLayout? layout = _layout;
    if (layout == null || layout.columns.isEmpty) {
      return null;
    }
    if (identical(layout, _cachedIbanLayout) &&
        identical(_mapping, _cachedIbanMapping) &&
        _cachedIbanAnalysis != null) {
      return _cachedIbanAnalysis;
    }
    final CsvOwnIbanAnalysis analysis = analyzeCsvOwnIbans(
      layout: layout,
      mapping: _mapping,
    );
    _cachedIbanLayout = layout;
    _cachedIbanMapping = _mapping;
    _cachedIbanAnalysis = analysis;
    return analysis;
  }

  Account? get _selectedActiveAccount {
    final String? id = _accountId;
    if (id == null) {
      return null;
    }
    for (final Account account in _accounts) {
      if (account.id == id) {
        return account;
      }
    }
    return null;
  }

  List<CsvBlockingIssue> get _ibanBlockers {
    final CsvOwnIbanAnalysis? analysis = _ownIbanAnalysis;
    if (analysis == null) {
      return const <CsvBlockingIssue>[];
    }
    return validateOwnIbanForAccount(
      analysis: analysis,
      allAccounts: _allAccounts,
      selectedAccount: _selectedActiveAccount,
    );
  }

  bool get _shouldSaveAccountIban {
    if (!_saveAccountIban) {
      return false;
    }
    final CsvOwnIbanAnalysis? analysis = _ownIbanAnalysis;
    if (analysis == null) {
      return false;
    }
    return shouldOfferAccountIbanSave(
      analysis: analysis,
      selectedAccount: _selectedActiveAccount,
      allAccounts: _allAccounts,
    );
  }

  bool get _templateModified {
    final CsvImportMapping? applied = _appliedTemplateMapping;
    if (applied == null) {
      return false;
    }
    return jsonEncode(csvMappingToJson(_mapping)) !=
            jsonEncode(csvMappingToJson(applied)) ||
        _config.dateFormatOverride != _appliedTemplateDateFormat ||
        _config.numberFormatOverride != _appliedTemplateNumberFormat;
  }

  int _appliedTemplateColumns() {
    final ImportMappingTemplate? template = _appliedTemplate;
    if (template == null) {
      return 0;
    }
    return decodeHeaderSignature(template.headerSignature)?.length ?? 0;
  }

  @override
  void initState() {
    super.initState();
    _engine = widget.engine ?? ref.read(csvImportEngineProvider);
    _filePicker = widget.filePicker ?? ref.read(csvFilePickerProvider);
    _storagePreflight =
        widget.storagePreflight ?? ref.read(importStoragePreflightProvider);
    _clock = widget.clock ?? DateTime.now;
    _filterTabController = TabController(length: 6, vsync: this);
    _filterTabController.addListener(_handleTabChanged);
    final Future<void> referenceLoad = _loadReferenceData(initial: true);
    _initialReferenceLoad = referenceLoad;
    unawaited(referenceLoad);
    final CsvPickedFile? initial = widget.initialFile;
    if (initial != null) {
      unawaited(_setFile(initial));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final CsvPickedFile? pending = ref
          .read(pendingImportFileProvider.notifier)
          .take();
      if (pending != null) {
        unawaited(_setFile(pending));
      }
    });
  }

  void _handleTabChanged() {
    if (!mounted || _filterTabController.indexIsChanging) {
      return;
    }
    if (_reviewTabIndex != _filterTabController.index) {
      setState(() => _reviewTabIndex = _filterTabController.index);
    }
  }

  @override
  void dispose() {
    _layoutToken?.cancel();
    _reviewToken?.cancel();
    _filterTabController.removeListener(_handleTabChanged);
    _filterTabController.dispose();
    // No temporary file is written; in-memory bytes are released with state.
    super.dispose();
  }

  Future<void> _loadReferenceData({bool initial = false}) async {
    if (!initial && mounted) {
      setState(() {
        _loadingReference = true;
        _referenceError = null;
      });
    }
    try {
      final List<Account> allAccounts = await ref.read(
        allAccountsProvider.future,
      );
      final List<Account> accounts = allAccounts
          .where((Account account) => account.archivedAt == null)
          .toList(growable: false);
      final List<Category> categories = await ref.read(
        activeCategoriesProvider.future,
      );
      List<ImportMappingTemplate> templates = _mappingTemplates;
      try {
        templates = await ref
            .read(importRepositoryProvider)
            .getMappingTemplates();
      } on Object {
        // Templates only prefill; a read failure never blocks the import.
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _allAccounts = allAccounts;
        _accounts = accounts;
        _categories = categories;
        _mappingTemplates = templates;
        _loadingReference = false;
        _referenceLoaded = true;
        _referenceError = null;
      });
      if (_step == _ImportStep.mapping &&
          _layout != null &&
          _accountId != null) {
        unawaited(_refreshPreview());
      }
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingReference = false;
        _referenceError = error;
      });
    }
  }

  Future<void> _pickFile() async {
    try {
      final CsvPickedFile? picked = await _filePicker.pickCsvFile();
      if (picked == null || !mounted) {
        return;
      }
      await _setFile(picked);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _layoutError = error);
    }
  }

  Future<void> _setFile(CsvPickedFile file) async {
    _layoutToken?.cancel();
    _reviewToken?.cancel();
    _layoutGeneration++;
    _previewGeneration++;
    _reviewGeneration++;
    final String sha = importFileSha256(file.bytes);
    setState(() {
      _file = file;
      _fileSha256 = sha;
      _config = const CsvParseConfig();
      _layout = null;
      _layoutError = null;
      _loadingLayout = false;
      _layoutToken = null;
      _mapping = const CsvImportMapping();
      _titleDirectional = false;
      _payeeDirectional = false;
      _showAdvanced = false;
      _appliedTemplate = null;
      _appliedTemplateIsPrefix = false;
      _appliedTemplateMapping = null;
      _appliedTemplateDateFormat = null;
      _appliedTemplateNumberFormat = null;
      _saveAccountIban = true;
      _previewResult = null;
      _previewError = null;
      _previewLoading = false;
      _mappingChangedFromAuto = false;
      _storagePreflightBlocked = false;
      _reviewResult = null;
      _reviewError = null;
      _reviewLoading = false;
      _reviewToken = null;
      _reviewProcessed = 0;
      _reviewTotal = 0;
      _categoryOverrides.clear();
      _lastCorrectedRecordIndex = null;
      _committing = false;
      _commitError = null;
      _committedBatch = null;
      _committedValidation = null;
      _resultUndone = false;
      _resultUndoError = null;
      _duplicateFileBatch = null;
      _step = _ImportStep.file;
    });
    unawaited(_checkDuplicateFile(sha));
    if (file.size > csvMaxFileSizeBytes) {
      if (!mounted) {
        return;
      }
      setState(() {
        _layout = const CsvParsedLayout(
          encoding: CsvEncoding.utf8,
          encodingRequiresChoice: false,
          delimiter: CsvDelimiter.semicolon,
          records: <CsvRecord>[],
          headerRecordIndex: null,
          headerLineNumber: 0,
          headerConfident: false,
          columns: <CsvColumn>[],
          dataRecords: <CsvRecord>[],
          blockingIssues: <CsvBlockingIssue>[
            CsvBlockingIssue(
              'fileTooLarge',
              'Die Datei ist größer als 20 MB und kann nicht importiert werden.',
            ),
          ],
        );
      });
      return;
    }
    await _runLayout();
  }

  Future<void> _checkDuplicateFile(String sha) async {
    try {
      final ImportBatch? batch = await ref
          .read(importRepositoryProvider)
          .findCommittedBatchByFileHash(sha);
      if (!mounted || _fileSha256 != sha) {
        return;
      }
      setState(() => _duplicateFileBatch = batch);
    } on Object {
      // The duplicate-file hint is non-blocking; ignore read errors here.
    }
  }

  Future<void> _runLayout() async {
    final CsvPickedFile? file = _file;
    if (file == null || file.size > csvMaxFileSizeBytes) {
      return;
    }
    _layoutToken?.cancel();
    final CsvCancelToken token = CsvCancelToken();
    _layoutToken = token;
    final int generation = ++_layoutGeneration;
    setState(() {
      _loadingLayout = true;
      _layoutError = null;
    });
    try {
      final Future<void>? referenceLoad = _initialReferenceLoad;
      if (referenceLoad != null && !_referenceLoaded) {
        await referenceLoad;
        if (!mounted || generation != _layoutGeneration) {
          return;
        }
      }
      CsvParsedLayout layout = await _engine.parseLayout(
        file.bytes,
        _config,
        cancelToken: token,
      );
      if (!mounted || generation != _layoutGeneration) {
        return;
      }
      CsvImportMapping mapping = const CsvImportMapping();
      CsvParseConfig nextConfig = _config;
      ImportMappingTemplate? appliedTemplate;
      bool appliedPrefix = false;
      CsvImportMapping? appliedMapping;
      CsvDateFormat? appliedDateFormat;
      CsvNumberFormat? appliedNumberFormat;

      if (layout.columns.isNotEmpty && layout.hasHeader) {
        final List<String> normalizedHeaders = normalizedHeaderNames(
          layout.columns,
        );
        final ImportMappingTemplate? selected = selectImportMappingTemplate(
          templates: _mappingTemplates,
          normalizedHeaders: normalizedHeaders,
        );
        ImportTemplatePayload? payload;
        if (selected != null) {
          try {
            payload = decodeImportTemplate(selected.mappingSnapshot);
          } on Object {
            payload = null;
          }
        }
        if (selected != null && payload != null) {
          if (nextConfig.headerLineOverride == null &&
              payload.headerLineNumber != null &&
              layout.records.any(
                (CsvRecord record) =>
                    record.lineNumber == payload!.headerLineNumber,
              )) {
            final int templateHeaderLine = payload.headerLineNumber!;
            if (templateHeaderLine == layout.headerLineNumber) {
              nextConfig = nextConfig.copyWith(
                headerLineOverride: templateHeaderLine,
              );
            } else {
              final CsvParsedLayout candidate = await _engine.parseLayout(
                file.bytes,
                _config.copyWith(headerLineOverride: templateHeaderLine),
                cancelToken: token,
              );
              if (!mounted || generation != _layoutGeneration) {
                return;
              }
              final List<String>? templateHeaders = decodeHeaderSignature(
                selected.headerSignature,
              );
              if (candidate.hasHeader &&
                  candidate.columns.isNotEmpty &&
                  templateHeaders != null) {
                final List<String> candidateHeaders = normalizedHeaderNames(
                  candidate.columns,
                );
                bool matches =
                    candidateHeaders.length >= templateHeaders.length;
                for (int i = 0; matches && i < templateHeaders.length; i++) {
                  if (candidateHeaders[i] != templateHeaders[i]) {
                    matches = false;
                  }
                }
                if (matches) {
                  layout = candidate;
                  nextConfig = nextConfig.copyWith(
                    headerLineOverride: templateHeaderLine,
                  );
                }
              }
            }
          }

          final Set<String> activeCategoryIds = <String>{
            for (final Category category in _categories)
              if (category.archivedAt == null) category.id,
          };
          String? fallback =
              payload.mapping.fallbackCategoryId ?? selected.fallbackCategoryId;
          if (fallback != null && !activeCategoryIds.contains(fallback)) {
            fallback = null;
          }
          mapping = payload.mapping.copyWith(fallbackCategoryId: fallback);
          if (nextConfig.dateFormatOverride == null &&
              payload.dateFormat != null) {
            nextConfig = nextConfig.copyWith(
              dateFormatOverride: payload.dateFormat,
            );
          }
          if (nextConfig.numberFormatOverride == null &&
              payload.numberFormat != null) {
            nextConfig = nextConfig.copyWith(
              numberFormatOverride: payload.numberFormat,
            );
          }
          final List<String>? templateHeaders = decodeHeaderSignature(
            selected.headerSignature,
          );
          final List<String> currentHeaders = normalizedHeaderNames(
            layout.columns,
          );
          appliedTemplate = selected;
          appliedPrefix =
              templateHeaders == null ||
              templateHeaders.length != currentHeaders.length;
          appliedMapping = mapping;
          appliedDateFormat = nextConfig.dateFormatOverride;
          appliedNumberFormat = nextConfig.numberFormatOverride;
        }
      }
      if (appliedTemplate == null) {
        mapping = layout.columns.isEmpty
            ? const CsvImportMapping()
            : autoMapCsvColumns(layout.columns);
      }
      setState(() {
        _layout = layout;
        _config = nextConfig;
        _loadingLayout = false;
        _layoutToken = null;
        _mapping = mapping;
        _mappingChangedFromAuto = false;
        _storagePreflightBlocked = false;
        _titleDirectional = mapping.title.hasDirectionalSources;
        _payeeDirectional = mapping.payee.hasDirectionalSources;
        _appliedTemplate = appliedTemplate;
        _appliedTemplateIsPrefix = appliedPrefix;
        _appliedTemplateMapping = appliedMapping;
        _appliedTemplateDateFormat = appliedDateFormat;
        _appliedTemplateNumberFormat = appliedNumberFormat;
        _previewResult = null;
        _previewError = null;
        _reviewResult = null;
        _categoryOverrides.clear();
        _lastCorrectedRecordIndex = null;
        if (layout.encodingRequiresChoice) {
          _showAdvanced = true;
        }
      });
      if (_step == _ImportStep.mapping && _accountId != null) {
        unawaited(_refreshPreview());
      }
    } on CsvTaskCancelled {
      if (mounted && generation == _layoutGeneration) {
        setState(() {
          _loadingLayout = false;
          _layoutToken = null;
        });
      }
    } on Object catch (error) {
      if (mounted && generation == _layoutGeneration) {
        setState(() {
          _loadingLayout = false;
          _layoutToken = null;
          _layoutError = error;
        });
      }
    }
  }

  void _cancelLayout() {
    _layoutToken?.cancel();
    _layoutToken = null;
    _layoutGeneration++;
    if (mounted) {
      setState(() => _loadingLayout = false);
    }
  }

  void _updateConfig(CsvParseConfig next, {bool affectsLayout = true}) {
    setState(() {
      _config = next;
      if (affectsLayout) {
        _previewResult = null;
      }
      _previewError = null;
      _reviewResult = null;
      _storagePreflightBlocked = false;
    });
    if (affectsLayout) {
      unawaited(_runLayout());
    } else if (_step == _ImportStep.mapping && _accountId != null) {
      unawaited(_refreshPreview());
    }
  }

  Account? _activeAccountForIban(String? iban) {
    if (iban == null) {
      return null;
    }
    final Account? match = findAccountByIban(iban, _allAccounts);
    if (match == null || match.archivedAt != null) {
      return null;
    }
    return match;
  }

  void _updateMapping(CsvImportMapping next) {
    final CsvParsedLayout? layout = _layout;
    Account? matchedActive;
    if (layout != null) {
      final CsvOwnIbanAnalysis analysis = analyzeCsvOwnIbans(
        layout: layout,
        mapping: next,
      );
      matchedActive = _activeAccountForIban(analysis.singleIban);
    }
    setState(() {
      _mapping = next;
      _mappingChangedFromAuto = true;
      _previewError = null;
      _reviewResult = null;
      _storagePreflightBlocked = false;
      _categoryOverrides.clear();
      _lastCorrectedRecordIndex = null;
      if (matchedActive != null) {
        _accountId = matchedActive.id;
        _saveAccountIban = true;
      }
    });
    if (_step == _ImportStep.mapping && _accountId != null) {
      unawaited(_refreshPreview());
    }
  }

  Future<void> _goToAccount() async {
    if (_loadingLayout ||
        _layout == null ||
        _layout!.blockingIssues.isNotEmpty) {
      return;
    }
    if (!_referenceLoaded && _referenceError == null) {
      await _loadReferenceData();
    }
    if (!mounted || !_referenceLoaded) {
      return;
    }
    final CsvOwnIbanAnalysis? analysis = _ownIbanAnalysis;
    final Account? matchedActive = _activeAccountForIban(analysis?.singleIban);
    setState(() {
      _step = _ImportStep.account;
      if (matchedActive != null) {
        _accountId = matchedActive.id;
        _saveAccountIban = true;
      } else if (_accountId != null &&
          !_accounts.any((Account account) => account.id == _accountId)) {
        _accountId = null;
      }
      if (_accountId == null && _accounts.length == 1) {
        _accountId = _accounts.first.id;
      }
      _saveAccountIban = true;
    });
  }

  void _selectAccount(String id) {
    setState(() {
      _accountId = id;
      _saveAccountIban = true;
      _previewResult = null;
      _previewError = null;
      _reviewResult = null;
      _storagePreflightBlocked = false;
      _categoryOverrides.clear();
      _lastCorrectedRecordIndex = null;
    });
  }

  void _goToMapping() {
    if (_accountId == null || _layout == null) {
      return;
    }
    setState(() {
      _step = _ImportStep.mapping;
      _previewResult = null;
      _previewError = null;
      _reviewResult = null;
      _storagePreflightBlocked = false;
      _categoryOverrides.clear();
      _lastCorrectedRecordIndex = null;
    });
    unawaited(_refreshPreview());
  }

  CsvValidationRequest _validationRequest({List<CsvRecord>? records}) {
    final CsvParsedLayout layout = _layout!;
    return CsvValidationRequest(
      columns: layout.columns,
      dataRecords: records ?? layout.dataRecords,
      mapping: _mapping,
      config: _config,
      accountId: _accountId!,
      today: WallClock.formatDate(_now),
      activeCategories: <CsvCategoryOption>[
        for (final Category category in _categories)
          if (category.archivedAt == null)
            CsvCategoryOption(id: category.id, name: category.name),
      ],
      lastUsedCategoryIdsByKey: _lastUsedCategoryIds,
      activeImportSlots: _activeSlots,
      ownAccountIbans: <String>{
        for (final Account account in _allAccounts)
          if (normalizeIban(account.iban) case final String iban) iban,
      },
    );
  }

  Future<void> _refreshPreview() async {
    if (_layout == null ||
        _accountId == null ||
        !_referenceLoaded ||
        _layout!.columns.isEmpty) {
      return;
    }
    final int generation = ++_previewGeneration;
    setState(() {
      _previewLoading = true;
      _previewError = null;
    });
    try {
      final repo = ref.read(importRepositoryProvider);
      final Set<String> slots = await repo.activeImportSlots(_accountId!);
      final Map<String, String?> lastUsed = await repo
          .lastUsedCategoryIdsByKey();
      if (!mounted || generation != _previewGeneration) {
        return;
      }
      _activeSlots = slots;
      _lastUsedCategoryIds = lastUsed;
      final List<CsvRecord> previewRecords = _layout!.dataRecords
          .take(10)
          .toList(growable: false);
      final CsvValidationResult result = await _engine.validate(
        _validationRequest(records: previewRecords),
      );
      if (!mounted || generation != _previewGeneration) {
        return;
      }
      setState(() {
        _previewResult = result;
        _previewLoading = false;
      });
    } on Object catch (error) {
      if (mounted && generation == _previewGeneration) {
        setState(() {
          _previewError = error;
          _previewLoading = false;
        });
      }
    }
  }

  void _startReview() {
    if (_layout == null || _accountId == null || _ibanBlockers.isNotEmpty) {
      return;
    }
    _reviewToken?.cancel();
    final CsvCancelToken token = CsvCancelToken();
    _reviewToken = token;
    final int generation = ++_reviewGeneration;
    setState(() {
      _step = _ImportStep.review;
      _reviewLoading = true;
      _reviewError = null;
      _reviewResult = null;
      _reviewProcessed = 0;
      _reviewTotal = _layout!.dataRecords.length;
      _categoryOverrides.clear();
      _lastCorrectedRecordIndex = null;
      _reviewTabIndex = 0;
    });
    _filterTabController.index = 0;
    unawaited(_runReview(generation, token));
  }

  Future<void> _runReview(int generation, CsvCancelToken token) async {
    try {
      final repo = ref.read(importRepositoryProvider);
      final Set<String> slots = await repo.activeImportSlots(_accountId!);
      final Map<String, String?> lastUsed = await repo
          .lastUsedCategoryIdsByKey();
      if (!mounted || generation != _reviewGeneration) {
        return;
      }
      _activeSlots = slots;
      _lastUsedCategoryIds = lastUsed;
      final CsvValidationResult result = await _engine.validate(
        _validationRequest(),
        cancelToken: token,
        onProgress: (int processed, int total) {
          if (!mounted || generation != _reviewGeneration) {
            return;
          }
          setState(() {
            _reviewProcessed = processed;
            _reviewTotal = total;
          });
        },
      );
      if (!mounted || generation != _reviewGeneration) {
        return;
      }
      setState(() {
        _reviewResult = result;
        _reviewLoading = false;
        _reviewToken = null;
      });
      _filterTabController.index = 0;
    } on CsvTaskCancelled {
      // Cancel already switched back to mapping.
    } on Object catch (error) {
      if (mounted && generation == _reviewGeneration) {
        setState(() {
          _reviewError = error;
          _reviewLoading = false;
          _reviewToken = null;
        });
      }
    }
  }

  void _cancelReview() {
    _reviewToken?.cancel();
    _reviewToken = null;
    _reviewGeneration++;
    if (mounted) {
      setState(() {
        _reviewLoading = false;
        _step = _ImportStep.mapping;
      });
    }
  }

  void _backToMappingFromReview() {
    _reviewToken?.cancel();
    _reviewToken = null;
    _reviewGeneration++;
    setState(() {
      _reviewLoading = false;
      _step = _ImportStep.mapping;
    });
    unawaited(_refreshPreview());
  }

  String? _effectiveCategoryId(CsvValidatedRow row) {
    return _categoryOverrides.containsKey(row.recordIndex)
        ? _categoryOverrides[row.recordIndex]
        : row.categoryId;
  }

  Future<void> _editRowCategory(CsvValidatedRow row) async {
    final ImportCategorySelection? selection = await showImportCategorySheet(
      context: context,
      categories: _categories,
      selectedCategoryId: _effectiveCategoryId(row),
    );
    if (selection == null || !mounted) {
      return;
    }
    setState(() {
      _categoryOverrides[row.recordIndex] = selection.categoryId;
      _lastCorrectedRecordIndex = row.recordIndex;
    });
  }

  void _applyCategoryToAllWithSameRecipient() {
    final CsvValidationResult? result = _reviewResult;
    final int? correctedIndex = _lastCorrectedRecordIndex;
    if (result == null || correctedIndex == null) {
      return;
    }
    CsvValidatedRow? corrected;
    for (final CsvValidatedRow row in result.rows) {
      if (row.recordIndex == correctedIndex) {
        corrected = row;
        break;
      }
    }
    if (corrected == null) {
      return;
    }
    final String? key = corrected.categoryKey;
    if (key == null || key.isEmpty) {
      setState(() => _lastCorrectedRecordIndex = null);
      return;
    }
    final String? categoryId = _categoryOverrides[correctedIndex];
    setState(() {
      for (final CsvValidatedRow row in result.rows) {
        if (row.categoryKey == key) {
          _categoryOverrides[row.recordIndex] = categoryId;
        }
      }
      _lastCorrectedRecordIndex = null;
    });
  }

  Future<void> _startCommit() async {
    final CsvValidationResult? result = _reviewResult;
    final CsvParsedLayout? layout = _layout;
    final CsvPickedFile? file = _file;
    final String? accountId = _accountId;
    if (_committing ||
        _commitPreflightRunning ||
        result == null ||
        layout == null ||
        file == null ||
        accountId == null ||
        _ibanBlockers.isNotEmpty ||
        !result.canImport) {
      return;
    }
    setState(() => _commitPreflightRunning = true);
    bool preflightAllowed = true;
    try {
      final ImportStoragePreflightResult preflight = await _storagePreflight
          .check(estimatedBytes: estimateImportRequiredBytes(file.size));
      preflightAllowed = preflight.allowed;
    } on Object {
      // Preflight is best-effort; SQLite rollback remains the safety net.
    }
    if (!mounted) {
      return;
    }
    if (!preflightAllowed) {
      setState(() {
        _storagePreflightBlocked = true;
        _commitPreflightRunning = false;
      });
      return;
    }
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final DateTime importedAt = _now;
    final CsvValidationSummary summary = result.summary;
    setState(() {
      _step = _ImportStep.result;
      _storagePreflightBlocked = false;
      _commitPreflightRunning = false;
      _committing = true;
      _commitProcessed = 0;
      _commitTotal = summary.importable;
      _commitError = null;
      _committedBatch = null;
      _committedValidation = result;
      _resultUndone = false;
      _resultUndoError = null;
    });
    final String batchId = generateUuidV7();
    final String snapshot = encodeImportSnapshot(
      mapping: _mapping,
      config: _config,
      encoding: layout.encoding,
      delimiter: layout.delimiter,
      headerless: !layout.hasHeader,
      headerLineNumber: layout.hasHeader ? layout.headerLineNumber : null,
      columns: layout.columns,
      resolvedDateFormat: result.dateFormat,
      resolvedNumberFormat: result.numberFormat,
    );
    final ImportBatch batch = ImportBatch(
      id: batchId,
      accountId: accountId,
      fileName: file.fileName,
      fileSha256: _fileSha256!,
      fileSize: file.size,
      importedAt: importedAt.toUtc(),
      status: ImportBatchStatus.committed,
      mappingSnapshot: snapshot,
      rowsTotal: summary.rowsTotal,
      rowsImported: summary.importable,
      rowsDuplicate: summary.duplicate,
      rowsSkipped: summary.skipped,
      rowsWarning: summary.warning,
      rowsError: summary.error,
      dateMin: summary.dateMin,
      dateMax: summary.dateMax,
      sumExpenseCents: summary.sumExpenseCents,
      sumIncomeCents: summary.sumIncomeCents,
    );
    final List<ImportProblem> problems = buildImportProblems(
      result: result,
      batchId: batchId,
      idGenerator: generateUuidV7,
    );
    final List<Transaction> transactions = buildImportedTransactions(
      result: result,
      batchId: batchId,
      accountId: accountId,
      idGenerator: generateUuidV7,
      categoryOverrides: _categoryOverrides,
    );
    ImportMappingTemplate? templateToSave;
    if (layout.hasHeader && layout.columns.isNotEmpty) {
      final String signature = encodeHeaderSignature(
        normalizedHeaderNames(layout.columns),
      );
      final String templateId =
          _appliedTemplate != null &&
              _appliedTemplate!.headerSignature == signature
          ? _appliedTemplate!.id
          : generateUuidV7();
      final Set<String> activeCategoryIds = <String>{
        for (final Category category in _categories)
          if (category.archivedAt == null) category.id,
      };
      final String? fallbackId =
          _mapping.fallbackCategoryId != null &&
              activeCategoryIds.contains(_mapping.fallbackCategoryId)
          ? _mapping.fallbackCategoryId
          : null;
      templateToSave = ImportMappingTemplate(
        id: templateId,
        headerSignature: signature,
        mappingSnapshot: encodeImportTemplate(
          mapping: _mapping.copyWith(fallbackCategoryId: fallbackId),
          config: _config,
          headerLineNumber: layout.headerLineNumber,
          resolvedDateFormat: result.dateFormat,
          resolvedNumberFormat: result.numberFormat,
        ),
        fallbackCategoryId: fallbackId,
      );
    }
    final String? accountIbanToSave = _shouldSaveAccountIban
        ? _ownIbanAnalysis?.singleIban
        : null;
    try {
      await container
          .read(importRepositoryProvider)
          .commitBatch(
            batch: batch,
            problems: problems,
            transactions: transactions,
            mappingTemplate: templateToSave,
            accountIban: accountIbanToSave,
            now: importedAt,
            onProgress: (int processed, int total) {
              if (!mounted) {
                return;
              }
              setState(() {
                _commitProcessed = processed;
                _commitTotal = total;
              });
            },
          );
      if (!mounted) {
        return;
      }
      refreshLedgerAfterMutation(container);
      if (accountIbanToSave != null) {
        container.invalidate(allAccountsProvider);
        container.invalidate(activeAccountsProvider);
      }
      container.invalidate(importHistoryProvider);
      container.invalidate(importBatchDetailProvider(batchId));
      setState(() {
        _committing = false;
        _committedBatch = batch;
        _committedValidation = result;
        _commitError = null;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _committing = false;
        _commitError = error;
        _committedBatch = null;
        _committedValidation = result;
      });
    }
  }

  Future<void> _openResultDetails() async {
    final ImportBatch? batch = _committedBatch;
    if (batch == null) {
      return;
    }
    await ImportBatchDetailRoute(batchId: batch.id).push<void>(context);
    if (!mounted) {
      return;
    }
    try {
      final ImportBatch? current = await ref
          .read(importRepositoryProvider)
          .getBatch(batch.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _resultUndone = current?.status == ImportBatchStatus.undone;
        if (current?.status == ImportBatchStatus.undone) {
          _resultUndoError = null;
        }
      });
    } on Object {
      // Keep the last known result state if the refresh fails.
    }
  }

  Future<void> _undoFromResult({required bool confirm}) async {
    final ImportBatch? batch = _committedBatch;
    final CsvValidationResult? result = _committedValidation;
    if (batch == null || result == null) {
      return;
    }
    if (confirm) {
      final AppLocalizations l10n = context.l10n;
      final bool? confirmed = await showAppDialog<bool>(
        context: context,
        title: l10n.importUndoDialogTitle,
        content: Text(l10n.importUndoDialogBody(result.summary.importable)),
        actions: <Widget>[
          Builder(
            builder: (BuildContext dialogContext) => TextButton(
              key: const ValueKey<String>('import-result-undo-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.actionCancel),
            ),
          ),
          Builder(
            builder: (BuildContext dialogContext) => FilledButton(
              key: const ValueKey<String>('import-result-undo-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.importUndoConfirm),
            ),
          ),
        ],
      );
      if (confirmed != true || !mounted) {
        return;
      }
    }
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    setState(() => _resultUndoError = null);
    try {
      await container
          .read(importRepositoryProvider)
          .undoBatch(batch.id, _now.toUtc());
      refreshLedgerAfterMutation(container);
      container.invalidate(importHistoryProvider);
      container.invalidate(importBatchDetailProvider(batch.id));
      if (!mounted) {
        return;
      }
      setState(() => _resultUndone = true);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _resultUndoError = error);
    }
  }

  void _popWizard() {
    if (!mounted) {
      return;
    }
    if (_forcePop || _canPopNormally) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _forcePop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).maybePop();
      }
    });
  }

  bool get _canPopNormally {
    if (_committing) {
      return false;
    }
    return _step == _ImportStep.result ||
        (_step == _ImportStep.file && _file == null);
  }

  Future<void> _confirmAbort() async {
    if (_file == null || _committedBatch != null) {
      _popWizard();
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showAppDialog<bool>(
      context: context,
      title: l10n.importAbortDialogTitle,
      content: Text(l10n.importAbortDialogBody),
      actions: <Widget>[
        Builder(
          builder: (BuildContext dialogContext) => TextButton(
            key: const ValueKey<String>('import-abort-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
        ),
        Builder(
          builder: (BuildContext dialogContext) => FilledButton(
            key: const ValueKey<String>('import-abort-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.importAbortConfirm),
          ),
        ),
      ],
    );
    if (confirmed != true || !mounted) {
      return;
    }
    _layoutToken?.cancel();
    _reviewToken?.cancel();
    _popWizard();
  }

  Future<void> _handleBack() async {
    if (_committing) {
      return;
    }
    switch (_step) {
      case _ImportStep.file:
        if (_file == null) {
          _popWizard();
        } else {
          await _confirmAbort();
        }
      case _ImportStep.account:
        setState(() => _step = _ImportStep.file);
      case _ImportStep.mapping:
        setState(() => _step = _ImportStep.account);
      case _ImportStep.review:
        _backToMappingFromReview();
      case _ImportStep.result:
        _popWizard();
    }
  }

  void _goToHistory() {
    _popWizard();
  }

  Future<void> _createAccount() async {
    final String? detectedIban = _ownIbanAnalysis?.singleIban;
    final Account? created = await AccountCreateRoute(initialIban: detectedIban)
        .push<Account>(context);
    if (!mounted) {
      return;
    }
    ref.invalidate(activeAccountsProvider);
    ref.invalidate(allAccountsProvider);
    await _loadReferenceData();
    if (!mounted) {
      return;
    }
    if (created != null) {
      setState(() {
        _accountId = created.id;
        _saveAccountIban = true;
        _previewResult = null;
        _previewError = null;
        _reviewResult = null;
        _storagePreflightBlocked = false;
        _categoryOverrides.clear();
        _lastCorrectedRecordIndex = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String title = l10n.importStepTitle(_step.number, _step.title(l10n));
    final bool showAbort = _step != _ImportStep.result;
    return PopScope(
      canPop: _forcePop || _canPopNormally,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          unawaited(_handleBack());
        }
      },
      child: AppScreenScaffold(
        title: title,
        titleKey: ValueKey<String>('import-step-title-${_step.number}'),
        showBackButton: true,
        onBack: () => unawaited(_handleBack()),
        actions: <Widget>[
          if (showAbort)
            AppIconAction(
              key: const ValueKey<String>('import-abort-button'),
              icon: Icons.close,
              label: l10n.importAbort,
              onPressed: _committing ? null : () => unawaited(_confirmAbort()),
            ),
        ],
        child: _buildCurrentStep(context),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context) {
    return switch (_step) {
      _ImportStep.file => _buildFileStep(context),
      _ImportStep.account => _buildAccountStep(context),
      _ImportStep.mapping => _buildMappingStep(context),
      _ImportStep.review => _buildReviewStep(context),
      _ImportStep.result => _buildResultStep(context),
    };
  }

  Widget _footer({
    required BuildContext context,
    required List<Widget> children,
  }) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.md,
          SaldovoSpacing.xs,
          SaldovoSpacing.md,
          SaldovoSpacing.md,
        ),
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: SaldovoSpacing.xs,
          runSpacing: SaldovoSpacing.xs,
          children: children,
        ),
      ),
    );
  }

  Widget _scrollStep({
    required BuildContext context,
    required List<Widget> children,
    Widget? footer,
  }) {
    return Column(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SaldovoSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
        ?footer,
      ],
    );
  }

  Widget _errorList(List<CsvBlockingIssue> issues, {Key? key}) {
    final SaldovoColors colors = context.saldovoColors;
    return Container(
      key: key ?? const ValueKey<String>('import-blocking-errors'),
      padding: const EdgeInsets.all(SaldovoSpacing.md),
      decoration: BoxDecoration(
        color: colors.negativeSoft,
        borderRadius: BorderRadius.circular(SaldovoRadii.field),
        border: Border.all(color: colors.negative),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final CsvBlockingIssue issue in issues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.xxs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: AppIcon(
                      Icons.error_outline,
                      size: 18,
                      color: colors.negative,
                    ),
                  ),
                  const SizedBox(width: SaldovoSpacing.xs),
                  Expanded(
                    child: Text(
                      issue.message,
                      style: SaldovoTypography.body.copyWith(color: colors.ink),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFileStep(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final CsvParsedLayout? layout = _layout;
    final List<Widget> children = <Widget>[];
    if (_referenceError != null) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: SaldovoSpacing.sm),
          child: ErrorBanner(
            message: l10n.importLoadReferenceError,
            onRetry: () => unawaited(_loadReferenceData()),
          ),
        ),
      );
    }
    if (_file == null) {
      children.add(
        EmptyState.compact(
          icon: Icons.list_alt_outlined,
          title: l10n.importFileNotSelectedTitle,
          description: l10n.importFileNotSelectedDescription,
          primaryActionLabel: l10n.importSelectFile,
          onPrimaryAction: () => unawaited(_pickFile()),
        ),
      );
    } else {
      children.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _file!.fileName,
              style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
            ),
            TextButton(
              key: const ValueKey<String>('import-change-file'),
              onPressed: _loadingLayout ? null : () => unawaited(_pickFile()),
              child: Text(l10n.importChangeFile),
            ),
          ],
        ),
      );
      if (_loadingLayout) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppProgress(phase: l10n.importLoadingFile),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const ValueKey<String>('import-cancel-parse'),
                    onPressed: _cancelLayout,
                    child: Text(l10n.actionCancel),
                  ),
                ),
              ],
            ),
          ),
        );
      } else if (_layoutError != null) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.md),
            child: ErrorBanner(
              message: l10n.errorUnexpected,
              onRetry: () => unawaited(_runLayout()),
            ),
          ),
        );
      } else if (layout == null && !_loadingLayout) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.sm),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                key: const ValueKey<String>('import-reread-file'),
                onPressed: () => unawaited(_runLayout()),
                child: Text(l10n.actionRetry),
              ),
            ),
          ),
        );
      } else if (layout != null) {
        if (layout.blockingIssues.isNotEmpty) {
          children.add(_errorList(layout.blockingIssues));
        } else {
          final String headerText = layout.hasHeader
              ? l10n.importFileHeaderDetected(layout.headerLineNumber)
              : l10n.importHeaderlessValue;
          children.add(
            Text(
              l10n.importFileMeta(
                layout.columns.length,
                layout.totalDataRows,
                layout.encoding.label,
                layout.delimiter.label,
                headerText,
              ),
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
          );
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
              child: Text(
                '${l10n.importDateFormatLabel}: ${_dateFormatSummary(l10n, layout)}'
                ' · ${l10n.importNumberFormatLabel}: ${_numberFormatSummary(l10n, layout)}',
                key: const ValueKey<String>('import-detected-formats'),
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                ),
              ),
            ),
          );
          if (layout.hasHeader && !layout.headerConfident) {
            children.add(
              Padding(
                padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
                child: Text(
                  l10n.importFileHeaderSuggested,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.accentText,
                  ),
                ),
              ),
            );
          }
          if (_duplicateFileBatch != null) {
            children.add(
              Padding(
                padding: const EdgeInsets.only(top: SaldovoSpacing.sm),
                child: Text(
                  l10n.importFileDuplicateWarning(
                    AppFormats.dateTime(
                      _duplicateFileBatch!.importedAt.toLocal(),
                    ),
                  ),
                  style: SaldovoTypography.body.copyWith(
                    color: colors.accentText,
                  ),
                ),
              ),
            );
          }
          children.add(const SizedBox(height: SaldovoSpacing.md));
          children.add(SectionHeading(l10n.importRawPreviewTitle));
          children.add(const SizedBox(height: SaldovoSpacing.xs));
          children.add(ImportRawPreviewTable(layout: layout));
        }
      }
      children.add(const SizedBox(height: SaldovoSpacing.sm));
      children.add(
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey<String>('import-advanced-toggle'),
            onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
            icon: AppIcon(
              _showAdvanced ? Icons.expand_less : Icons.expand_more,
              size: 18,
              color: colors.primary,
            ),
            label: Text(
              _showAdvanced ? l10n.importAdvancedHide : l10n.importAdvanced,
            ),
          ),
        ),
      );
      if (_showAdvanced) {
        children.addAll(_buildAdvancedConfig(context));
      }
    }

    final bool canContinue =
        _file != null &&
        !_loadingLayout &&
        _layout != null &&
        _layout!.blockingIssues.isEmpty &&
        _referenceError == null;
    return _scrollStep(
      context: context,
      children: children,
      footer: _footer(
        context: context,
        children: <Widget>[
          FilledButton(
            key: const ValueKey<String>('import-next-button'),
            onPressed: canContinue ? () => unawaited(_goToAccount()) : null,
            child: Text(l10n.importNext),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAdvancedConfig(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final CsvParsedLayout? layout = _layout;
    final CsvEncoding encoding = layout?.encoding ?? CsvEncoding.utf8;
    final CsvDelimiter delimiter = layout?.delimiter ?? CsvDelimiter.semicolon;
    final int headerValue = _config.headerless
        ? 0
        : (_config.headerLineOverride ??
              (_layout?.hasHeader == true ? _layout!.headerLineNumber : 0));
    final List<int> headerLines = <int>[];
    if (layout != null) {
      for (final CsvRecord record in layout.records.take(30)) {
        if (!headerLines.contains(record.lineNumber)) {
          headerLines.add(record.lineNumber);
        }
      }
    }
    if (headerValue != 0 && !headerLines.contains(headerValue)) {
      headerLines.add(headerValue);
    }
    final List<DropdownMenuItem<int>> headerItems = <DropdownMenuItem<int>>[
      DropdownMenuItem<int>(value: 0, child: Text(l10n.importNoHeaderOption)),
      for (final int line in headerLines)
        DropdownMenuItem<int>(
          value: line,
          child: Text(
            l10n.importHeaderRowValue(line),
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];
    return <Widget>[
      const SizedBox(height: SaldovoSpacing.sm),
      ImportLabeledDropdown<CsvEncoding>(
        key: const ValueKey<String>('import-config-encoding-field'),
        dropdownKey: const ValueKey<String>('import-config-encoding'),
        label: l10n.importEncodingLabel,
        value: encoding,
        items: <DropdownMenuItem<CsvEncoding>>[
          for (final CsvEncoding value in CsvEncoding.values)
            DropdownMenuItem<CsvEncoding>(
              value: value,
              child: Text(value.label),
            ),
        ],
        onChanged: (CsvEncoding? value) {
          if (value != null) {
            _updateConfig(_config.copyWith(encodingOverride: value));
          }
        },
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      ImportLabeledDropdown<CsvDelimiter>(
        key: const ValueKey<String>('import-config-delimiter-field'),
        dropdownKey: const ValueKey<String>('import-config-delimiter'),
        label: l10n.importDelimiterLabel,
        value: delimiter,
        items: <DropdownMenuItem<CsvDelimiter>>[
          for (final CsvDelimiter value in CsvDelimiter.values)
            DropdownMenuItem<CsvDelimiter>(
              value: value,
              child: Text(value.label),
            ),
        ],
        onChanged: (CsvDelimiter? value) {
          if (value != null) {
            _updateConfig(_config.copyWith(delimiterOverride: value));
          }
        },
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      ImportLabeledDropdown<int>(
        key: const ValueKey<String>('import-config-header-field'),
        dropdownKey: const ValueKey<String>('import-config-header'),
        label: l10n.importHeaderDropdownLabel,
        value: headerValue,
        items: headerItems,
        onChanged: (int? value) {
          if (value == null) {
            return;
          }
          if (value == 0) {
            _updateConfig(
              _config.copyWith(headerless: true, headerLineOverride: null),
            );
          } else {
            _updateConfig(
              _config.copyWith(headerless: false, headerLineOverride: value),
            );
          }
        },
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      ImportLabeledDropdown<int>(
        key: const ValueKey<String>('import-config-date-format-field'),
        dropdownKey: const ValueKey<String>('import-config-date-format'),
        label: l10n.importDateFormatLabel,
        value: _dateFormatValue(_config.dateFormatOverride),
        items: _dateFormatItems(l10n),
        onChanged: (int? value) {
          _updateConfig(
            _config.copyWith(dateFormatOverride: _dateFormatFromValue(value)),
            affectsLayout: false,
          );
        },
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      ImportLabeledDropdown<int>(
        key: const ValueKey<String>('import-config-number-format-field'),
        dropdownKey: const ValueKey<String>('import-config-number-format'),
        label: l10n.importNumberFormatLabel,
        value: _numberFormatValue(_config.numberFormatOverride),
        items: _numberFormatItems(l10n),
        onChanged: (int? value) {
          _updateConfig(
            _config.copyWith(
              numberFormatOverride: _numberFormatFromValue(value),
            ),
            affectsLayout: false,
          );
        },
      ),
    ];
  }

  String _dateFormatSummary(AppLocalizations l10n, CsvParsedLayout layout) {
    if (_config.dateFormatOverride != null) {
      return _config.dateFormatOverride!.pattern;
    }
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    final int? column = mapping.dateColumn ?? mapping.valueDateColumn;
    if (column == null) {
      return l10n.importFormatDetectedAuto;
    }
    final Iterable<String> values = layout.dataRecords
        .take(300)
        .map((CsvRecord record) => _cellValue(record, column))
        .where((String value) => value.trim().isNotEmpty);
    final CsvDateFormatDetection detection = detectCsvDateFormat(values);
    if (detection.ambiguous) {
      return l10n.importFormatDetectedAmbiguous;
    }
    return detection.format?.pattern ?? l10n.importFormatDetectedAuto;
  }

  String _numberFormatSummary(AppLocalizations l10n, CsvParsedLayout layout) {
    if (_config.numberFormatOverride != null) {
      return _config.numberFormatOverride!.pattern;
    }
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    final int? amountColumn = mapping.amountColumn;
    final int? debitColumn = mapping.debitColumn;
    final int? creditColumn = mapping.creditColumn;
    final int? additionalColumn = mapping.additionalAmountColumn;
    final List<String> values = <String>[];
    for (final CsvRecord record in layout.dataRecords.take(300)) {
      if (amountColumn != null) {
        values.add(_cellValue(record, amountColumn));
      } else {
        if (debitColumn != null) {
          values.add(_cellValue(record, debitColumn));
        }
        if (creditColumn != null) {
          values.add(_cellValue(record, creditColumn));
        }
      }
      if (additionalColumn != null) {
        values.add(_cellValue(record, additionalColumn));
      }
    }
    final CsvNumberFormatDetection detection = detectCsvNumberFormat(values);
    if (detection.ambiguous) {
      return l10n.importFormatDetectedAmbiguous;
    }
    return (detection.format ?? CsvNumberFormat.decimalComma).pattern;
  }

  String _cellValue(CsvRecord record, int index) {
    if (index < 0 || index >= record.fields.length) {
      return '';
    }
    return record.fields[index];
  }

  int _dateFormatValue(CsvDateFormat? format) {
    if (format == null) {
      return 0;
    }
    return CsvDateFormat.values.indexOf(format) + 1;
  }

  CsvDateFormat? _dateFormatFromValue(int? value) {
    if (value == null || value == 0) {
      return null;
    }
    final int index = value - 1;
    if (index < 0 || index >= CsvDateFormat.values.length) {
      return null;
    }
    return CsvDateFormat.values[index];
  }

  List<DropdownMenuItem<int>> _dateFormatItems(AppLocalizations l10n) {
    return <DropdownMenuItem<int>>[
      DropdownMenuItem<int>(value: 0, child: Text(l10n.importDateFormatAuto)),
      for (int i = 0; i < CsvDateFormat.values.length; i++)
        DropdownMenuItem<int>(
          value: i + 1,
          child: Text(CsvDateFormat.values[i].pattern),
        ),
    ];
  }

  int _numberFormatValue(CsvNumberFormat? format) {
    return switch (format) {
      null => 0,
      CsvNumberFormat.decimalComma => 1,
      CsvNumberFormat.decimalDot => 2,
    };
  }

  CsvNumberFormat? _numberFormatFromValue(int? value) {
    return switch (value) {
      1 => CsvNumberFormat.decimalComma,
      2 => CsvNumberFormat.decimalDot,
      _ => null,
    };
  }

  List<DropdownMenuItem<int>> _numberFormatItems(AppLocalizations l10n) {
    return <DropdownMenuItem<int>>[
      DropdownMenuItem<int>(value: 0, child: Text(l10n.importDateFormatAuto)),
      DropdownMenuItem<int>(
        value: 1,
        child: Text(CsvNumberFormat.decimalComma.pattern),
      ),
      DropdownMenuItem<int>(
        value: 2,
        child: Text(CsvNumberFormat.decimalDot.pattern),
      ),
    ];
  }

  Widget _buildAccountStep(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final List<Widget> children = <Widget>[];
    final CsvOwnIbanAnalysis? analysis = _ownIbanAnalysis;
    final List<CsvBlockingIssue> blockers = _ibanBlockers;
    if (_loadingReference) {
      children.add(AppProgress(phase: l10n.importLoadingReference));
    } else if (_referenceError != null) {
      children.add(
        ErrorBanner(
          message: l10n.importLoadReferenceError,
          onRetry: () => unawaited(_loadReferenceData()),
        ),
      );
    } else {
      if (analysis != null) {
        if (analysis.ibans.isNotEmpty) {
          children.add(
            Container(
              key: const ValueKey<String>('import-detected-iban'),
              padding: const EdgeInsets.all(SaldovoSpacing.sm),
              decoration: BoxDecoration(
                color: colors.surface2,
                borderRadius: BorderRadius.circular(SaldovoRadii.field),
                border: Border.all(color: colors.line),
              ),
              child: Text(
                '${l10n.importDetectedIbanLabel}: '
                '${analysis.ibans.join(' · ')}',
                style: SaldovoTypography.body.copyWith(color: colors.ink),
              ),
            ),
          );
        } else {
          children.add(
            Text(
              l10n.importNoDetectedIban,
              key: const ValueKey<String>('import-no-detected-iban'),
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
          );
        }
        children.add(const SizedBox(height: SaldovoSpacing.md));
      }
      if (blockers.isNotEmpty) {
        children.add(
          _errorList(
            blockers,
            key: const ValueKey<String>('import-iban-errors'),
          ),
        );
        children.add(const SizedBox(height: SaldovoSpacing.md));
      }
      final bool archivedConflict = blockers.any(
        (CsvBlockingIssue issue) => issue.code == 'archivedAccountIban',
      );
      final bool multipleIbans = blockers.any(
        (CsvBlockingIssue issue) => issue.code == 'multipleOwnIbans',
      );
      if (_accounts.isEmpty) {
        children.add(
          EmptyState.compact(
            icon: Icons.account_balance_outlined,
            title: l10n.importNoActiveAccountsTitle,
            description: l10n.importNoActiveAccountsDescription,
            primaryActionLabel: archivedConflict || multipleIbans
                ? null
                : l10n.importCreateAccount,
            onPrimaryAction: archivedConflict || multipleIbans
                ? null
                : () => unawaited(_createAccount()),
          ),
        );
      } else {
        children.add(SectionHeading(l10n.importAccountSelectTitle));
        children.add(const SizedBox(height: SaldovoSpacing.xs));
        for (final Account account in _accounts) {
          children.add(
            Container(
              margin: const EdgeInsets.only(bottom: SaldovoSpacing.xs),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(SaldovoRadii.field),
                border: Border.all(
                  color: _accountId == account.id
                      ? colors.primary
                      : colors.line,
                ),
              ),
              child: AppTappable(
                key: ValueKey<String>('import-account-option-${account.id}'),
                semanticsLabel: <String>[
                  account.name,
                  account.type.label(l10n),
                  if (account.iban != null) account.iban!,
                ].join(', '),
                selected: _accountId == account.id,
                excludeSemantics: true,
                borderRadius: BorderRadius.circular(SaldovoRadii.field),
                onTap: () => _selectAccount(account.id),
                child: Padding(
                  padding: const EdgeInsets.all(SaldovoSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      AppIcon(account.icon.iconData, color: colors.primary),
                      const SizedBox(width: SaldovoSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              account.name,
                              style: SaldovoTypography.rowTitle.copyWith(
                                color: colors.ink,
                              ),
                            ),
                            Text(
                              account.type.label(l10n),
                              style: SaldovoTypography.rowDetail.copyWith(
                                color: colors.muted,
                              ),
                            ),
                            if (account.iban != null)
                              Text(
                                account.iban!,
                                style: SaldovoTypography.rowDetail.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_accountId == account.id)
                        AppIcon(
                          Icons.check_circle_outline,
                          color: colors.primary,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        if (!archivedConflict && !multipleIbans) {
          children.add(
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                key: const ValueKey<String>('import-create-account'),
                onPressed: () => unawaited(_createAccount()),
                child: Text(l10n.importCreateAccount),
              ),
            ),
          );
        }
      }
      final Account? selected = _selectedActiveAccount;
      if (analysis != null &&
          blockers.isEmpty &&
          shouldOfferAccountIbanSave(
            analysis: analysis,
            selectedAccount: selected,
            allAccounts: _allAccounts,
          )) {
        children.add(const SizedBox(height: SaldovoSpacing.md));
        children.add(
          Container(
            key: const ValueKey<String>('import-save-account-iban-row'),
            padding: const EdgeInsets.symmetric(
              horizontal: SaldovoSpacing.md,
              vertical: SaldovoSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(SaldovoRadii.field),
              border: Border.all(color: colors.line),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.importSaveAccountIban,
                    style: SaldovoTypography.body.copyWith(color: colors.ink),
                  ),
                ),
                Switch(
                  key: const ValueKey<String>('import-save-account-iban'),
                  value: _saveAccountIban,
                  onChanged: (bool value) =>
                      setState(() => _saveAccountIban = value),
                ),
              ],
            ),
          ),
        );
      }
    }
    final bool canContinue =
        _referenceLoaded && _accountId != null && blockers.isEmpty;
    return _scrollStep(
      context: context,
      children: children,
      footer: _footer(
        context: context,
        children: <Widget>[
          TextButton(
            key: const ValueKey<String>('import-back-button'),
            onPressed: () => unawaited(_handleBack()),
            child: Text(l10n.actionBack),
          ),
          FilledButton(
            key: const ValueKey<String>('import-next-button'),
            onPressed: canContinue ? _goToMapping : null,
            child: Text(l10n.importNext),
          ),
        ],
      ),
    );
  }

  int _columnDropdownValue(int? column) => column == null ? 0 : column + 1;

  int? _columnFromDropdown(int? value) {
    if (value == null || value == 0) {
      return null;
    }
    return value - 1;
  }

  List<DropdownMenuItem<int>> _columnItems(CsvParsedLayout layout) {
    final AppLocalizations l10n = context.l10n;
    final List<DropdownMenuItem<int>> items = <DropdownMenuItem<int>>[
      DropdownMenuItem<int>(value: 0, child: Text(l10n.importMappingNone)),
    ];
    for (final CsvColumn column in layout.columns) {
      final String label =
          column.sample == null ||
              column.sample!.isEmpty ||
              column.sample == column.label
          ? column.label
          : '${column.label} · ${column.sample}';
      items.add(
        DropdownMenuItem<int>(
          value: column.index + 1,
          child: Text(label, overflow: TextOverflow.ellipsis),
        ),
      );
    }
    return items;
  }

  Widget _columnField({
    required String keyName,
    required String label,
    required int? column,
    required CsvParsedLayout layout,
    required ValueChanged<int?> onChanged,
  }) {
    return ImportLabeledDropdown<int>(
      key: ValueKey<String>('$keyName-field'),
      dropdownKey: ValueKey<String>(keyName),
      label: label,
      value: _columnDropdownValue(column),
      items: _columnItems(layout),
      onChanged: (int? value) => onChanged(_columnFromDropdown(value)),
    );
  }

  Widget _directionalSwitch({
    required String keyName,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: <Widget>[
        Expanded(child: Text(label, style: SaldovoTypography.body)),
        Switch(
          key: ValueKey<String>(keyName),
          value: value,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _templateNotice(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final int count = _appliedTemplateColumns();
    final String message = _templateModified
        ? l10n.importTemplateWillUpdate(count)
        : (_appliedTemplateIsPrefix
              ? l10n.importTemplatePrefixApplied(count)
              : l10n.importTemplateApplied(count));
    return Container(
      key: const ValueKey<String>('import-template-notice'),
      padding: const EdgeInsets.all(SaldovoSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(SaldovoRadii.field),
        border: Border.all(color: colors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon(
              Icons.description_outlined,
              size: 18,
              color: colors.primary,
            ),
          ),
          const SizedBox(width: SaldovoSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: SaldovoTypography.rowDetail.copyWith(color: colors.ink),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _mappingIbanWidgets(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final CsvOwnIbanAnalysis? analysis = _ownIbanAnalysis;
    if (analysis == null) {
      return const <Widget>[];
    }
    final List<CsvBlockingIssue> blockers = _ibanBlockers;
    final List<Widget> widgets = <Widget>[];
    if (analysis.ibans.isNotEmpty) {
      widgets.add(
        Container(
          key: const ValueKey<String>('import-detected-iban'),
          padding: const EdgeInsets.all(SaldovoSpacing.sm),
          decoration: BoxDecoration(
            color: colors.surface2,
            borderRadius: BorderRadius.circular(SaldovoRadii.field),
            border: Border.all(color: colors.line),
          ),
          child: Text(
            '${l10n.importDetectedIbanLabel}: ${analysis.ibans.join(' · ')}',
            style: SaldovoTypography.body.copyWith(color: colors.ink),
          ),
        ),
      );
    }
    if (blockers.isNotEmpty) {
      if (widgets.isNotEmpty) {
        widgets.add(const SizedBox(height: SaldovoSpacing.sm));
      }
      widgets.add(
        _errorList(blockers, key: const ValueKey<String>('import-iban-errors')),
      );
    }
    if (widgets.isNotEmpty) {
      widgets.add(const SizedBox(height: SaldovoSpacing.md));
    }
    return widgets;
  }

  Widget _buildMappingStep(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final CsvParsedLayout? layout = _layout;
    if (layout == null) {
      return const SizedBox.shrink();
    }
    final List<Widget> children = <Widget>[
      if (_appliedTemplate != null) ...<Widget>[
        _templateNotice(context),
        const SizedBox(height: SaldovoSpacing.md),
      ],
      ..._mappingIbanWidgets(context),
      _columnField(
        keyName: 'import-map-date',
        label: l10n.importMappingDateLabel,
        column: _mapping.dateColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(dateColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-value-date',
        label: l10n.importMappingValueDateLabel,
        column: _mapping.valueDateColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(valueDateColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-amount',
        label: l10n.importMappingAmountLabel,
        column: _mapping.amountColumn,
        layout: layout,
        onChanged: (int? column) => _updateMapping(
          _mapping.copyWith(
            amountColumn: column,
            debitColumn: column == null ? _mapping.debitColumn : null,
            creditColumn: column == null ? _mapping.creditColumn : null,
          ),
        ),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-debit',
        label: l10n.importMappingDebitLabel,
        column: _mapping.debitColumn,
        layout: layout,
        onChanged: (int? column) => _updateMapping(
          _mapping.copyWith(
            debitColumn: column,
            amountColumn: column == null ? _mapping.amountColumn : null,
          ),
        ),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-credit',
        label: l10n.importMappingCreditLabel,
        column: _mapping.creditColumn,
        layout: layout,
        onChanged: (int? column) => _updateMapping(
          _mapping.copyWith(
            creditColumn: column,
            amountColumn: column == null ? _mapping.amountColumn : null,
          ),
        ),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-additional-amount',
        label: l10n.importMappingAdditionalAmountLabel,
        column: _mapping.additionalAmountColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(additionalAmountColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-status',
        label: l10n.importMappingStatusLabel,
        column: _mapping.statusColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(statusColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-direction',
        label: l10n.importMappingDirectionLabel,
        column: _mapping.directionColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(directionColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.lg),
      SectionHeading(l10n.importPreviewTitleColumn),
      const SizedBox(height: SaldovoSpacing.xs),
      _directionalSwitch(
        keyName: 'import-title-directional',
        label: l10n.importMappingTitleDirectional,
        value: _titleDirectional,
        onChanged: (bool value) {
          setState(() => _titleDirectional = value);
          final DirectionalColumnMapping current = _mapping.title;
          _updateMapping(
            _mapping.copyWith(
              title: value
                  ? DirectionalColumnMapping(
                      single: current.single,
                      income: current.income,
                      expense: current.expense,
                    )
                  : DirectionalColumnMapping(
                      single:
                          current.single ?? current.income ?? current.expense,
                    ),
            ),
          );
        },
      ),
      if (!_titleDirectional)
        _columnField(
          keyName: 'import-map-title',
          label: l10n.importMappingTitleColumnLabel,
          column: _mapping.title.single,
          layout: layout,
          onChanged: (int? column) => _updateMapping(
            _mapping.copyWith(title: _mapping.title.copyWith(single: column)),
          ),
        )
      else ...<Widget>[
        _columnField(
          keyName: 'import-map-title-income',
          label:
              '${l10n.importMappingTitleColumnLabel} – ${l10n.importMappingIncomeLabel}',
          column: _mapping.title.income,
          layout: layout,
          onChanged: (int? column) => _updateMapping(
            _mapping.copyWith(title: _mapping.title.copyWith(income: column)),
          ),
        ),
        const SizedBox(height: SaldovoSpacing.sm),
        _columnField(
          keyName: 'import-map-title-expense',
          label:
              '${l10n.importMappingTitleColumnLabel} – ${l10n.importMappingExpenseLabel}',
          column: _mapping.title.expense,
          layout: layout,
          onChanged: (int? column) => _updateMapping(
            _mapping.copyWith(title: _mapping.title.copyWith(expense: column)),
          ),
        ),
        const SizedBox(height: SaldovoSpacing.sm),
        _columnField(
          keyName: 'import-map-title-fallback',
          label:
              '${l10n.importMappingTitleColumnLabel} – ${l10n.importMappingFallbackLabel}',
          column: _mapping.title.single,
          layout: layout,
          onChanged: (int? column) => _updateMapping(
            _mapping.copyWith(title: _mapping.title.copyWith(single: column)),
          ),
        ),
      ],
      const SizedBox(height: SaldovoSpacing.lg),
      _directionalSwitch(
        keyName: 'import-payee-directional',
        label: l10n.importMappingPayeeDirectional,
        value: _payeeDirectional,
        onChanged: (bool value) {
          setState(() => _payeeDirectional = value);
          final DirectionalColumnMapping current = _mapping.payee;
          _updateMapping(
            _mapping.copyWith(
              payee: value
                  ? DirectionalColumnMapping(
                      single: current.single,
                      income: current.income,
                      expense: current.expense,
                    )
                  : DirectionalColumnMapping(
                      single:
                          current.single ?? current.income ?? current.expense,
                    ),
            ),
          );
        },
      ),
      if (!_payeeDirectional)
        _columnField(
          keyName: 'import-map-payee',
          label: l10n.importMappingPayeeColumnLabel,
          column: _mapping.payee.single,
          layout: layout,
          onChanged: (int? column) => _updateMapping(
            _mapping.copyWith(payee: _mapping.payee.copyWith(single: column)),
          ),
        )
      else ...<Widget>[
        _columnField(
          keyName: 'import-map-payee-income',
          label:
              '${l10n.importMappingPayeeColumnLabel} – ${l10n.importMappingIncomeLabel}',
          column: _mapping.payee.income,
          layout: layout,
          onChanged: (int? column) => _updateMapping(
            _mapping.copyWith(payee: _mapping.payee.copyWith(income: column)),
          ),
        ),
        const SizedBox(height: SaldovoSpacing.sm),
        _columnField(
          keyName: 'import-map-payee-expense',
          label:
              '${l10n.importMappingPayeeColumnLabel} – ${l10n.importMappingExpenseLabel}',
          column: _mapping.payee.expense,
          layout: layout,
          onChanged: (int? column) => _updateMapping(
            _mapping.copyWith(payee: _mapping.payee.copyWith(expense: column)),
          ),
        ),
        const SizedBox(height: SaldovoSpacing.sm),
        _columnField(
          keyName: 'import-map-payee-fallback',
          label:
              '${l10n.importMappingPayeeColumnLabel} – ${l10n.importMappingFallbackLabel}',
          column: _mapping.payee.single,
          layout: layout,
          onChanged: (int? column) => _updateMapping(
            _mapping.copyWith(payee: _mapping.payee.copyWith(single: column)),
          ),
        ),
      ],
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-note',
        label: l10n.importMappingNoteLabel,
        column: _mapping.noteColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(noteColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-category',
        label: l10n.importMappingCategoryLabel,
        column: _mapping.categoryColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(categoryColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-currency',
        label: l10n.importMappingCurrencyLabel,
        column: _mapping.currencyColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(currencyColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-own-iban',
        label: l10n.importMappingOwnIbanLabel,
        column: _mapping.ownIbanColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(ownIbanColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      _columnField(
        keyName: 'import-map-counter-iban',
        label: l10n.importMappingCounterIbanLabel,
        column: _mapping.counterIbanColumn,
        layout: layout,
        onChanged: (int? column) =>
            _updateMapping(_mapping.copyWith(counterIbanColumn: column)),
      ),
      const SizedBox(height: SaldovoSpacing.lg),
      SectionHeading(l10n.importMappingOptions),
      const SizedBox(height: SaldovoSpacing.xs),
      Row(
        children: <Widget>[
          Expanded(
            child: Text(
              l10n.importMappingInvertSign,
              style: SaldovoTypography.body,
            ),
          ),
          Switch(
            key: const ValueKey<String>('import-invert-sign'),
            value: _mapping.invertSign,
            onChanged: (bool value) =>
                _updateMapping(_mapping.copyWith(invertSign: value)),
          ),
        ],
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      ImportLabeledDropdown<int>(
        key: const ValueKey<String>('import-map-date-format-field'),
        dropdownKey: const ValueKey<String>('import-map-date-format'),
        label: l10n.importDateFormatLabel,
        value: _dateFormatValue(_config.dateFormatOverride),
        items: _dateFormatItems(l10n),
        onChanged: (int? value) => _updateConfig(
          _config.copyWith(dateFormatOverride: _dateFormatFromValue(value)),
          affectsLayout: false,
        ),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      ImportLabeledDropdown<int>(
        key: const ValueKey<String>('import-map-number-format-field'),
        dropdownKey: const ValueKey<String>('import-map-number-format'),
        label: l10n.importNumberFormatLabel,
        value: _numberFormatValue(_config.numberFormatOverride),
        items: _numberFormatItems(l10n),
        onChanged: (int? value) => _updateConfig(
          _config.copyWith(numberFormatOverride: _numberFormatFromValue(value)),
          affectsLayout: false,
        ),
      ),
      const SizedBox(height: SaldovoSpacing.sm),
      ImportLabeledDropdown<String>(
        key: const ValueKey<String>('import-map-fallback-category-field'),
        dropdownKey: const ValueKey<String>('import-map-fallback-category'),
        label: l10n.importMappingFallbackCategory,
        value: _mapping.fallbackCategoryId ?? '',
        items: <DropdownMenuItem<String>>[
          DropdownMenuItem<String>(
            value: '',
            child: Text(l10n.captureWithoutCategory),
          ),
          for (final Category category
              in <Category>[
                ..._categories.where((Category c) => c.archivedAt == null),
              ]..sort(
                (Category a, Category b) => compareGermanNames(a.name, b.name),
              ))
            DropdownMenuItem<String>(
              value: category.id,
              child: Text(category.name),
            ),
        ],
        onChanged: (String? value) => _updateMapping(
          _mapping.copyWith(
            fallbackCategoryId: value == null || value.isEmpty ? null : value,
          ),
        ),
      ),
      if (_mappingChangedFromAuto) ...<Widget>[
        const SizedBox(height: SaldovoSpacing.md),
        Container(
          key: const ValueKey<String>('import-mapping-hash-warning'),
          padding: const EdgeInsets.all(SaldovoSpacing.sm),
          decoration: BoxDecoration(
            color: colors.surface2,
            borderRadius: BorderRadius.circular(SaldovoRadii.field),
            border: Border.all(color: colors.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: AppIcon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: colors.accentText,
                ),
              ),
              const SizedBox(width: SaldovoSpacing.xs),
              Expanded(
                child: Text(
                  l10n.importMappingHashWarning,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: SaldovoSpacing.lg),
      SectionHeading(l10n.importPreviewTitle),
      const SizedBox(height: SaldovoSpacing.xs),
    ];
    if (_previewError != null) {
      children.add(
        ErrorBanner(
          message: l10n.importMappingPreviewLoadError,
          onRetry: () => unawaited(_refreshPreview()),
        ),
      );
    } else if (_previewResult != null) {
      final CsvValidationResult preview = _previewResult!;
      if (preview.blockingIssues.isNotEmpty) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: SaldovoSpacing.sm),
            child: Text(
              l10n.importMappingBlocked,
              style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
            ),
          ),
        );
        children.add(_errorList(preview.blockingIssues));
        if (preview.blockingIssues.any(
          (CsvBlockingIssue issue) =>
              issue.code == 'dateMappingMissing' ||
              issue.code == 'amountMappingMissing' ||
              issue.code == 'titleMappingMissing' ||
              issue.code == 'dateFormatAmbiguous' ||
              issue.code == 'numberFormatAmbiguous',
        )) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: SaldovoSpacing.xs),
              child: Text(
                l10n.importMappingRequiredHint,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                ),
              ),
            ),
          );
        }
      } else {
        children.add(
          ImportInterpretedPreviewTable(
            rows: preview.rows,
            categories: _categories,
            categoryOverrides: _categoryOverrides,
          ),
        );
      }
    } else if (_previewLoading) {
      children.add(
        const Padding(
          padding: EdgeInsets.symmetric(vertical: SaldovoSpacing.xs),
          child: DelayedSkeleton(child: SkeletonBox(width: 220, height: 14)),
        ),
      );
    }
    return _scrollStep(
      context: context,
      children: children,
      footer: _footer(
        context: context,
        children: <Widget>[
          TextButton(
            key: const ValueKey<String>('import-back-button'),
            onPressed: () => unawaited(_handleBack()),
            child: Text(l10n.actionBack),
          ),
          FilledButton(
            key: const ValueKey<String>('import-next-button'),
            onPressed: _accountId == null || _ibanBlockers.isNotEmpty
                ? null
                : _startReview,
            child: Text(l10n.importNext),
          ),
        ],
      ),
    );
  }

  List<CsvValidatedRow> _filteredReviewRows(CsvValidationResult result) {
    return switch (_reviewTabIndex) {
      0 => result.rows,
      1 =>
        result.rows
            .where((CsvValidatedRow row) => row.state == CsvRowState.valid)
            .toList(growable: false),
      2 =>
        result.rows
            .where((CsvValidatedRow row) => row.state == CsvRowState.duplicate)
            .toList(growable: false),
      3 =>
        result.rows
            .where((CsvValidatedRow row) => row.state == CsvRowState.warning)
            .toList(growable: false),
      4 =>
        result.rows
            .where((CsvValidatedRow row) => row.state == CsvRowState.error)
            .toList(growable: false),
      _ =>
        result.rows
            .where((CsvValidatedRow row) => row.state == CsvRowState.skipped)
            .toList(growable: false),
    };
  }

  Widget _buildReviewRow(BuildContext context, CsvValidatedRow row) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String stateLabel = importRowStateLabel(row.state, l10n);
    final Color stateColor = importRowStateColor(row.state, colors);
    final Map<String, CsvCategoryOption> categoryOptions =
        <String, CsvCategoryOption>{
          for (final Category category in _categories)
            category.id: CsvCategoryOption(
              id: category.id,
              name: category.name,
            ),
        };
    final String? effectiveCategoryId = _effectiveCategoryId(row);
    final List<String> summaryParts = <String>[
      if (row.date != null) row.date!,
      if (row.amountCents != null) importSignedAmount(row),
      if (row.type != null) importTypeShortLabel(row.type, l10n),
      if (row.title != null) row.title!,
    ];
    final String semanticsLabel = <String>[
      l10n.importRowLine(row.rowNumber),
      stateLabel,
      ...summaryParts,
      ...row.problems.map((CsvRowProblem p) => p.message),
      row.rawExcerpt,
    ].join(', ');
    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.md,
        vertical: SaldovoSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Wrap(
            spacing: SaldovoSpacing.xs,
            runSpacing: SaldovoSpacing.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                l10n.importRowLine(row.rowNumber),
                style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AppIcon(
                    importRowStateIcon(row.state),
                    size: 16,
                    color: stateColor,
                  ),
                  const SizedBox(width: SaldovoSpacing.xxs),
                  Text(
                    stateLabel,
                    style: SaldovoTypography.label.copyWith(color: stateColor),
                  ),
                ],
              ),
            ],
          ),
          if (summaryParts.isNotEmpty) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.xxs),
            Text(
              summaryParts.join(' · '),
              style: SaldovoTypography.body.copyWith(color: colors.ink),
            ),
          ],
          if (row.payee != null && row.payee != row.title) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.xxs),
            Text(
              row.payee!,
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
          ],
          ...row.problems.map(
            (CsvRowProblem problem) => Padding(
              padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: AppIcon(
                      importProblemSeverityIcon(problem.severity),
                      size: 16,
                      color: importProblemSeverityColor(
                        problem.severity,
                        colors,
                      ),
                    ),
                  ),
                  const SizedBox(width: SaldovoSpacing.xxs),
                  Expanded(
                    child: Text(
                      problem.message,
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (row.importable) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.xs),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${l10n.importMappingCategory}: '
                    '${activeCategoryLabel(effectiveCategoryId, categoryOptions)}',
                    style: SaldovoTypography.rowDetail.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ),
                Text(
                  l10n.importCategoryEdit,
                  style: SaldovoTypography.label.copyWith(
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: SaldovoSpacing.xxs),
                AppIcon(Icons.edit_outlined, size: 16, color: colors.primary),
              ],
            ),
          ],
          const SizedBox(height: SaldovoSpacing.xxs),
          Text(
            row.rawExcerpt,
            style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
          ),
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: row.importable
          ? AppTappable(
              key: ValueKey<String>('import-review-row-${row.recordIndex}'),
              semanticsLabel: semanticsLabel,
              excludeSemantics: true,
              borderRadius: BorderRadius.zero,
              onTap: () => unawaited(_editRowCategory(row)),
              child: content,
            )
          : Semantics(
              container: true,
              label: semanticsLabel,
              excludeSemantics: true,
              child: content,
            ),
    );
  }

  Widget _buildReviewStep(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (_reviewLoading) {
      return Column(
        children: <Widget>[
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(SaldovoSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AppProgress(
                      key: const ValueKey<String>('import-review-progress'),
                      phase: l10n.importReviewLoading,
                      detail: l10n.importReviewProgress(
                        _reviewProcessed,
                        _reviewTotal,
                      ),
                      value: _reviewTotal > 0
                          ? _reviewProcessed / _reviewTotal
                          : null,
                    ),
                    const SizedBox(height: SaldovoSpacing.md),
                    Align(
                      alignment: Alignment.center,
                      child: TextButton(
                        key: const ValueKey<String>('import-cancel-review'),
                        onPressed: _cancelReview,
                        child: Text(l10n.actionCancel),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (_reviewError != null) {
      return _scrollStep(
        context: context,
        children: <Widget>[
          ErrorBanner(
            key: const ValueKey<String>('import-review-error'),
            message:
                '${l10n.importReviewLoadError} ${appErrorMessage(_reviewError!, l10n)}',
            retryLabel: l10n.importReviewRetry,
            onRetry: _startReview,
          ),
        ],
        footer: _footer(
          context: context,
          children: <Widget>[
            TextButton(
              key: const ValueKey<String>('import-back-button'),
              onPressed: _backToMappingFromReview,
              child: Text(l10n.importBackToMapping),
            ),
          ],
        ),
      );
    }
    final CsvValidationResult? result = _reviewResult;
    if (result == null) {
      return const SizedBox.shrink();
    }
    final CsvValidationSummary summary = result.summary;
    final List<CsvValidatedRow> filtered = _filteredReviewRows(result);
    final CsvValidatedRow? correctedRow = _lastCorrectedRecordIndex == null
        ? null
        : result.rows.cast<CsvValidatedRow?>().firstWhere(
            (CsvValidatedRow? row) =>
                row?.recordIndex == _lastCorrectedRecordIndex,
            orElse: () => null,
          );
    final List<Widget> slivers = <Widget>[
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.md,
          SaldovoSpacing.md,
          SaldovoSpacing.md,
          0,
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (result.blockingIssues.isNotEmpty) ...<Widget>[
                _errorList(result.blockingIssues),
                const SizedBox(height: SaldovoSpacing.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    key: const ValueKey<String>('import-back-to-mapping'),
                    onPressed: _backToMappingFromReview,
                    child: Text(l10n.importBackToMapping),
                  ),
                ),
              ] else
                ImportSummaryCard(summary: summary),
              if (_storagePreflightBlocked) ...<Widget>[
                const SizedBox(height: SaldovoSpacing.sm),
                ErrorBanner(
                  key: const ValueKey<String>('import-storage-preflight-error'),
                  message: l10n.importStoragePreflightError,
                  onRetry: () => unawaited(_startCommit()),
                ),
              ],
              if (correctedRow != null &&
                  correctedRow.categoryKey != null) ...<Widget>[
                const SizedBox(height: SaldovoSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(SaldovoSpacing.sm),
                  decoration: BoxDecoration(
                    color: context.saldovoColors.surface2,
                    borderRadius: BorderRadius.circular(SaldovoRadii.field),
                  ),
                  child: Wrap(
                    spacing: SaldovoSpacing.xs,
                    runSpacing: SaldovoSpacing.xs,
                    children: <Widget>[
                      OutlinedButton(
                        key: const ValueKey<String>(
                          'import-apply-category-all',
                        ),
                        onPressed: _applyCategoryToAllWithSameRecipient,
                        child: Text(l10n.importApplyCategoryToAll),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: SaldovoSpacing.md),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: TabBar(
          controller: _filterTabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: <Widget>[
            _reviewTab(l10n.importFilterAll, summary.rowsTotal),
            _reviewTab(l10n.importFilterValid, summary.valid),
            _reviewTab(l10n.importFilterDuplicate, summary.duplicate),
            _reviewTab(l10n.importFilterWarning, summary.warning),
            _reviewTab(l10n.importFilterError, summary.error),
            _reviewTab(l10n.importFilterSkipped, summary.skipped),
          ],
        ),
      ),
      if (filtered.isEmpty)
        SliverPadding(
          padding: const EdgeInsets.all(SaldovoSpacing.md),
          sliver: SliverToBoxAdapter(
            child: Text(
              l10n.importNoRowsForFilter,
              style: SaldovoTypography.body.copyWith(
                color: context.saldovoColors.muted,
              ),
            ),
          ),
        )
      else
        SliverList.builder(
          itemCount: filtered.length,
          itemBuilder: (BuildContext context, int index) =>
              _buildReviewRow(context, filtered[index]),
        ),
      const SliverToBoxAdapter(child: SizedBox(height: SaldovoSpacing.xxl)),
    ];
    return Column(
      children: <Widget>[
        Expanded(
          child: CustomScrollView(
            key: const ValueKey<String>('import-review-list'),
            slivers: slivers,
          ),
        ),
        _footer(
          context: context,
          children: <Widget>[
            TextButton(
              key: const ValueKey<String>('import-back-button'),
              onPressed: _backToMappingFromReview,
              child: Text(l10n.actionBack),
            ),
            FilledButton(
              key: const ValueKey<String>('import-import-button'),
              onPressed: result.canImport
                  ? () => unawaited(_startCommit())
                  : null,
              child: Text(l10n.importImportButton(summary.importable)),
            ),
          ],
        ),
        if (summary.importable == 0 && result.blockingIssues.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              0,
              SaldovoSpacing.md,
              SaldovoSpacing.sm,
            ),
            child: Text(
              l10n.importNoImportableRows,
              key: const ValueKey<String>('import-no-importable-hint'),
              style: SaldovoTypography.rowDetail.copyWith(
                color: context.saldovoColors.muted,
              ),
            ),
          ),
      ],
    );
  }

  Widget _reviewTab(String label, int count) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label),
          const SizedBox(width: SaldovoSpacing.xxs),
          Text('$count'),
        ],
      ),
    );
  }

  Widget _buildResultStep(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (_committing) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(SaldovoSpacing.xl),
          child: AppProgress(
            key: const ValueKey<String>('import-commit-progress'),
            phase: l10n.importCommitPhase,
            detail: l10n.importCommitProgress(_commitProcessed, _commitTotal),
            value: _commitTotal > 0 ? _commitProcessed / _commitTotal : null,
          ),
        ),
      );
    }
    if (_commitError != null) {
      final SaldovoColors colors = context.saldovoColors;
      return _scrollStep(
        context: context,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(SaldovoSpacing.lg),
            decoration: BoxDecoration(
              color: colors.negativeSoft,
              borderRadius: BorderRadius.circular(SaldovoRadii.card),
              border: Border.all(color: colors.negative),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    AppIcon(Icons.error_outline, color: colors.negative),
                    const SizedBox(width: SaldovoSpacing.xs),
                    Expanded(
                      child: Text(
                        l10n.importCommitFailedTitle,
                        style: SaldovoTypography.title.copyWith(
                          color: colors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SaldovoSpacing.sm),
                Text(
                  appErrorMessage(_commitError!, l10n),
                  style: SaldovoTypography.body.copyWith(color: colors.ink),
                ),
              ],
            ),
          ),
          const SizedBox(height: SaldovoSpacing.md),
          Wrap(
            spacing: SaldovoSpacing.xs,
            runSpacing: SaldovoSpacing.xs,
            children: <Widget>[
              FilledButton(
                key: const ValueKey<String>('import-retry-commit'),
                onPressed: () => unawaited(_startCommit()),
                child: Text(l10n.actionRetry),
              ),
              OutlinedButton(
                key: const ValueKey<String>('import-to-history'),
                onPressed: _goToHistory,
                child: Text(l10n.importToHistory),
              ),
            ],
          ),
        ],
      );
    }
    final ImportBatch? batch = _committedBatch;
    final CsvValidationResult? result = _committedValidation;
    if (batch == null || result == null) {
      return const SizedBox.shrink();
    }
    final CsvValidationSummary summary = result.summary;
    final SaldovoColors colors = context.saldovoColors;
    return _scrollStep(
      context: context,
      children: <Widget>[
        Text(
          _resultUndone ? l10n.importUndoneResult : l10n.importResultTitle,
          style: SaldovoTypography.title.copyWith(color: colors.ink),
        ),
        const SizedBox(height: SaldovoSpacing.md),
        ImportSummaryCard(summary: summary),
        const SizedBox(height: SaldovoSpacing.md),
        Text(
          '${l10n.importCounterImported}: ${summary.importable}',
          style: SaldovoTypography.body.copyWith(color: colors.ink),
        ),
        const SizedBox(height: SaldovoSpacing.xxs),
        Text(
          '${l10n.importResultDuplicates}: ${summary.duplicate}',
          style: SaldovoTypography.body.copyWith(color: colors.ink),
        ),
        const SizedBox(height: SaldovoSpacing.xxs),
        Text(
          '${l10n.importFilterError}: ${summary.error}',
          style: SaldovoTypography.body.copyWith(color: colors.ink),
        ),
        const SizedBox(height: SaldovoSpacing.xxs),
        Text(
          '${l10n.importFilterWarning}: ${summary.warning}',
          style: SaldovoTypography.body.copyWith(color: colors.ink),
        ),
        const SizedBox(height: SaldovoSpacing.xxs),
        Text(
          '${l10n.importResultSkippedDetail}: ${summary.skipped}',
          style: SaldovoTypography.body.copyWith(color: colors.ink),
        ),
        if (_resultUndoError != null) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.md),
          ErrorBanner(
            key: const ValueKey<String>('import-result-undo-error'),
            message: l10n.importUndoError,
            onRetry: () => unawaited(_undoFromResult(confirm: false)),
          ),
        ],
        const SizedBox(height: SaldovoSpacing.lg),
        Wrap(
          spacing: SaldovoSpacing.xs,
          runSpacing: SaldovoSpacing.xs,
          children: <Widget>[
            if (!_resultUndone)
              OutlinedButton(
                key: const ValueKey<String>('import-result-undo'),
                onPressed: () => unawaited(_undoFromResult(confirm: true)),
                child: Text(l10n.importUndo),
              ),
            OutlinedButton(
              key: const ValueKey<String>('import-result-details'),
              onPressed: () => unawaited(_openResultDetails()),
              child: Text(l10n.importOpenDetails),
            ),
            FilledButton(
              key: const ValueKey<String>('import-result-finish'),
              onPressed: _goToHistory,
              child: Text(l10n.importFinish),
            ),
          ],
        ),
      ],
    );
  }
}
