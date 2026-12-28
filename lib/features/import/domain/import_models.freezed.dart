// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'import_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ImportBatch {

 String get id; String get accountId; String get fileName; String get fileSha256; int get fileSize; DateTime get importedAt; ImportBatchStatus get status; String get mappingSnapshot; int get rowsTotal; int get rowsImported; int get rowsDuplicate; int get rowsSkipped; int get rowsWarning; int get rowsError; String? get dateMin; String? get dateMax; int get sumExpenseCents; int get sumIncomeCents; DateTime? get undoneAt;
/// Create a copy of ImportBatch
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ImportBatchCopyWith<ImportBatch> get copyWith => _$ImportBatchCopyWithImpl<ImportBatch>(this as ImportBatch, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ImportBatch;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ImportBatch&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.fileName, _this.fileName) || other.fileName == _this.fileName)&&(identical(other.fileSha256, _this.fileSha256) || other.fileSha256 == _this.fileSha256)&&(identical(other.fileSize, _this.fileSize) || other.fileSize == _this.fileSize)&&(identical(other.importedAt, _this.importedAt) || other.importedAt == _this.importedAt)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.mappingSnapshot, _this.mappingSnapshot) || other.mappingSnapshot == _this.mappingSnapshot)&&(identical(other.rowsTotal, _this.rowsTotal) || other.rowsTotal == _this.rowsTotal)&&(identical(other.rowsImported, _this.rowsImported) || other.rowsImported == _this.rowsImported)&&(identical(other.rowsDuplicate, _this.rowsDuplicate) || other.rowsDuplicate == _this.rowsDuplicate)&&(identical(other.rowsSkipped, _this.rowsSkipped) || other.rowsSkipped == _this.rowsSkipped)&&(identical(other.rowsWarning, _this.rowsWarning) || other.rowsWarning == _this.rowsWarning)&&(identical(other.rowsError, _this.rowsError) || other.rowsError == _this.rowsError)&&(identical(other.dateMin, _this.dateMin) || other.dateMin == _this.dateMin)&&(identical(other.dateMax, _this.dateMax) || other.dateMax == _this.dateMax)&&(identical(other.sumExpenseCents, _this.sumExpenseCents) || other.sumExpenseCents == _this.sumExpenseCents)&&(identical(other.sumIncomeCents, _this.sumIncomeCents) || other.sumIncomeCents == _this.sumIncomeCents)&&(identical(other.undoneAt, _this.undoneAt) || other.undoneAt == _this.undoneAt));
}


@override
int get hashCode {
  final _this = this as ImportBatch;
  return Object.hashAll([runtimeType,_this.id,_this.accountId,_this.fileName,_this.fileSha256,_this.fileSize,_this.importedAt,_this.status,_this.mappingSnapshot,_this.rowsTotal,_this.rowsImported,_this.rowsDuplicate,_this.rowsSkipped,_this.rowsWarning,_this.rowsError,_this.dateMin,_this.dateMax,_this.sumExpenseCents,_this.sumIncomeCents,_this.undoneAt]);
}

@override
String toString() {
  final _this = this as ImportBatch;
  return 'ImportBatch(id: ${_this.id}, accountId: ${_this.accountId}, fileName: ${_this.fileName}, fileSha256: ${_this.fileSha256}, fileSize: ${_this.fileSize}, importedAt: ${_this.importedAt}, status: ${_this.status}, mappingSnapshot: ${_this.mappingSnapshot}, rowsTotal: ${_this.rowsTotal}, rowsImported: ${_this.rowsImported}, rowsDuplicate: ${_this.rowsDuplicate}, rowsSkipped: ${_this.rowsSkipped}, rowsWarning: ${_this.rowsWarning}, rowsError: ${_this.rowsError}, dateMin: ${_this.dateMin}, dateMax: ${_this.dateMax}, sumExpenseCents: ${_this.sumExpenseCents}, sumIncomeCents: ${_this.sumIncomeCents}, undoneAt: ${_this.undoneAt})';
}


}

