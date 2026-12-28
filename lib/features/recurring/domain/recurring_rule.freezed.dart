// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recurring_rule.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RecurringRule {

 String get id; TransactionType get type; int get amountCents; String get accountId; String? get targetAccountId; String? get categoryId; String get title; String? get payee; String? get note; int get intervalMonths; String get startDate; int get anchorMonth; int get anchorDay; String? get endDate; String get nextDueDate; String? get lastHandledDate; bool get paused; DateTime? get deletedAt;
/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecurringRuleCopyWith<RecurringRule> get copyWith => _$RecurringRuleCopyWithImpl<RecurringRule>(this as RecurringRule, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecurringRule;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecurringRule&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.amountCents, _this.amountCents) || other.amountCents == _this.amountCents)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.targetAccountId, _this.targetAccountId) || other.targetAccountId == _this.targetAccountId)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.payee, _this.payee) || other.payee == _this.payee)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.intervalMonths, _this.intervalMonths) || other.intervalMonths == _this.intervalMonths)&&(identical(other.startDate, _this.startDate) || other.startDate == _this.startDate)&&(identical(other.anchorMonth, _this.anchorMonth) || other.anchorMonth == _this.anchorMonth)&&(identical(other.anchorDay, _this.anchorDay) || other.anchorDay == _this.anchorDay)&&(identical(other.endDate, _this.endDate) || other.endDate == _this.endDate)&&(identical(other.nextDueDate, _this.nextDueDate) || other.nextDueDate == _this.nextDueDate)&&(identical(other.lastHandledDate, _this.lastHandledDate) || other.lastHandledDate == _this.lastHandledDate)&&(identical(other.paused, _this.paused) || other.paused == _this.paused)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}


@override
int get hashCode {
  final _this = this as RecurringRule;
  return Object.hash(runtimeType,_this.id,_this.type,_this.amountCents,_this.accountId,_this.targetAccountId,_this.categoryId,_this.title,_this.payee,_this.note,_this.intervalMonths,_this.startDate,_this.anchorMonth,_this.anchorDay,_this.endDate,_this.nextDueDate,_this.lastHandledDate,_this.paused,_this.deletedAt);
}

