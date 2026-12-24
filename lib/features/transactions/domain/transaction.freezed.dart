// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transaction.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Transaction {

 String get id; TransactionType get type; int get amountCents; String get occurredAt; String get accountId; String? get targetAccountId; String? get categoryId; String get title; String? get payee; String? get note; String? get importBatchId; String? get importHash; int? get importOccurrence; String? get recurringRuleId; String? get occurrenceDate; DateTime? get deletedAt;
/// Create a copy of Transaction
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionCopyWith<Transaction> get copyWith => _$TransactionCopyWithImpl<Transaction>(this as Transaction, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Transaction;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Transaction&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.amountCents, _this.amountCents) || other.amountCents == _this.amountCents)&&(identical(other.occurredAt, _this.occurredAt) || other.occurredAt == _this.occurredAt)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.targetAccountId, _this.targetAccountId) || other.targetAccountId == _this.targetAccountId)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.payee, _this.payee) || other.payee == _this.payee)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.importBatchId, _this.importBatchId) || other.importBatchId == _this.importBatchId)&&(identical(other.importHash, _this.importHash) || other.importHash == _this.importHash)&&(identical(other.importOccurrence, _this.importOccurrence) || other.importOccurrence == _this.importOccurrence)&&(identical(other.recurringRuleId, _this.recurringRuleId) || other.recurringRuleId == _this.recurringRuleId)&&(identical(other.occurrenceDate, _this.occurrenceDate) || other.occurrenceDate == _this.occurrenceDate)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}


@override
int get hashCode {
  final _this = this as Transaction;
  return Object.hash(runtimeType,_this.id,_this.type,_this.amountCents,_this.occurredAt,_this.accountId,_this.targetAccountId,_this.categoryId,_this.title,_this.payee,_this.note,_this.importBatchId,_this.importHash,_this.importOccurrence,_this.recurringRuleId,_this.occurrenceDate,_this.deletedAt);
}

@override
String toString() {
  final _this = this as Transaction;
  return 'Transaction(id: ${_this.id}, type: ${_this.type}, amountCents: ${_this.amountCents}, occurredAt: ${_this.occurredAt}, accountId: ${_this.accountId}, targetAccountId: ${_this.targetAccountId}, categoryId: ${_this.categoryId}, title: ${_this.title}, payee: ${_this.payee}, note: ${_this.note}, importBatchId: ${_this.importBatchId}, importHash: ${_this.importHash}, importOccurrence: ${_this.importOccurrence}, recurringRuleId: ${_this.recurringRuleId}, occurrenceDate: ${_this.occurrenceDate}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $TransactionCopyWith<$Res>  {
  factory $TransactionCopyWith(Transaction value, $Res Function(Transaction) _then) = _$TransactionCopyWithImpl;
@useResult
$Res call({
 String id, TransactionType type, int amountCents, String occurredAt, String accountId, String? targetAccountId, String? categoryId, String title, String? payee, String? note, String? importBatchId, String? importHash, int? importOccurrence, String? recurringRuleId, String? occurrenceDate, DateTime? deletedAt
});




}
/// @nodoc
class _$TransactionCopyWithImpl<$Res>
    implements $TransactionCopyWith<$Res> {
  _$TransactionCopyWithImpl(this._self, this._then);

  final Transaction _self;
  final $Res Function(Transaction) _then;

/// Create a copy of Transaction
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? amountCents = null,Object? occurredAt = null,Object? accountId = null,Object? targetAccountId = freezed,Object? categoryId = freezed,Object? title = null,Object? payee = freezed,Object? note = freezed,Object? importBatchId = freezed,Object? importHash = freezed,Object? importOccurrence = freezed,Object? recurringRuleId = freezed,Object? occurrenceDate = freezed,Object? deletedAt = freezed,}) {
  return _then(Transaction(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,targetAccountId: freezed == targetAccountId ? _self.targetAccountId : targetAccountId // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,payee: freezed == payee ? _self.payee : payee // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,importBatchId: freezed == importBatchId ? _self.importBatchId : importBatchId // ignore: cast_nullable_to_non_nullable
as String?,importHash: freezed == importHash ? _self.importHash : importHash // ignore: cast_nullable_to_non_nullable
as String?,importOccurrence: freezed == importOccurrence ? _self.importOccurrence : importOccurrence // ignore: cast_nullable_to_non_nullable
as int?,recurringRuleId: freezed == recurringRuleId ? _self.recurringRuleId : recurringRuleId // ignore: cast_nullable_to_non_nullable
as String?,occurrenceDate: freezed == occurrenceDate ? _self.occurrenceDate : occurrenceDate // ignore: cast_nullable_to_non_nullable
as String?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Transaction].
extension TransactionPatterns on Transaction {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Transaction value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Transaction() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Transaction value)  $default,){
final _that = this;
switch (_that) {
case _Transaction():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Transaction value)?  $default,){
final _that = this;
switch (_that) {
case _Transaction() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  TransactionType type,  int amountCents,  String occurredAt,  String accountId,  String? targetAccountId,  String? categoryId,  String title,  String? payee,  String? note,  String? importBatchId,  String? importHash,  int? importOccurrence,  String? recurringRuleId,  String? occurrenceDate,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Transaction() when $default != null:
return $default(_that.id,_that.type,_that.amountCents,_that.occurredAt,_that.accountId,_that.targetAccountId,_that.categoryId,_that.title,_that.payee,_that.note,_that.importBatchId,_that.importHash,_that.importOccurrence,_that.recurringRuleId,_that.occurrenceDate,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  TransactionType type,  int amountCents,  String occurredAt,  String accountId,  String? targetAccountId,  String? categoryId,  String title,  String? payee,  String? note,  String? importBatchId,  String? importHash,  int? importOccurrence,  String? recurringRuleId,  String? occurrenceDate,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _Transaction():
return $default(_that.id,_that.type,_that.amountCents,_that.occurredAt,_that.accountId,_that.targetAccountId,_that.categoryId,_that.title,_that.payee,_that.note,_that.importBatchId,_that.importHash,_that.importOccurrence,_that.recurringRuleId,_that.occurrenceDate,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  TransactionType type,  int amountCents,  String occurredAt,  String accountId,  String? targetAccountId,  String? categoryId,  String title,  String? payee,  String? note,  String? importBatchId,  String? importHash,  int? importOccurrence,  String? recurringRuleId,  String? occurrenceDate,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _Transaction() when $default != null:
return $default(_that.id,_that.type,_that.amountCents,_that.occurredAt,_that.accountId,_that.targetAccountId,_that.categoryId,_that.title,_that.payee,_that.note,_that.importBatchId,_that.importHash,_that.importOccurrence,_that.recurringRuleId,_that.occurrenceDate,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc


class _Transaction implements Transaction {
  const _Transaction({required this.id, required this.type, required this.amountCents, required this.occurredAt, required this.accountId, this.targetAccountId, this.categoryId, required this.title, this.payee, this.note, this.importBatchId, this.importHash, this.importOccurrence, this.recurringRuleId, this.occurrenceDate, this.deletedAt});
  

@override final  String id;
@override final  TransactionType type;
@override final  int amountCents;
@override final  String occurredAt;
@override final  String accountId;
@override final  String? targetAccountId;
@override final  String? categoryId;
@override final  String title;
@override final  String? payee;
@override final  String? note;
@override final  String? importBatchId;
@override final  String? importHash;
@override final  int? importOccurrence;
@override final  String? recurringRuleId;
@override final  String? occurrenceDate;
@override final  DateTime? deletedAt;

/// Create a copy of Transaction
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionCopyWith<_Transaction> get copyWith => __$TransactionCopyWithImpl<_Transaction>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Transaction&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.amountCents, amountCents) || other.amountCents == amountCents)&&(identical(other.occurredAt, occurredAt) || other.occurredAt == occurredAt)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.targetAccountId, targetAccountId) || other.targetAccountId == targetAccountId)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.title, title) || other.title == title)&&(identical(other.payee, payee) || other.payee == payee)&&(identical(other.note, note) || other.note == note)&&(identical(other.importBatchId, importBatchId) || other.importBatchId == importBatchId)&&(identical(other.importHash, importHash) || other.importHash == importHash)&&(identical(other.importOccurrence, importOccurrence) || other.importOccurrence == importOccurrence)&&(identical(other.recurringRuleId, recurringRuleId) || other.recurringRuleId == recurringRuleId)&&(identical(other.occurrenceDate, occurrenceDate) || other.occurrenceDate == occurrenceDate)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,type,amountCents,occurredAt,accountId,targetAccountId,categoryId,title,payee,note,importBatchId,importHash,importOccurrence,recurringRuleId,occurrenceDate,deletedAt);
}