/// @nodoc
abstract mixin class $ImportBatchCopyWith<$Res>  {
  factory $ImportBatchCopyWith(ImportBatch value, $Res Function(ImportBatch) _then) = _$ImportBatchCopyWithImpl;
@useResult
$Res call({
 String id, String accountId, String fileName, String fileSha256, int fileSize, DateTime importedAt, ImportBatchStatus status, String mappingSnapshot, int rowsTotal, int rowsImported, int rowsDuplicate, int rowsSkipped, int rowsWarning, int rowsError, String? dateMin, String? dateMax, int sumExpenseCents, int sumIncomeCents, DateTime? undoneAt
});




}
/// @nodoc
class _$ImportBatchCopyWithImpl<$Res>
    implements $ImportBatchCopyWith<$Res> {
  _$ImportBatchCopyWithImpl(this._self, this._then);

  final ImportBatch _self;
  final $Res Function(ImportBatch) _then;

/// Create a copy of ImportBatch
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? accountId = null,Object? fileName = null,Object? fileSha256 = null,Object? fileSize = null,Object? importedAt = null,Object? status = null,Object? mappingSnapshot = null,Object? rowsTotal = null,Object? rowsImported = null,Object? rowsDuplicate = null,Object? rowsSkipped = null,Object? rowsWarning = null,Object? rowsError = null,Object? dateMin = freezed,Object? dateMax = freezed,Object? sumExpenseCents = null,Object? sumIncomeCents = null,Object? undoneAt = freezed,}) {
  return _then(ImportBatch(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,fileSha256: null == fileSha256 ? _self.fileSha256 : fileSha256 // ignore: cast_nullable_to_non_nullable
as String,fileSize: null == fileSize ? _self.fileSize : fileSize // ignore: cast_nullable_to_non_nullable
as int,importedAt: null == importedAt ? _self.importedAt : importedAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ImportBatchStatus,mappingSnapshot: null == mappingSnapshot ? _self.mappingSnapshot : mappingSnapshot // ignore: cast_nullable_to_non_nullable
as String,rowsTotal: null == rowsTotal ? _self.rowsTotal : rowsTotal // ignore: cast_nullable_to_non_nullable
as int,rowsImported: null == rowsImported ? _self.rowsImported : rowsImported // ignore: cast_nullable_to_non_nullable
as int,rowsDuplicate: null == rowsDuplicate ? _self.rowsDuplicate : rowsDuplicate // ignore: cast_nullable_to_non_nullable
as int,rowsSkipped: null == rowsSkipped ? _self.rowsSkipped : rowsSkipped // ignore: cast_nullable_to_non_nullable
as int,rowsWarning: null == rowsWarning ? _self.rowsWarning : rowsWarning // ignore: cast_nullable_to_non_nullable
as int,rowsError: null == rowsError ? _self.rowsError : rowsError // ignore: cast_nullable_to_non_nullable
as int,dateMin: freezed == dateMin ? _self.dateMin : dateMin // ignore: cast_nullable_to_non_nullable
as String?,dateMax: freezed == dateMax ? _self.dateMax : dateMax // ignore: cast_nullable_to_non_nullable
as String?,sumExpenseCents: null == sumExpenseCents ? _self.sumExpenseCents : sumExpenseCents // ignore: cast_nullable_to_non_nullable
as int,sumIncomeCents: null == sumIncomeCents ? _self.sumIncomeCents : sumIncomeCents // ignore: cast_nullable_to_non_nullable
as int,undoneAt: freezed == undoneAt ? _self.undoneAt : undoneAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [ImportBatch].
extension ImportBatchPatterns on ImportBatch {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ImportBatch value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ImportBatch() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ImportBatch value)  $default,){
final _that = this;
switch (_that) {
case _ImportBatch():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ImportBatch value)?  $default,){
final _that = this;
switch (_that) {
case _ImportBatch() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String accountId,  String fileName,  String fileSha256,  int fileSize,  DateTime importedAt,  ImportBatchStatus status,  String mappingSnapshot,  int rowsTotal,  int rowsImported,  int rowsDuplicate,  int rowsSkipped,  int rowsWarning,  int rowsError,  String? dateMin,  String? dateMax,  int sumExpenseCents,  int sumIncomeCents,  DateTime? undoneAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ImportBatch() when $default != null:
return $default(_that.id,_that.accountId,_that.fileName,_that.fileSha256,_that.fileSize,_that.importedAt,_that.status,_that.mappingSnapshot,_that.rowsTotal,_that.rowsImported,_that.rowsDuplicate,_that.rowsSkipped,_that.rowsWarning,_that.rowsError,_that.dateMin,_that.dateMax,_that.sumExpenseCents,_that.sumIncomeCents,_that.undoneAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String accountId,  String fileName,  String fileSha256,  int fileSize,  DateTime importedAt,  ImportBatchStatus status,  String mappingSnapshot,  int rowsTotal,  int rowsImported,  int rowsDuplicate,  int rowsSkipped,  int rowsWarning,  int rowsError,  String? dateMin,  String? dateMax,  int sumExpenseCents,  int sumIncomeCents,  DateTime? undoneAt)  $default,) {final _that = this;
switch (_that) {
case _ImportBatch():
return $default(_that.id,_that.accountId,_that.fileName,_that.fileSha256,_that.fileSize,_that.importedAt,_that.status,_that.mappingSnapshot,_that.rowsTotal,_that.rowsImported,_that.rowsDuplicate,_that.rowsSkipped,_that.rowsWarning,_that.rowsError,_that.dateMin,_that.dateMax,_that.sumExpenseCents,_that.sumIncomeCents,_that.undoneAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String accountId,  String fileName,  String fileSha256,  int fileSize,  DateTime importedAt,  ImportBatchStatus status,  String mappingSnapshot,  int rowsTotal,  int rowsImported,  int rowsDuplicate,  int rowsSkipped,  int rowsWarning,  int rowsError,  String? dateMin,  String? dateMax,  int sumExpenseCents,  int sumIncomeCents,  DateTime? undoneAt)?  $default,) {final _that = this;
switch (_that) {
case _ImportBatch() when $default != null:
return $default(_that.id,_that.accountId,_that.fileName,_that.fileSha256,_that.fileSize,_that.importedAt,_that.status,_that.mappingSnapshot,_that.rowsTotal,_that.rowsImported,_that.rowsDuplicate,_that.rowsSkipped,_that.rowsWarning,_that.rowsError,_that.dateMin,_that.dateMax,_that.sumExpenseCents,_that.sumIncomeCents,_that.undoneAt);case _:
  return null;

}
}

}

/// @nodoc


class _ImportBatch implements ImportBatch {
  const _ImportBatch({required this.id, required this.accountId, required this.fileName, required this.fileSha256, required this.fileSize, required this.importedAt, required this.status, required this.mappingSnapshot, required this.rowsTotal, required this.rowsImported, required this.rowsDuplicate, required this.rowsSkipped, required this.rowsWarning, required this.rowsError, this.dateMin, this.dateMax, required this.sumExpenseCents, required this.sumIncomeCents, this.undoneAt});
  

@override final  String id;
@override final  String accountId;
@override final  String fileName;
@override final  String fileSha256;
@override final  int fileSize;
@override final  DateTime importedAt;
@override final  ImportBatchStatus status;
@override final  String mappingSnapshot;
@override final  int rowsTotal;
@override final  int rowsImported;
@override final  int rowsDuplicate;
@override final  int rowsSkipped;
@override final  int rowsWarning;
@override final  int rowsError;
@override final  String? dateMin;
@override final  String? dateMax;
@override final  int sumExpenseCents;
@override final  int sumIncomeCents;
@override final  DateTime? undoneAt;

/// Create a copy of ImportBatch
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ImportBatchCopyWith<_ImportBatch> get copyWith => __$ImportBatchCopyWithImpl<_ImportBatch>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ImportBatch&&(identical(other.id, id) || other.id == id)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.fileSha256, fileSha256) || other.fileSha256 == fileSha256)&&(identical(other.fileSize, fileSize) || other.fileSize == fileSize)&&(identical(other.importedAt, importedAt) || other.importedAt == importedAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.mappingSnapshot, mappingSnapshot) || other.mappingSnapshot == mappingSnapshot)&&(identical(other.rowsTotal, rowsTotal) || other.rowsTotal == rowsTotal)&&(identical(other.rowsImported, rowsImported) || other.rowsImported == rowsImported)&&(identical(other.rowsDuplicate, rowsDuplicate) || other.rowsDuplicate == rowsDuplicate)&&(identical(other.rowsSkipped, rowsSkipped) || other.rowsSkipped == rowsSkipped)&&(identical(other.rowsWarning, rowsWarning) || other.rowsWarning == rowsWarning)&&(identical(other.rowsError, rowsError) || other.rowsError == rowsError)&&(identical(other.dateMin, dateMin) || other.dateMin == dateMin)&&(identical(other.dateMax, dateMax) || other.dateMax == dateMax)&&(identical(other.sumExpenseCents, sumExpenseCents) || other.sumExpenseCents == sumExpenseCents)&&(identical(other.sumIncomeCents, sumIncomeCents) || other.sumIncomeCents == sumIncomeCents)&&(identical(other.undoneAt, undoneAt) || other.undoneAt == undoneAt));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,accountId,fileName,fileSha256,fileSize,importedAt,status,mappingSnapshot,rowsTotal,rowsImported,rowsDuplicate,rowsSkipped,rowsWarning,rowsError,dateMin,dateMax,sumExpenseCents,sumIncomeCents,undoneAt]);
}