@override
String toString() {
  final _this = this as RecurringRule;
  return 'RecurringRule(id: ${_this.id}, type: ${_this.type}, amountCents: ${_this.amountCents}, accountId: ${_this.accountId}, targetAccountId: ${_this.targetAccountId}, categoryId: ${_this.categoryId}, title: ${_this.title}, payee: ${_this.payee}, note: ${_this.note}, intervalMonths: ${_this.intervalMonths}, startDate: ${_this.startDate}, anchorMonth: ${_this.anchorMonth}, anchorDay: ${_this.anchorDay}, endDate: ${_this.endDate}, nextDueDate: ${_this.nextDueDate}, lastHandledDate: ${_this.lastHandledDate}, paused: ${_this.paused}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $RecurringRuleCopyWith<$Res>  {
  factory $RecurringRuleCopyWith(RecurringRule value, $Res Function(RecurringRule) _then) = _$RecurringRuleCopyWithImpl;
@useResult
$Res call({
 String id, TransactionType type, int amountCents, String accountId, String? targetAccountId, String? categoryId, String title, String? payee, String? note, int intervalMonths, String startDate, int anchorMonth, int anchorDay, String? endDate, String nextDueDate, String? lastHandledDate, bool paused, DateTime? deletedAt
});




}
/// @nodoc
class _$RecurringRuleCopyWithImpl<$Res>
    implements $RecurringRuleCopyWith<$Res> {
  _$RecurringRuleCopyWithImpl(this._self, this._then);

  final RecurringRule _self;
  final $Res Function(RecurringRule) _then;

/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? amountCents = null,Object? accountId = null,Object? targetAccountId = freezed,Object? categoryId = freezed,Object? title = null,Object? payee = freezed,Object? note = freezed,Object? intervalMonths = null,Object? startDate = null,Object? anchorMonth = null,Object? anchorDay = null,Object? endDate = freezed,Object? nextDueDate = null,Object? lastHandledDate = freezed,Object? paused = null,Object? deletedAt = freezed,}) {
  return _then(RecurringRule(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,targetAccountId: freezed == targetAccountId ? _self.targetAccountId : targetAccountId // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,payee: freezed == payee ? _self.payee : payee // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,intervalMonths: null == intervalMonths ? _self.intervalMonths : intervalMonths // ignore: cast_nullable_to_non_nullable
as int,startDate: null == startDate ? _self.startDate : startDate // ignore: cast_nullable_to_non_nullable
as String,anchorMonth: null == anchorMonth ? _self.anchorMonth : anchorMonth // ignore: cast_nullable_to_non_nullable
as int,anchorDay: null == anchorDay ? _self.anchorDay : anchorDay // ignore: cast_nullable_to_non_nullable
as int,endDate: freezed == endDate ? _self.endDate : endDate // ignore: cast_nullable_to_non_nullable
as String?,nextDueDate: null == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as String,lastHandledDate: freezed == lastHandledDate ? _self.lastHandledDate : lastHandledDate // ignore: cast_nullable_to_non_nullable
as String?,paused: null == paused ? _self.paused : paused // ignore: cast_nullable_to_non_nullable
as bool,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [RecurringRule].
extension RecurringRulePatterns on RecurringRule {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecurringRule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecurringRule() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecurringRule value)  $default,){
final _that = this;
switch (_that) {
case _RecurringRule():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecurringRule value)?  $default,){
final _that = this;
switch (_that) {
case _RecurringRule() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  TransactionType type,  int amountCents,  String accountId,  String? targetAccountId,  String? categoryId,  String title,  String? payee,  String? note,  int intervalMonths,  String startDate,  int anchorMonth,  int anchorDay,  String? endDate,  String nextDueDate,  String? lastHandledDate,  bool paused,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecurringRule() when $default != null:
return $default(_that.id,_that.type,_that.amountCents,_that.accountId,_that.targetAccountId,_that.categoryId,_that.title,_that.payee,_that.note,_that.intervalMonths,_that.startDate,_that.anchorMonth,_that.anchorDay,_that.endDate,_that.nextDueDate,_that.lastHandledDate,_that.paused,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  TransactionType type,  int amountCents,  String accountId,  String? targetAccountId,  String? categoryId,  String title,  String? payee,  String? note,  int intervalMonths,  String startDate,  int anchorMonth,  int anchorDay,  String? endDate,  String nextDueDate,  String? lastHandledDate,  bool paused,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _RecurringRule():
return $default(_that.id,_that.type,_that.amountCents,_that.accountId,_that.targetAccountId,_that.categoryId,_that.title,_that.payee,_that.note,_that.intervalMonths,_that.startDate,_that.anchorMonth,_that.anchorDay,_that.endDate,_that.nextDueDate,_that.lastHandledDate,_that.paused,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  TransactionType type,  int amountCents,  String accountId,  String? targetAccountId,  String? categoryId,  String title,  String? payee,  String? note,  int intervalMonths,  String startDate,  int anchorMonth,  int anchorDay,  String? endDate,  String nextDueDate,  String? lastHandledDate,  bool paused,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _RecurringRule() when $default != null:
return $default(_that.id,_that.type,_that.amountCents,_that.accountId,_that.targetAccountId,_that.categoryId,_that.title,_that.payee,_that.note,_that.intervalMonths,_that.startDate,_that.anchorMonth,_that.anchorDay,_that.endDate,_that.nextDueDate,_that.lastHandledDate,_that.paused,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc


class _RecurringRule implements RecurringRule {
  const _RecurringRule({required this.id, required this.type, required this.amountCents, required this.accountId, this.targetAccountId, this.categoryId, required this.title, this.payee, this.note, required this.intervalMonths, required this.startDate, required this.anchorMonth, required this.anchorDay, this.endDate, required this.nextDueDate, this.lastHandledDate, required this.paused, this.deletedAt});
  

@override final  String id;
@override final  TransactionType type;
@override final  int amountCents;
@override final  String accountId;
@override final  String? targetAccountId;
@override final  String? categoryId;
@override final  String title;
@override final  String? payee;
@override final  String? note;
@override final  int intervalMonths;
@override final  String startDate;
@override final  int anchorMonth;
@override final  int anchorDay;
@override final  String? endDate;
@override final  String nextDueDate;
@override final  String? lastHandledDate;
@override final  bool paused;
@override final  DateTime? deletedAt;

/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecurringRuleCopyWith<_RecurringRule> get copyWith => __$RecurringRuleCopyWithImpl<_RecurringRule>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecurringRule&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.amountCents, amountCents) || other.amountCents == amountCents)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.targetAccountId, targetAccountId) || other.targetAccountId == targetAccountId)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.title, title) || other.title == title)&&(identical(other.payee, payee) || other.payee == payee)&&(identical(other.note, note) || other.note == note)&&(identical(other.intervalMonths, intervalMonths) || other.intervalMonths == intervalMonths)&&(identical(other.startDate, startDate) || other.startDate == startDate)&&(identical(other.anchorMonth, anchorMonth) || other.anchorMonth == anchorMonth)&&(identical(other.anchorDay, anchorDay) || other.anchorDay == anchorDay)&&(identical(other.endDate, endDate) || other.endDate == endDate)&&(identical(other.nextDueDate, nextDueDate) || other.nextDueDate == nextDueDate)&&(identical(other.lastHandledDate, lastHandledDate) || other.lastHandledDate == lastHandledDate)&&(identical(other.paused, paused) || other.paused == paused)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,type,amountCents,accountId,targetAccountId,categoryId,title,payee,note,intervalMonths,startDate,anchorMonth,anchorDay,endDate,nextDueDate,lastHandledDate,paused,deletedAt);
}