@override
String toString() {
    return 'Transaction(id: $id, type: $type, amountCents: $amountCents, occurredAt: $occurredAt, accountId: $accountId, targetAccountId: $targetAccountId, categoryId: $categoryId, title: $title, payee: $payee, note: $note, importBatchId: $importBatchId, importHash: $importHash, importOccurrence: $importOccurrence, recurringRuleId: $recurringRuleId, occurrenceDate: $occurrenceDate, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$TransactionCopyWith<$Res> implements $TransactionCopyWith<$Res> {
  factory _$TransactionCopyWith(_Transaction value, $Res Function(_Transaction) _then) = __$TransactionCopyWithImpl;
@override @useResult
$Res call({
 String id, TransactionType type, int amountCents, String occurredAt, String accountId, String? targetAccountId, String? categoryId, String title, String? payee, String? note, String? importBatchId, String? importHash, int? importOccurrence, String? recurringRuleId, String? occurrenceDate, DateTime? deletedAt
});




}
/// @nodoc
class __$TransactionCopyWithImpl<$Res>
    implements _$TransactionCopyWith<$Res> {
  __$TransactionCopyWithImpl(this._self, this._then);

  final _Transaction _self;
  final $Res Function(_Transaction) _then;

/// Create a copy of Transaction
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? amountCents = null,Object? occurredAt = null,Object? accountId = null,Object? targetAccountId = freezed,Object? categoryId = freezed,Object? title = null,Object? payee = freezed,Object? note = freezed,Object? importBatchId = freezed,Object? importHash = freezed,Object? importOccurrence = freezed,Object? recurringRuleId = freezed,Object? occurrenceDate = freezed,Object? deletedAt = freezed,}) {
  return _then(_Transaction(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,targetAccountId: freezed == targetAccountId ? _self.targetAccountId : targetAccountId // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,payee: freezed == payee ? _self.payee : payee // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,importBatchId: freezed == importBatchId ? _self.importBatchId : importBatchId // ignore: cast_nullable_to_non_nullable
as String?,importHash: freezed == importHash ? _self.importHash : importHash // ignore: cast_nullable_to_non_nullable
as String?,importOccurrence: freezed == importOccurrence ? _self.importOccurrence : importOccurrence // ignore: cast_nullable_to_non_nullable
as int?,recurringRuleId: freezed == recurringRuleId ? _self.recurringRuleId : recurringRuleId // ignore: cast_nullable_to_non_nullable
as String?,occurrenceDate: freezed == occurrenceDate ? _self.occurrenceDate : occurrenceDate // ignore: cast_nullable_to_non_nullable
as String?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