@override
String toString() {
    return 'ImportBatch(id: $id, accountId: $accountId, fileName: $fileName, fileSha256: $fileSha256, fileSize: $fileSize, importedAt: $importedAt, status: $status, mappingSnapshot: $mappingSnapshot, rowsTotal: $rowsTotal, rowsImported: $rowsImported, rowsDuplicate: $rowsDuplicate, rowsSkipped: $rowsSkipped, rowsWarning: $rowsWarning, rowsError: $rowsError, dateMin: $dateMin, dateMax: $dateMax, sumExpenseCents: $sumExpenseCents, sumIncomeCents: $sumIncomeCents, undoneAt: $undoneAt)';
}


}

/// @nodoc
abstract mixin class _$ImportBatchCopyWith<$Res> implements $ImportBatchCopyWith<$Res> {
  factory _$ImportBatchCopyWith(_ImportBatch value, $Res Function(_ImportBatch) _then) = __$ImportBatchCopyWithImpl;
@override @useResult
$Res call({
 String id, String accountId, String fileName, String fileSha256, int fileSize, DateTime importedAt, ImportBatchStatus status, String mappingSnapshot, int rowsTotal, int rowsImported, int rowsDuplicate, int rowsSkipped, int rowsWarning, int rowsError, String? dateMin, String? dateMax, int sumExpenseCents, int sumIncomeCents, DateTime? undoneAt
});




}
/// @nodoc
class __$ImportBatchCopyWithImpl<$Res>
    implements _$ImportBatchCopyWith<$Res> {
  __$ImportBatchCopyWithImpl(this._self, this._then);

  final _ImportBatch _self;
  final $Res Function(_ImportBatch) _then;

/// Create a copy of ImportBatch
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? accountId = null,Object? fileName = null,Object? fileSha256 = null,Object? fileSize = null,Object? importedAt = null,Object? status = null,Object? mappingSnapshot = null,Object? rowsTotal = null,Object? rowsImported = null,Object? rowsDuplicate = null,Object? rowsSkipped = null,Object? rowsWarning = null,Object? rowsError = null,Object? dateMin = freezed,Object? dateMax = freezed,Object? sumExpenseCents = null,Object? sumIncomeCents = null,Object? undoneAt = freezed,}) {
  return _then(_ImportBatch(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,fileSha256: null == fileSha256 ? _self.fileSha256 : fileSha256 // ignore: cast_nullable_to_non_nullable
as String,fileSize: null == fileSize ? _self.fileSize : fileSize // ignore: cast_nullable_to_non_nullable
as int,importedAt: null == importedAt ? _self.importedAt : importedAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ImportBatchStatus,mappingSnapshot: null == mappingSnapshot ? _self.mappingSnapshot : mappingSnapshot // ignore: cast_nullable_to_non_nullable
as String,rowsTotal: null == rowsTotal ? _self.rowsTotal : rowsTotal // ignore: cast_nullable_to_non_nullable
as int,rowsImported: null == rowsImported ? _self.rowsImported : rowsImported // ignore: cast_nullable_to_non_nullable
as int,rowsDuplicate: null == rowsDuplicate ? _self.rowsDuplicate : rowsDuplicate // ignore: cast_nullable_to_non_nullable
as int,rowsSkipped: null == rowsSkipped ? _self.rowsSkipped : rowsSkipped // ignore: cast_nullable_to_non_nullable
as int,rowsWarning: null == rowsWarning ? _self.rowsWarning : rowsWarning // ignore: cast_nullable_to_non_nullable
as int,rowsError: null == rowsError ? _self.rowsError : rowsError // ignore: cast_nullable_to_non_nullable
as int,dateMin: freezed == dateMin ? _self.dateMin : dateMin // ignore: cast_nullable_to_non_nullable
as String?,dateMax: freezed == dateMax ? _self.dateMax : dateMax // ignore: cast_nullable_to_non_nullable
as String?,sumExpenseCents: null == sumExpenseCents ? _self.sumExpenseCents : sumExpenseCents // ignore: cast_nullable_to_non_nullable
as int,sumIncomeCents: null == sumIncomeCents ? _self.sumIncomeCents : sumIncomeCents // ignore: cast_nullable_to_non_nullable
as int,undoneAt: freezed == undoneAt ? _self.undoneAt : undoneAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

/// @nodoc
mixin _$ImportProblem {

 String get id; String get importBatchId; int? get rowNumber; ImportProblemSeverity get severity; String get code; String get message; String? get rawExcerpt;
/// Create a copy of ImportProblem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ImportProblemCopyWith<ImportProblem> get copyWith => _$ImportProblemCopyWithImpl<ImportProblem>(this as ImportProblem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ImportProblem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ImportProblem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.importBatchId, _this.importBatchId) || other.importBatchId == _this.importBatchId)&&(identical(other.rowNumber, _this.rowNumber) || other.rowNumber == _this.rowNumber)&&(identical(other.severity, _this.severity) || other.severity == _this.severity)&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.rawExcerpt, _this.rawExcerpt) || other.rawExcerpt == _this.rawExcerpt));
}


@override
int get hashCode {
  final _this = this as ImportProblem;
  return Object.hash(runtimeType,_this.id,_this.importBatchId,_this.rowNumber,_this.severity,_this.code,_this.message,_this.rawExcerpt);
}

@override
String toString() {
  final _this = this as ImportProblem;
  return 'ImportProblem(id: ${_this.id}, importBatchId: ${_this.importBatchId}, rowNumber: ${_this.rowNumber}, severity: ${_this.severity}, code: ${_this.code}, message: ${_this.message}, rawExcerpt: ${_this.rawExcerpt})';
}


}

/// @nodoc
abstract mixin class $ImportProblemCopyWith<$Res>  {
  factory $ImportProblemCopyWith(ImportProblem value, $Res Function(ImportProblem) _then) = _$ImportProblemCopyWithImpl;
@useResult
$Res call({
 String id, String importBatchId, int? rowNumber, ImportProblemSeverity severity, String code, String message, String? rawExcerpt
});




}
/// @nodoc
class _$ImportProblemCopyWithImpl<$Res>
    implements $ImportProblemCopyWith<$Res> {
  _$ImportProblemCopyWithImpl(this._self, this._then);

  final ImportProblem _self;
  final $Res Function(ImportProblem) _then;

/// Create a copy of ImportProblem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? importBatchId = null,Object? rowNumber = freezed,Object? severity = null,Object? code = null,Object? message = null,Object? rawExcerpt = freezed,}) {
  return _then(ImportProblem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,importBatchId: null == importBatchId ? _self.importBatchId : importBatchId // ignore: cast_nullable_to_non_nullable
as String,rowNumber: freezed == rowNumber ? _self.rowNumber : rowNumber // ignore: cast_nullable_to_non_nullable
as int?,severity: null == severity ? _self.severity : severity // ignore: cast_nullable_to_non_nullable
as ImportProblemSeverity,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,rawExcerpt: freezed == rawExcerpt ? _self.rawExcerpt : rawExcerpt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ImportProblem].
extension ImportProblemPatterns on ImportProblem {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ImportProblem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ImportProblem() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ImportProblem value)  $default,){
final _that = this;
switch (_that) {
case _ImportProblem():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ImportProblem value)?  $default,){
final _that = this;
switch (_that) {
case _ImportProblem() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String importBatchId,  int? rowNumber,  ImportProblemSeverity severity,  String code,  String message,  String? rawExcerpt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ImportProblem() when $default != null:
return $default(_that.id,_that.importBatchId,_that.rowNumber,_that.severity,_that.code,_that.message,_that.rawExcerpt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String importBatchId,  int? rowNumber,  ImportProblemSeverity severity,  String code,  String message,  String? rawExcerpt)  $default,) {final _that = this;
switch (_that) {
case _ImportProblem():
return $default(_that.id,_that.importBatchId,_that.rowNumber,_that.severity,_that.code,_that.message,_that.rawExcerpt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String importBatchId,  int? rowNumber,  ImportProblemSeverity severity,  String code,  String message,  String? rawExcerpt)?  $default,) {final _that = this;
switch (_that) {
case _ImportProblem() when $default != null:
return $default(_that.id,_that.importBatchId,_that.rowNumber,_that.severity,_that.code,_that.message,_that.rawExcerpt);case _:
  return null;

}
}

}

/// @nodoc


class _ImportProblem implements ImportProblem {
  const _ImportProblem({required this.id, required this.importBatchId, this.rowNumber, required this.severity, required this.code, required this.message, this.rawExcerpt});
  

@override final  String id;
@override final  String importBatchId;
@override final  int? rowNumber;
@override final  ImportProblemSeverity severity;
@override final  String code;
@override final  String message;
@override final  String? rawExcerpt;

/// Create a copy of ImportProblem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ImportProblemCopyWith<_ImportProblem> get copyWith => __$ImportProblemCopyWithImpl<_ImportProblem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ImportProblem&&(identical(other.id, id) || other.id == id)&&(identical(other.importBatchId, importBatchId) || other.importBatchId == importBatchId)&&(identical(other.rowNumber, rowNumber) || other.rowNumber == rowNumber)&&(identical(other.severity, severity) || other.severity == severity)&&(identical(other.code, code) || other.code == code)&&(identical(other.message, message) || other.message == message)&&(identical(other.rawExcerpt, rawExcerpt) || other.rawExcerpt == rawExcerpt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,importBatchId,rowNumber,severity,code,message,rawExcerpt);
}

@override
String toString() {
    return 'ImportProblem(id: $id, importBatchId: $importBatchId, rowNumber: $rowNumber, severity: $severity, code: $code, message: $message, rawExcerpt: $rawExcerpt)';
}


}

/// @nodoc
abstract mixin class _$ImportProblemCopyWith<$Res> implements $ImportProblemCopyWith<$Res> {
  factory _$ImportProblemCopyWith(_ImportProblem value, $Res Function(_ImportProblem) _then) = __$ImportProblemCopyWithImpl;
@override @useResult
$Res call({
 String id, String importBatchId, int? rowNumber, ImportProblemSeverity severity, String code, String message, String? rawExcerpt
});




}
/// @nodoc
class __$ImportProblemCopyWithImpl<$Res>
    implements _$ImportProblemCopyWith<$Res> {
  __$ImportProblemCopyWithImpl(this._self, this._then);

  final _ImportProblem _self;
  final $Res Function(_ImportProblem) _then;

/// Create a copy of ImportProblem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? importBatchId = null,Object? rowNumber = freezed,Object? severity = null,Object? code = null,Object? message = null,Object? rawExcerpt = freezed,}) {
  return _then(_ImportProblem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,importBatchId: null == importBatchId ? _self.importBatchId : importBatchId // ignore: cast_nullable_to_non_nullable
as String,rowNumber: freezed == rowNumber ? _self.rowNumber : rowNumber // ignore: cast_nullable_to_non_nullable
as int?,severity: null == severity ? _self.severity : severity // ignore: cast_nullable_to_non_nullable
as ImportProblemSeverity,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,rawExcerpt: freezed == rawExcerpt ? _self.rawExcerpt : rawExcerpt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$ImportMappingTemplate {

 String get id; String get headerSignature; String get mappingSnapshot; String? get fallbackCategoryId;
/// Create a copy of ImportMappingTemplate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ImportMappingTemplateCopyWith<ImportMappingTemplate> get copyWith => _$ImportMappingTemplateCopyWithImpl<ImportMappingTemplate>(this as ImportMappingTemplate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ImportMappingTemplate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ImportMappingTemplate&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.headerSignature, _this.headerSignature) || other.headerSignature == _this.headerSignature)&&(identical(other.mappingSnapshot, _this.mappingSnapshot) || other.mappingSnapshot == _this.mappingSnapshot)&&(identical(other.fallbackCategoryId, _this.fallbackCategoryId) || other.fallbackCategoryId == _this.fallbackCategoryId));
}


@override
int get hashCode {
  final _this = this as ImportMappingTemplate;
  return Object.hash(runtimeType,_this.id,_this.headerSignature,_this.mappingSnapshot,_this.fallbackCategoryId);
}

@override
String toString() {
  final _this = this as ImportMappingTemplate;
  return 'ImportMappingTemplate(id: ${_this.id}, headerSignature: ${_this.headerSignature}, mappingSnapshot: ${_this.mappingSnapshot}, fallbackCategoryId: ${_this.fallbackCategoryId})';
}


}

/// @nodoc
abstract mixin class $ImportMappingTemplateCopyWith<$Res>  {
  factory $ImportMappingTemplateCopyWith(ImportMappingTemplate value, $Res Function(ImportMappingTemplate) _then) = _$ImportMappingTemplateCopyWithImpl;
@useResult
$Res call({
 String id, String headerSignature, String mappingSnapshot, String? fallbackCategoryId
});




}
/// @nodoc
class _$ImportMappingTemplateCopyWithImpl<$Res>
    implements $ImportMappingTemplateCopyWith<$Res> {
  _$ImportMappingTemplateCopyWithImpl(this._self, this._then);

  final ImportMappingTemplate _self;
  final $Res Function(ImportMappingTemplate) _then;

/// Create a copy of ImportMappingTemplate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? headerSignature = null,Object? mappingSnapshot = null,Object? fallbackCategoryId = freezed,}) {
  return _then(ImportMappingTemplate(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,headerSignature: null == headerSignature ? _self.headerSignature : headerSignature // ignore: cast_nullable_to_non_nullable
as String,mappingSnapshot: null == mappingSnapshot ? _self.mappingSnapshot : mappingSnapshot // ignore: cast_nullable_to_non_nullable
as String,fallbackCategoryId: freezed == fallbackCategoryId ? _self.fallbackCategoryId : fallbackCategoryId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ImportMappingTemplate].
extension ImportMappingTemplatePatterns on ImportMappingTemplate {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ImportMappingTemplate value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ImportMappingTemplate() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ImportMappingTemplate value)  $default,){
final _that = this;
switch (_that) {
case _ImportMappingTemplate():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ImportMappingTemplate value)?  $default,){
final _that = this;
switch (_that) {
case _ImportMappingTemplate() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String headerSignature,  String mappingSnapshot,  String? fallbackCategoryId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ImportMappingTemplate() when $default != null:
return $default(_that.id,_that.headerSignature,_that.mappingSnapshot,_that.fallbackCategoryId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String headerSignature,  String mappingSnapshot,  String? fallbackCategoryId)  $default,) {final _that = this;
switch (_that) {
case _ImportMappingTemplate():
return $default(_that.id,_that.headerSignature,_that.mappingSnapshot,_that.fallbackCategoryId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String headerSignature,  String mappingSnapshot,  String? fallbackCategoryId)?  $default,) {final _that = this;
switch (_that) {
case _ImportMappingTemplate() when $default != null:
return $default(_that.id,_that.headerSignature,_that.mappingSnapshot,_that.fallbackCategoryId);case _:
  return null;

}
}

}

/// @nodoc


class _ImportMappingTemplate implements ImportMappingTemplate {
  const _ImportMappingTemplate({required this.id, required this.headerSignature, required this.mappingSnapshot, this.fallbackCategoryId});
  

@override final  String id;
@override final  String headerSignature;
@override final  String mappingSnapshot;
@override final  String? fallbackCategoryId;

/// Create a copy of ImportMappingTemplate
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ImportMappingTemplateCopyWith<_ImportMappingTemplate> get copyWith => __$ImportMappingTemplateCopyWithImpl<_ImportMappingTemplate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ImportMappingTemplate&&(identical(other.id, id) || other.id == id)&&(identical(other.headerSignature, headerSignature) || other.headerSignature == headerSignature)&&(identical(other.mappingSnapshot, mappingSnapshot) || other.mappingSnapshot == mappingSnapshot)&&(identical(other.fallbackCategoryId, fallbackCategoryId) || other.fallbackCategoryId == fallbackCategoryId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,headerSignature,mappingSnapshot,fallbackCategoryId);
}

@override
String toString() {
    return 'ImportMappingTemplate(id: $id, headerSignature: $headerSignature, mappingSnapshot: $mappingSnapshot, fallbackCategoryId: $fallbackCategoryId)';
}


}

/// @nodoc
abstract mixin class _$ImportMappingTemplateCopyWith<$Res> implements $ImportMappingTemplateCopyWith<$Res> {
  factory _$ImportMappingTemplateCopyWith(_ImportMappingTemplate value, $Res Function(_ImportMappingTemplate) _then) = __$ImportMappingTemplateCopyWithImpl;
@override @useResult
$Res call({
 String id, String headerSignature, String mappingSnapshot, String? fallbackCategoryId
});




}
/// @nodoc
class __$ImportMappingTemplateCopyWithImpl<$Res>
    implements _$ImportMappingTemplateCopyWith<$Res> {
  __$ImportMappingTemplateCopyWithImpl(this._self, this._then);

  final _ImportMappingTemplate _self;
  final $Res Function(_ImportMappingTemplate) _then;

/// Create a copy of ImportMappingTemplate
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? headerSignature = null,Object? mappingSnapshot = null,Object? fallbackCategoryId = freezed,}) {
  return _then(_ImportMappingTemplate(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,headerSignature: null == headerSignature ? _self.headerSignature : headerSignature // ignore: cast_nullable_to_non_nullable
as String,mappingSnapshot: null == mappingSnapshot ? _self.mappingSnapshot : mappingSnapshot // ignore: cast_nullable_to_non_nullable
as String,fallbackCategoryId: freezed == fallbackCategoryId ? _self.fallbackCategoryId : fallbackCategoryId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