@override
String toString() {
    return 'RecurringRule(id: $id, type: $type, amountCents: $amountCents, accountId: $accountId, targetAccountId: $targetAccountId, categoryId: $categoryId, title: $title, payee: $payee, note: $note, intervalMonths: $intervalMonths, startDate: $startDate, anchorMonth: $anchorMonth, anchorDay: $anchorDay, endDate: $endDate, nextDueDate: $nextDueDate, lastHandledDate: $lastHandledDate, paused: $paused, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$RecurringRuleCopyWith<$Res> implements $RecurringRuleCopyWith<$Res> {
  factory _$RecurringRuleCopyWith(_RecurringRule value, $Res Function(_RecurringRule) _then) = __$RecurringRuleCopyWithImpl;
@override @useResult
$Res call({
 String id, TransactionType type, int amountCents, String accountId, String? targetAccountId, String? categoryId, String title, String? payee, String? note, int intervalMonths, String startDate, int anchorMonth, int anchorDay, String? endDate, String nextDueDate, String? lastHandledDate, bool paused, DateTime? deletedAt
});




}
/// @nodoc
class __$RecurringRuleCopyWithImpl<$Res>
    implements _$RecurringRuleCopyWith<$Res> {
  __$RecurringRuleCopyWithImpl(this._self, this._then);

  final _RecurringRule _self;
  final $Res Function(_RecurringRule) _then;

/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? amountCents = null,Object? accountId = null,Object? targetAccountId = freezed,Object? categoryId = freezed,Object? title = null,Object? payee = freezed,Object? note = freezed,Object? intervalMonths = null,Object? startDate = null,Object? anchorMonth = null,Object? anchorDay = null,Object? endDate = freezed,Object? nextDueDate = null,Object? lastHandledDate = freezed,Object? paused = null,Object? deletedAt = freezed,}) {
  return _then(_RecurringRule(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,amountCents: null == amountCents ? _self.amountCents : amountCents // ignore: cast_nullable_to_non_nullable
as int,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,targetAccountId: freezed == targetAccountId ? _self.targetAccountId : targetAccountId // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,payee: freezed == payee ? _self.payee : payee // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,intervalMonths: null == intervalMonths ? _self.intervalMonths : intervalMonths // ignore: cast_nullable_to_non_nullable
as int,startDate: null == startDate ? _self.startDate : startDate // ignore: cast_nullable_to_non_nullable
as String,anchorMonth: null == anchorMonth ? _self.anchorMonth : anchorMonth // ignore: cast_nullable_to_non_nullable
as int,anchorDay: null == anchorDay ? _self.anchorDay : anchorDay // ignore: cast_nullable_to_non_nullable
as int,endDate: freezed == endDate ? _self.endDate : endDate // ignore: cast_nullable_to_non_nullable
as String?,nextDueDate: null == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as String,lastHandledDate: freezed == lastHandledDate ? _self.lastHandledDate : lastHandledDate // ignore: cast_nullable_to_non_nullable
as String?,paused: null == paused ? _self.paused : paused // ignore: cast_nullable_to_non_nullable
as bool,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
