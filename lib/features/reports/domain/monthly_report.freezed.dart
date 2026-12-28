// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'monthly_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReportCategoryRow {

 Category? get category; int get expenseCents; int get incomeCents; bool get previousActive; int get previousNetCents;
/// Create a copy of ReportCategoryRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReportCategoryRowCopyWith<ReportCategoryRow> get copyWith => _$ReportCategoryRowCopyWithImpl<ReportCategoryRow>(this as ReportCategoryRow, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReportCategoryRow;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReportCategoryRow&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.expenseCents, _this.expenseCents) || other.expenseCents == _this.expenseCents)&&(identical(other.incomeCents, _this.incomeCents) || other.incomeCents == _this.incomeCents)&&(identical(other.previousActive, _this.previousActive) || other.previousActive == _this.previousActive)&&(identical(other.previousNetCents, _this.previousNetCents) || other.previousNetCents == _this.previousNetCents));
}


@override
int get hashCode {
  final _this = this as ReportCategoryRow;
  return Object.hash(runtimeType,_this.category,_this.expenseCents,_this.incomeCents,_this.previousActive,_this.previousNetCents);
}

@override
String toString() {
  final _this = this as ReportCategoryRow;
  return 'ReportCategoryRow(category: ${_this.category}, expenseCents: ${_this.expenseCents}, incomeCents: ${_this.incomeCents}, previousActive: ${_this.previousActive}, previousNetCents: ${_this.previousNetCents})';
}


}

/// @nodoc
abstract mixin class $ReportCategoryRowCopyWith<$Res>  {
  factory $ReportCategoryRowCopyWith(ReportCategoryRow value, $Res Function(ReportCategoryRow) _then) = _$ReportCategoryRowCopyWithImpl;
@useResult
$Res call({
 Category? category, int expenseCents, int incomeCents, bool previousActive, int previousNetCents
});


$CategoryCopyWith<$Res>? get category;

}
/// @nodoc
class _$ReportCategoryRowCopyWithImpl<$Res>
    implements $ReportCategoryRowCopyWith<$Res> {
  _$ReportCategoryRowCopyWithImpl(this._self, this._then);

  final ReportCategoryRow _self;
  final $Res Function(ReportCategoryRow) _then;

/// Create a copy of ReportCategoryRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? category = freezed,Object? expenseCents = null,Object? incomeCents = null,Object? previousActive = null,Object? previousNetCents = null,}) {
  return _then(ReportCategoryRow(
category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as Category?,expenseCents: null == expenseCents ? _self.expenseCents : expenseCents // ignore: cast_nullable_to_non_nullable
as int,incomeCents: null == incomeCents ? _self.incomeCents : incomeCents // ignore: cast_nullable_to_non_nullable
as int,previousActive: null == previousActive ? _self.previousActive : previousActive // ignore: cast_nullable_to_non_nullable
as bool,previousNetCents: null == previousNetCents ? _self.previousNetCents : previousNetCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of ReportCategoryRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CategoryCopyWith<$Res>? get category {
    if (_self.category == null) {
    return null;
  }

  return $CategoryCopyWith<$Res>(_self.category!, (value) {
    return _then(_self.copyWith(category: value));
  });
}
}


/// Adds pattern-matching-related methods to [ReportCategoryRow].
extension ReportCategoryRowPatterns on ReportCategoryRow {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReportCategoryRow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReportCategoryRow() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReportCategoryRow value)  $default,){
final _that = this;
switch (_that) {
case _ReportCategoryRow():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReportCategoryRow value)?  $default,){
final _that = this;
switch (_that) {
case _ReportCategoryRow() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Category? category,  int expenseCents,  int incomeCents,  bool previousActive,  int previousNetCents)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReportCategoryRow() when $default != null:
return $default(_that.category,_that.expenseCents,_that.incomeCents,_that.previousActive,_that.previousNetCents);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Category? category,  int expenseCents,  int incomeCents,  bool previousActive,  int previousNetCents)  $default,) {final _that = this;
switch (_that) {
case _ReportCategoryRow():
return $default(_that.category,_that.expenseCents,_that.incomeCents,_that.previousActive,_that.previousNetCents);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Category? category,  int expenseCents,  int incomeCents,  bool previousActive,  int previousNetCents)?  $default,) {final _that = this;
switch (_that) {
case _ReportCategoryRow() when $default != null:
return $default(_that.category,_that.expenseCents,_that.incomeCents,_that.previousActive,_that.previousNetCents);case _:
  return null;

}
}

}

/// @nodoc


class _ReportCategoryRow extends ReportCategoryRow {
  const _ReportCategoryRow({this.category, required this.expenseCents, required this.incomeCents, this.previousActive = false, this.previousNetCents = 0}): super._();
  

@override final  Category? category;
@override final  int expenseCents;
@override final  int incomeCents;
@override@JsonKey() final  bool previousActive;
@override@JsonKey() final  int previousNetCents;

/// Create a copy of ReportCategoryRow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReportCategoryRowCopyWith<_ReportCategoryRow> get copyWith => __$ReportCategoryRowCopyWithImpl<_ReportCategoryRow>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReportCategoryRow&&(identical(other.category, category) || other.category == category)&&(identical(other.expenseCents, expenseCents) || other.expenseCents == expenseCents)&&(identical(other.incomeCents, incomeCents) || other.incomeCents == incomeCents)&&(identical(other.previousActive, previousActive) || other.previousActive == previousActive)&&(identical(other.previousNetCents, previousNetCents) || other.previousNetCents == previousNetCents));
}


@override
int get hashCode {
    return Object.hash(runtimeType,category,expenseCents,incomeCents,previousActive,previousNetCents);
}

@override
String toString() {
    return 'ReportCategoryRow(category: $category, expenseCents: $expenseCents, incomeCents: $incomeCents, previousActive: $previousActive, previousNetCents: $previousNetCents)';
}


}

/// @nodoc
abstract mixin class _$ReportCategoryRowCopyWith<$Res> implements $ReportCategoryRowCopyWith<$Res> {
  factory _$ReportCategoryRowCopyWith(_ReportCategoryRow value, $Res Function(_ReportCategoryRow) _then) = __$ReportCategoryRowCopyWithImpl;
@override @useResult
$Res call({
 Category? category, int expenseCents, int incomeCents, bool previousActive, int previousNetCents
});


@override $CategoryCopyWith<$Res>? get category;

}
/// @nodoc
class __$ReportCategoryRowCopyWithImpl<$Res>
    implements _$ReportCategoryRowCopyWith<$Res> {
  __$ReportCategoryRowCopyWithImpl(this._self, this._then);

  final _ReportCategoryRow _self;
  final $Res Function(_ReportCategoryRow) _then;

/// Create a copy of ReportCategoryRow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? category = freezed,Object? expenseCents = null,Object? incomeCents = null,Object? previousActive = null,Object? previousNetCents = null,}) {
  return _then(_ReportCategoryRow(
category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as Category?,expenseCents: null == expenseCents ? _self.expenseCents : expenseCents // ignore: cast_nullable_to_non_nullable
as int,incomeCents: null == incomeCents ? _self.incomeCents : incomeCents // ignore: cast_nullable_to_non_nullable
as int,previousActive: null == previousActive ? _self.previousActive : previousActive // ignore: cast_nullable_to_non_nullable
as bool,previousNetCents: null == previousNetCents ? _self.previousNetCents : previousNetCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of ReportCategoryRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CategoryCopyWith<$Res>? get category {
    if (_self.category == null) {
    return null;
  }

  return $CategoryCopyWith<$Res>(_self.category!, (value) {
    return _then(_self.copyWith(category: value));
  });
}
}

/// @nodoc
mixin _$ReportBudgetRow {

 Budget get budget; Category get category; int get actualCents; int? get previousActualCents; bool get isNewInMonth;
/// Create a copy of ReportBudgetRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReportBudgetRowCopyWith<ReportBudgetRow> get copyWith => _$ReportBudgetRowCopyWithImpl<ReportBudgetRow>(this as ReportBudgetRow, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReportBudgetRow;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReportBudgetRow&&(identical(other.budget, _this.budget) || other.budget == _this.budget)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.actualCents, _this.actualCents) || other.actualCents == _this.actualCents)&&(identical(other.previousActualCents, _this.previousActualCents) || other.previousActualCents == _this.previousActualCents)&&(identical(other.isNewInMonth, _this.isNewInMonth) || other.isNewInMonth == _this.isNewInMonth));
}


@override
int get hashCode {
  final _this = this as ReportBudgetRow;
  return Object.hash(runtimeType,_this.budget,_this.category,_this.actualCents,_this.previousActualCents,_this.isNewInMonth);
}

@override
String toString() {
  final _this = this as ReportBudgetRow;
  return 'ReportBudgetRow(budget: ${_this.budget}, category: ${_this.category}, actualCents: ${_this.actualCents}, previousActualCents: ${_this.previousActualCents}, isNewInMonth: ${_this.isNewInMonth})';
}


}

/// @nodoc
abstract mixin class $ReportBudgetRowCopyWith<$Res>  {
  factory $ReportBudgetRowCopyWith(ReportBudgetRow value, $Res Function(ReportBudgetRow) _then) = _$ReportBudgetRowCopyWithImpl;
@useResult
$Res call({
 Budget budget, Category category, int actualCents, int? previousActualCents, bool isNewInMonth
});


$BudgetCopyWith<$Res> get budget;$CategoryCopyWith<$Res> get category;

}
/// @nodoc
class _$ReportBudgetRowCopyWithImpl<$Res>
    implements $ReportBudgetRowCopyWith<$Res> {
  _$ReportBudgetRowCopyWithImpl(this._self, this._then);

  final ReportBudgetRow _self;
  final $Res Function(ReportBudgetRow) _then;

/// Create a copy of ReportBudgetRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? budget = null,Object? category = null,Object? actualCents = null,Object? previousActualCents = freezed,Object? isNewInMonth = null,}) {
  return _then(ReportBudgetRow(
budget: null == budget ? _self.budget : budget // ignore: cast_nullable_to_non_nullable
as Budget,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as Category,actualCents: null == actualCents ? _self.actualCents : actualCents // ignore: cast_nullable_to_non_nullable
as int,previousActualCents: freezed == previousActualCents ? _self.previousActualCents : previousActualCents // ignore: cast_nullable_to_non_nullable
as int?,isNewInMonth: null == isNewInMonth ? _self.isNewInMonth : isNewInMonth // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of ReportBudgetRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BudgetCopyWith<$Res> get budget {
  
  return $BudgetCopyWith<$Res>(_self.budget, (value) {
    return _then(_self.copyWith(budget: value));
  });
}/// Create a copy of ReportBudgetRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CategoryCopyWith<$Res> get category {
  
  return $CategoryCopyWith<$Res>(_self.category, (value) {
    return _then(_self.copyWith(category: value));
  });
}
}


/// Adds pattern-matching-related methods to [ReportBudgetRow].
extension ReportBudgetRowPatterns on ReportBudgetRow {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReportBudgetRow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReportBudgetRow() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReportBudgetRow value)  $default,){
final _that = this;
switch (_that) {
case _ReportBudgetRow():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReportBudgetRow value)?  $default,){
final _that = this;
switch (_that) {
case _ReportBudgetRow() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Budget budget,  Category category,  int actualCents,  int? previousActualCents,  bool isNewInMonth)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReportBudgetRow() when $default != null:
return $default(_that.budget,_that.category,_that.actualCents,_that.previousActualCents,_that.isNewInMonth);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Budget budget,  Category category,  int actualCents,  int? previousActualCents,  bool isNewInMonth)  $default,) {final _that = this;
switch (_that) {
case _ReportBudgetRow():
return $default(_that.budget,_that.category,_that.actualCents,_that.previousActualCents,_that.isNewInMonth);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Budget budget,  Category category,  int actualCents,  int? previousActualCents,  bool isNewInMonth)?  $default,) {final _that = this;
switch (_that) {
case _ReportBudgetRow() when $default != null:
return $default(_that.budget,_that.category,_that.actualCents,_that.previousActualCents,_that.isNewInMonth);case _:
  return null;

}
}

}

/// @nodoc


class _ReportBudgetRow extends ReportBudgetRow {
  const _ReportBudgetRow({required this.budget, required this.category, required this.actualCents, this.previousActualCents, this.isNewInMonth = false}): super._();
  

@override final  Budget budget;
@override final  Category category;
@override final  int actualCents;
@override final  int? previousActualCents;
@override@JsonKey() final  bool isNewInMonth;

/// Create a copy of ReportBudgetRow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReportBudgetRowCopyWith<_ReportBudgetRow> get copyWith => __$ReportBudgetRowCopyWithImpl<_ReportBudgetRow>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReportBudgetRow&&(identical(other.budget, budget) || other.budget == budget)&&(identical(other.category, category) || other.category == category)&&(identical(other.actualCents, actualCents) || other.actualCents == actualCents)&&(identical(other.previousActualCents, previousActualCents) || other.previousActualCents == previousActualCents)&&(identical(other.isNewInMonth, isNewInMonth) || other.isNewInMonth == isNewInMonth));
}


@override
int get hashCode {
    return Object.hash(runtimeType,budget,category,actualCents,previousActualCents,isNewInMonth);
}

@override
String toString() {
    return 'ReportBudgetRow(budget: $budget, category: $category, actualCents: $actualCents, previousActualCents: $previousActualCents, isNewInMonth: $isNewInMonth)';
}


}

/// @nodoc
abstract mixin class _$ReportBudgetRowCopyWith<$Res> implements $ReportBudgetRowCopyWith<$Res> {
  factory _$ReportBudgetRowCopyWith(_ReportBudgetRow value, $Res Function(_ReportBudgetRow) _then) = __$ReportBudgetRowCopyWithImpl;
@override @useResult
$Res call({
 Budget budget, Category category, int actualCents, int? previousActualCents, bool isNewInMonth
});


@override $BudgetCopyWith<$Res> get budget;@override $CategoryCopyWith<$Res> get category;

}
/// @nodoc
class __$ReportBudgetRowCopyWithImpl<$Res>
    implements _$ReportBudgetRowCopyWith<$Res> {
  __$ReportBudgetRowCopyWithImpl(this._self, this._then);

  final _ReportBudgetRow _self;
  final $Res Function(_ReportBudgetRow) _then;

/// Create a copy of ReportBudgetRow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? budget = null,Object? category = null,Object? actualCents = null,Object? previousActualCents = freezed,Object? isNewInMonth = null,}) {
  return _then(_ReportBudgetRow(
budget: null == budget ? _self.budget : budget // ignore: cast_nullable_to_non_nullable
as Budget,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as Category,actualCents: null == actualCents ? _self.actualCents : actualCents // ignore: cast_nullable_to_non_nullable
as int,previousActualCents: freezed == previousActualCents ? _self.previousActualCents : previousActualCents // ignore: cast_nullable_to_non_nullable
as int?,isNewInMonth: null == isNewInMonth ? _self.isNewInMonth : isNewInMonth // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of ReportBudgetRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BudgetCopyWith<$Res> get budget {
  
  return $BudgetCopyWith<$Res>(_self.budget, (value) {
    return _then(_self.copyWith(budget: value));
  });
}/// Create a copy of ReportBudgetRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CategoryCopyWith<$Res> get category {
  
  return $CategoryCopyWith<$Res>(_self.category, (value) {
    return _then(_self.copyWith(category: value));
  });
}
}

/// @nodoc
mixin _$ForecastMonth {

 String get month; int get cashflowCents;
/// Create a copy of ForecastMonth
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ForecastMonthCopyWith<ForecastMonth> get copyWith => _$ForecastMonthCopyWithImpl<ForecastMonth>(this as ForecastMonth, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ForecastMonth;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ForecastMonth&&(identical(other.month, _this.month) || other.month == _this.month)&&(identical(other.cashflowCents, _this.cashflowCents) || other.cashflowCents == _this.cashflowCents));
}


@override
int get hashCode {
  final _this = this as ForecastMonth;
  return Object.hash(runtimeType,_this.month,_this.cashflowCents);
}

@override
String toString() {
  final _this = this as ForecastMonth;
  return 'ForecastMonth(month: ${_this.month}, cashflowCents: ${_this.cashflowCents})';
}


}

/// @nodoc
abstract mixin class $ForecastMonthCopyWith<$Res>  {
  factory $ForecastMonthCopyWith(ForecastMonth value, $Res Function(ForecastMonth) _then) = _$ForecastMonthCopyWithImpl;
@useResult
$Res call({
 String month, int cashflowCents
});




}
/// @nodoc
class _$ForecastMonthCopyWithImpl<$Res>
    implements $ForecastMonthCopyWith<$Res> {
  _$ForecastMonthCopyWithImpl(this._self, this._then);

  final ForecastMonth _self;
  final $Res Function(ForecastMonth) _then;

/// Create a copy of ForecastMonth
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? month = null,Object? cashflowCents = null,}) {
  return _then(ForecastMonth(
month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as String,cashflowCents: null == cashflowCents ? _self.cashflowCents : cashflowCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ForecastMonth].
extension ForecastMonthPatterns on ForecastMonth {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ForecastMonth value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ForecastMonth() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ForecastMonth value)  $default,){
final _that = this;
switch (_that) {
case _ForecastMonth():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ForecastMonth value)?  $default,){
final _that = this;
switch (_that) {
case _ForecastMonth() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String month,  int cashflowCents)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ForecastMonth() when $default != null:
return $default(_that.month,_that.cashflowCents);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String month,  int cashflowCents)  $default,) {final _that = this;
switch (_that) {
case _ForecastMonth():
return $default(_that.month,_that.cashflowCents);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String month,  int cashflowCents)?  $default,) {final _that = this;
switch (_that) {
case _ForecastMonth() when $default != null:
return $default(_that.month,_that.cashflowCents);case _:
  return null;

}
}

}

/// @nodoc


class _ForecastMonth implements ForecastMonth {
  const _ForecastMonth({required this.month, required this.cashflowCents});
  

@override final  String month;
@override final  int cashflowCents;

/// Create a copy of ForecastMonth
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ForecastMonthCopyWith<_ForecastMonth> get copyWith => __$ForecastMonthCopyWithImpl<_ForecastMonth>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ForecastMonth&&(identical(other.month, month) || other.month == month)&&(identical(other.cashflowCents, cashflowCents) || other.cashflowCents == cashflowCents));
}


@override
int get hashCode {
    return Object.hash(runtimeType,month,cashflowCents);
}

@override
String toString() {
    return 'ForecastMonth(month: $month, cashflowCents: $cashflowCents)';
}


}

/// @nodoc
abstract mixin class _$ForecastMonthCopyWith<$Res> implements $ForecastMonthCopyWith<$Res> {
  factory _$ForecastMonthCopyWith(_ForecastMonth value, $Res Function(_ForecastMonth) _then) = __$ForecastMonthCopyWithImpl;
@override @useResult
$Res call({
 String month, int cashflowCents
});




}
/// @nodoc
class __$ForecastMonthCopyWithImpl<$Res>
    implements _$ForecastMonthCopyWith<$Res> {
  __$ForecastMonthCopyWithImpl(this._self, this._then);

  final _ForecastMonth _self;
  final $Res Function(_ForecastMonth) _then;

/// Create a copy of ForecastMonth
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? month = null,Object? cashflowCents = null,}) {
  return _then(_ForecastMonth(
month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as String,cashflowCents: null == cashflowCents ? _self.cashflowCents : cashflowCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$ForecastPoint {

 int get n; String get month; int get valueCents;
/// Create a copy of ForecastPoint
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ForecastPointCopyWith<ForecastPoint> get copyWith => _$ForecastPointCopyWithImpl<ForecastPoint>(this as ForecastPoint, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ForecastPoint;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ForecastPoint&&(identical(other.n, _this.n) || other.n == _this.n)&&(identical(other.month, _this.month) || other.month == _this.month)&&(identical(other.valueCents, _this.valueCents) || other.valueCents == _this.valueCents));
}


@override
int get hashCode {
  final _this = this as ForecastPoint;
  return Object.hash(runtimeType,_this.n,_this.month,_this.valueCents);
}

@override
String toString() {
  final _this = this as ForecastPoint;
  return 'ForecastPoint(n: ${_this.n}, month: ${_this.month}, valueCents: ${_this.valueCents})';
}


}

/// @nodoc
abstract mixin class $ForecastPointCopyWith<$Res>  {
  factory $ForecastPointCopyWith(ForecastPoint value, $Res Function(ForecastPoint) _then) = _$ForecastPointCopyWithImpl;
@useResult
$Res call({
 int n, String month, int valueCents
});




}
/// @nodoc
class _$ForecastPointCopyWithImpl<$Res>
    implements $ForecastPointCopyWith<$Res> {
  _$ForecastPointCopyWithImpl(this._self, this._then);

  final ForecastPoint _self;
  final $Res Function(ForecastPoint) _then;

/// Create a copy of ForecastPoint
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? n = null,Object? month = null,Object? valueCents = null,}) {
  return _then(ForecastPoint(
n: null == n ? _self.n : n // ignore: cast_nullable_to_non_nullable
as int,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as String,valueCents: null == valueCents ? _self.valueCents : valueCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ForecastPoint].
extension ForecastPointPatterns on ForecastPoint {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ForecastPoint value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ForecastPoint() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ForecastPoint value)  $default,){
final _that = this;
switch (_that) {
case _ForecastPoint():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ForecastPoint value)?  $default,){
final _that = this;
switch (_that) {
case _ForecastPoint() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int n,  String month,  int valueCents)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ForecastPoint() when $default != null:
return $default(_that.n,_that.month,_that.valueCents);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int n,  String month,  int valueCents)  $default,) {final _that = this;
switch (_that) {
case _ForecastPoint():
return $default(_that.n,_that.month,_that.valueCents);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int n,  String month,  int valueCents)?  $default,) {final _that = this;
switch (_that) {
case _ForecastPoint() when $default != null:
return $default(_that.n,_that.month,_that.valueCents);case _:
  return null;

}
}

}

/// @nodoc


class _ForecastPoint implements ForecastPoint {
  const _ForecastPoint({required this.n, required this.month, required this.valueCents});
  

@override final  int n;
@override final  String month;
@override final  int valueCents;

/// Create a copy of ForecastPoint
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ForecastPointCopyWith<_ForecastPoint> get copyWith => __$ForecastPointCopyWithImpl<_ForecastPoint>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ForecastPoint&&(identical(other.n, n) || other.n == n)&&(identical(other.month, month) || other.month == month)&&(identical(other.valueCents, valueCents) || other.valueCents == valueCents));
}


@override
int get hashCode {
    return Object.hash(runtimeType,n,month,valueCents);
}

@override
String toString() {
    return 'ForecastPoint(n: $n, month: $month, valueCents: $valueCents)';
}


}

/// @nodoc
abstract mixin class _$ForecastPointCopyWith<$Res> implements $ForecastPointCopyWith<$Res> {
  factory _$ForecastPointCopyWith(_ForecastPoint value, $Res Function(_ForecastPoint) _then) = __$ForecastPointCopyWithImpl;
@override @useResult
$Res call({
 int n, String month, int valueCents
});




}
/// @nodoc
class __$ForecastPointCopyWithImpl<$Res>
    implements _$ForecastPointCopyWith<$Res> {
  __$ForecastPointCopyWithImpl(this._self, this._then);

  final _ForecastPoint _self;
  final $Res Function(_ForecastPoint) _then;

/// Create a copy of ForecastPoint
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? n = null,Object? month = null,Object? valueCents = null,}) {
  return _then(_ForecastPoint(
n: null == n ? _self.n : n // ignore: cast_nullable_to_non_nullable
as int,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as String,valueCents: null == valueCents ? _self.valueCents : valueCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$MonthlyForecast {

 ForecastStatus get status; int get anchorCents; List<ForecastMonth> get months; int? get medianCashflowCents; List<ForecastPoint> get points;
/// Create a copy of MonthlyForecast
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MonthlyForecastCopyWith<MonthlyForecast> get copyWith => _$MonthlyForecastCopyWithImpl<MonthlyForecast>(this as MonthlyForecast, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MonthlyForecast;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MonthlyForecast&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.anchorCents, _this.anchorCents) || other.anchorCents == _this.anchorCents)&&const DeepCollectionEquality().equals(other.months, _this.months)&&(identical(other.medianCashflowCents, _this.medianCashflowCents) || other.medianCashflowCents == _this.medianCashflowCents)&&const DeepCollectionEquality().equals(other.points, _this.points));
}


@override
int get hashCode {
  final _this = this as MonthlyForecast;
  return Object.hash(runtimeType,_this.status,_this.anchorCents,const DeepCollectionEquality().hash(_this.months),_this.medianCashflowCents,const DeepCollectionEquality().hash(_this.points));
}

@override
String toString() {
  final _this = this as MonthlyForecast;
  return 'MonthlyForecast(status: ${_this.status}, anchorCents: ${_this.anchorCents}, months: ${_this.months}, medianCashflowCents: ${_this.medianCashflowCents}, points: ${_this.points})';
}


}

/// @nodoc
abstract mixin class $MonthlyForecastCopyWith<$Res>  {
  factory $MonthlyForecastCopyWith(MonthlyForecast value, $Res Function(MonthlyForecast) _then) = _$MonthlyForecastCopyWithImpl;
@useResult
$Res call({
 ForecastStatus status, int anchorCents, List<ForecastMonth> months, int? medianCashflowCents, List<ForecastPoint> points
});




}
/// @nodoc
class _$MonthlyForecastCopyWithImpl<$Res>
    implements $MonthlyForecastCopyWith<$Res> {
  _$MonthlyForecastCopyWithImpl(this._self, this._then);

  final MonthlyForecast _self;
  final $Res Function(MonthlyForecast) _then;

/// Create a copy of MonthlyForecast
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? anchorCents = null,Object? months = null,Object? medianCashflowCents = freezed,Object? points = null,}) {
  return _then(MonthlyForecast(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ForecastStatus,anchorCents: null == anchorCents ? _self.anchorCents : anchorCents // ignore: cast_nullable_to_non_nullable
as int,months: null == months ? _self.months : months // ignore: cast_nullable_to_non_nullable
as List<ForecastMonth>,medianCashflowCents: freezed == medianCashflowCents ? _self.medianCashflowCents : medianCashflowCents // ignore: cast_nullable_to_non_nullable
as int?,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as List<ForecastPoint>,
  ));
}

}


/// Adds pattern-matching-related methods to [MonthlyForecast].
extension MonthlyForecastPatterns on MonthlyForecast {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MonthlyForecast value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MonthlyForecast() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MonthlyForecast value)  $default,){
final _that = this;
switch (_that) {
case _MonthlyForecast():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MonthlyForecast value)?  $default,){
final _that = this;
switch (_that) {
case _MonthlyForecast() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ForecastStatus status,  int anchorCents,  List<ForecastMonth> months,  int? medianCashflowCents,  List<ForecastPoint> points)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MonthlyForecast() when $default != null:
return $default(_that.status,_that.anchorCents,_that.months,_that.medianCashflowCents,_that.points);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ForecastStatus status,  int anchorCents,  List<ForecastMonth> months,  int? medianCashflowCents,  List<ForecastPoint> points)  $default,) {final _that = this;
switch (_that) {
case _MonthlyForecast():
return $default(_that.status,_that.anchorCents,_that.months,_that.medianCashflowCents,_that.points);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ForecastStatus status,  int anchorCents,  List<ForecastMonth> months,  int? medianCashflowCents,  List<ForecastPoint> points)?  $default,) {final _that = this;
switch (_that) {
case _MonthlyForecast() when $default != null:
return $default(_that.status,_that.anchorCents,_that.months,_that.medianCashflowCents,_that.points);case _:
  return null;

}
}

}

/// @nodoc


class _MonthlyForecast extends MonthlyForecast {
  const _MonthlyForecast({required this.status, required this.anchorCents,  List<ForecastMonth> months = const <ForecastMonth>[], this.medianCashflowCents,  List<ForecastPoint> points = const <ForecastPoint>[]}): _months = months,_points = points,super._();
  

@override final  ForecastStatus status;
@override final  int anchorCents;
 final  List<ForecastMonth> _months;
@override@JsonKey() List<ForecastMonth> get months {
  if (_months is EqualUnmodifiableListView) return _months;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_months);
}

@override final  int? medianCashflowCents;
 final  List<ForecastPoint> _points;
@override@JsonKey() List<ForecastPoint> get points {
  if (_points is EqualUnmodifiableListView) return _points;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_points);
}


/// Create a copy of MonthlyForecast
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MonthlyForecastCopyWith<_MonthlyForecast> get copyWith => __$MonthlyForecastCopyWithImpl<_MonthlyForecast>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MonthlyForecast&&(identical(other.status, status) || other.status == status)&&(identical(other.anchorCents, anchorCents) || other.anchorCents == anchorCents)&&const DeepCollectionEquality().equals(other.months, _months)&&(identical(other.medianCashflowCents, medianCashflowCents) || other.medianCashflowCents == medianCashflowCents)&&const DeepCollectionEquality().equals(other.points, _points));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,anchorCents,const DeepCollectionEquality().hash(_months),medianCashflowCents,const DeepCollectionEquality().hash(_points));
}

@override
String toString() {
    return 'MonthlyForecast(status: $status, anchorCents: $anchorCents, months: $months, medianCashflowCents: $medianCashflowCents, points: $points)';
}


}

/// @nodoc
abstract mixin class _$MonthlyForecastCopyWith<$Res> implements $MonthlyForecastCopyWith<$Res> {
  factory _$MonthlyForecastCopyWith(_MonthlyForecast value, $Res Function(_MonthlyForecast) _then) = __$MonthlyForecastCopyWithImpl;
@override @useResult
$Res call({
 ForecastStatus status, int anchorCents, List<ForecastMonth> months, int? medianCashflowCents, List<ForecastPoint> points
});




}
/// @nodoc
class __$MonthlyForecastCopyWithImpl<$Res>
    implements _$MonthlyForecastCopyWith<$Res> {
  __$MonthlyForecastCopyWithImpl(this._self, this._then);

  final _MonthlyForecast _self;
  final $Res Function(_MonthlyForecast) _then;

/// Create a copy of MonthlyForecast
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? anchorCents = null,Object? months = null,Object? medianCashflowCents = freezed,Object? points = null,}) {
  return _then(_MonthlyForecast(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ForecastStatus,anchorCents: null == anchorCents ? _self.anchorCents : anchorCents // ignore: cast_nullable_to_non_nullable
as int,months: null == months ? _self._months : months // ignore: cast_nullable_to_non_nullable
as List<ForecastMonth>,medianCashflowCents: freezed == medianCashflowCents ? _self.medianCashflowCents : medianCashflowCents // ignore: cast_nullable_to_non_nullable
as int?,points: null == points ? _self._points : points // ignore: cast_nullable_to_non_nullable
as List<ForecastPoint>,
  ));
}


}

/// @nodoc
mixin _$WealthPoint {

 String get month; int get endCents;
/// Create a copy of WealthPoint
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WealthPointCopyWith<WealthPoint> get copyWith => _$WealthPointCopyWithImpl<WealthPoint>(this as WealthPoint, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WealthPoint;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WealthPoint&&(identical(other.month, _this.month) || other.month == _this.month)&&(identical(other.endCents, _this.endCents) || other.endCents == _this.endCents));
}


@override
int get hashCode {
  final _this = this as WealthPoint;
  return Object.hash(runtimeType,_this.month,_this.endCents);
}

@override
String toString() {
  final _this = this as WealthPoint;
  return 'WealthPoint(month: ${_this.month}, endCents: ${_this.endCents})';
}


}

/// @nodoc
abstract mixin class $WealthPointCopyWith<$Res>  {
  factory $WealthPointCopyWith(WealthPoint value, $Res Function(WealthPoint) _then) = _$WealthPointCopyWithImpl;
@useResult
$Res call({
 String month, int endCents
});




}
/// @nodoc
class _$WealthPointCopyWithImpl<$Res>
    implements $WealthPointCopyWith<$Res> {
  _$WealthPointCopyWithImpl(this._self, this._then);

  final WealthPoint _self;
  final $Res Function(WealthPoint) _then;

/// Create a copy of WealthPoint
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? month = null,Object? endCents = null,}) {
  return _then(WealthPoint(
month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as String,endCents: null == endCents ? _self.endCents : endCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [WealthPoint].
extension WealthPointPatterns on WealthPoint {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WealthPoint value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WealthPoint() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WealthPoint value)  $default,){
final _that = this;
switch (_that) {
case _WealthPoint():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WealthPoint value)?  $default,){
final _that = this;
switch (_that) {
case _WealthPoint() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String month,  int endCents)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WealthPoint() when $default != null:
return $default(_that.month,_that.endCents);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String month,  int endCents)  $default,) {final _that = this;
switch (_that) {
case _WealthPoint():
return $default(_that.month,_that.endCents);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String month,  int endCents)?  $default,) {final _that = this;
switch (_that) {
case _WealthPoint() when $default != null:
return $default(_that.month,_that.endCents);case _:
  return null;

}
}

}

/// @nodoc


class _WealthPoint implements WealthPoint {
  const _WealthPoint({required this.month, required this.endCents});
  

@override final  String month;
@override final  int endCents;

/// Create a copy of WealthPoint
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WealthPointCopyWith<_WealthPoint> get copyWith => __$WealthPointCopyWithImpl<_WealthPoint>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WealthPoint&&(identical(other.month, month) || other.month == month)&&(identical(other.endCents, endCents) || other.endCents == endCents));
}


@override
int get hashCode {
    return Object.hash(runtimeType,month,endCents);
}

@override
String toString() {
    return 'WealthPoint(month: $month, endCents: $endCents)';
}


}

/// @nodoc
abstract mixin class _$WealthPointCopyWith<$Res> implements $WealthPointCopyWith<$Res> {
  factory _$WealthPointCopyWith(_WealthPoint value, $Res Function(_WealthPoint) _then) = __$WealthPointCopyWithImpl;
@override @useResult
$Res call({
 String month, int endCents
});




}
/// @nodoc
class __$WealthPointCopyWithImpl<$Res>
    implements _$WealthPointCopyWith<$Res> {
  __$WealthPointCopyWithImpl(this._self, this._then);

  final _WealthPoint _self;
  final $Res Function(_WealthPoint) _then;

/// Create a copy of WealthPoint
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? month = null,Object? endCents = null,}) {
  return _then(_WealthPoint(
month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as String,endCents: null == endCents ? _self.endCents : endCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$LargestExpense {

 Transaction get transaction; Category? get category;
/// Create a copy of LargestExpense
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LargestExpenseCopyWith<LargestExpense> get copyWith => _$LargestExpenseCopyWithImpl<LargestExpense>(this as LargestExpense, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LargestExpense;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LargestExpense&&(identical(other.transaction, _this.transaction) || other.transaction == _this.transaction)&&(identical(other.category, _this.category) || other.category == _this.category));
}


@override
int get hashCode {
  final _this = this as LargestExpense;
  return Object.hash(runtimeType,_this.transaction,_this.category);
}

@override
String toString() {
  final _this = this as LargestExpense;
  return 'LargestExpense(transaction: ${_this.transaction}, category: ${_this.category})';
}


}

/// @nodoc
abstract mixin class $LargestExpenseCopyWith<$Res>  {
  factory $LargestExpenseCopyWith(LargestExpense value, $Res Function(LargestExpense) _then) = _$LargestExpenseCopyWithImpl;
@useResult
$Res call({
 Transaction transaction, Category? category
});


$TransactionCopyWith<$Res> get transaction;$CategoryCopyWith<$Res>? get category;

}
/// @nodoc
class _$LargestExpenseCopyWithImpl<$Res>
    implements $LargestExpenseCopyWith<$Res> {
  _$LargestExpenseCopyWithImpl(this._self, this._then);

  final LargestExpense _self;
  final $Res Function(LargestExpense) _then;

/// Create a copy of LargestExpense
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? transaction = null,Object? category = freezed,}) {
  return _then(LargestExpense(
transaction: null == transaction ? _self.transaction : transaction // ignore: cast_nullable_to_non_nullable
as Transaction,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as Category?,
  ));
}
/// Create a copy of LargestExpense
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TransactionCopyWith<$Res> get transaction {
  
  return $TransactionCopyWith<$Res>(_self.transaction, (value) {
    return _then(_self.copyWith(transaction: value));
  });
}/// Create a copy of LargestExpense
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CategoryCopyWith<$Res>? get category {
    if (_self.category == null) {
    return null;
  }

  return $CategoryCopyWith<$Res>(_self.category!, (value) {
    return _then(_self.copyWith(category: value));
  });
}
}


/// Adds pattern-matching-related methods to [LargestExpense].
extension LargestExpensePatterns on LargestExpense {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LargestExpense value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LargestExpense() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LargestExpense value)  $default,){
final _that = this;
switch (_that) {
case _LargestExpense():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LargestExpense value)?  $default,){
final _that = this;
switch (_that) {
case _LargestExpense() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Transaction transaction,  Category? category)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LargestExpense() when $default != null:
return $default(_that.transaction,_that.category);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Transaction transaction,  Category? category)  $default,) {final _that = this;
switch (_that) {
case _LargestExpense():
return $default(_that.transaction,_that.category);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Transaction transaction,  Category? category)?  $default,) {final _that = this;
switch (_that) {
case _LargestExpense() when $default != null:
return $default(_that.transaction,_that.category);case _:
  return null;

}
}

}

/// @nodoc


class _LargestExpense extends LargestExpense {
  const _LargestExpense({required this.transaction, this.category}): super._();
  

@override final  Transaction transaction;
@override final  Category? category;

/// Create a copy of LargestExpense
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LargestExpenseCopyWith<_LargestExpense> get copyWith => __$LargestExpenseCopyWithImpl<_LargestExpense>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LargestExpense&&(identical(other.transaction, transaction) || other.transaction == transaction)&&(identical(other.category, category) || other.category == category));
}


@override
int get hashCode {
    return Object.hash(runtimeType,transaction,category);
}

@override
String toString() {
    return 'LargestExpense(transaction: $transaction, category: $category)';
}


}

/// @nodoc
abstract mixin class _$LargestExpenseCopyWith<$Res> implements $LargestExpenseCopyWith<$Res> {
  factory _$LargestExpenseCopyWith(_LargestExpense value, $Res Function(_LargestExpense) _then) = __$LargestExpenseCopyWithImpl;
@override @useResult
$Res call({
 Transaction transaction, Category? category
});


@override $TransactionCopyWith<$Res> get transaction;@override $CategoryCopyWith<$Res>? get category;

}
/// @nodoc
class __$LargestExpenseCopyWithImpl<$Res>
    implements _$LargestExpenseCopyWith<$Res> {
  __$LargestExpenseCopyWithImpl(this._self, this._then);

  final _LargestExpense _self;
  final $Res Function(_LargestExpense) _then;

/// Create a copy of LargestExpense
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? transaction = null,Object? category = freezed,}) {
  return _then(_LargestExpense(
transaction: null == transaction ? _self.transaction : transaction // ignore: cast_nullable_to_non_nullable
as Transaction,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as Category?,
  ));
}

/// Create a copy of LargestExpense
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TransactionCopyWith<$Res> get transaction {
  
  return $TransactionCopyWith<$Res>(_self.transaction, (value) {
    return _then(_self.copyWith(transaction: value));
  });
}/// Create a copy of LargestExpense
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CategoryCopyWith<$Res>? get category {
    if (_self.category == null) {
    return null;
  }

  return $CategoryCopyWith<$Res>(_self.category!, (value) {
    return _then(_self.copyWith(category: value));
  });
}
}

/// @nodoc
mixin _$MonthlyReport {

 String get month; String get currentMonth; String get lastCompletedMonth; String? get firstLedgerMonth; bool get hasPreviousMonth; bool get currentMonthEmpty; int get incomeCents; int get expenseCents; int get adjustmentCents; int get previousIncomeCents; int get previousExpenseCents; List<ReportCategoryRow> get categoryRows; int get categoryMaxPositiveNetCents; List<ReportBudgetRow> get budgetRows; int get netWorthStartCents; int get netWorthEndCents; List<WealthPoint> get trend; MonthlyForecast get forecast; List<LargestExpense> get largestExpenses;
/// Create a copy of MonthlyReport
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MonthlyReportCopyWith<MonthlyReport> get copyWith => _$MonthlyReportCopyWithImpl<MonthlyReport>(this as MonthlyReport, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MonthlyReport;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MonthlyReport&&(identical(other.month, _this.month) || other.month == _this.month)&&(identical(other.currentMonth, _this.currentMonth) || other.currentMonth == _this.currentMonth)&&(identical(other.lastCompletedMonth, _this.lastCompletedMonth) || other.lastCompletedMonth == _this.lastCompletedMonth)&&(identical(other.firstLedgerMonth, _this.firstLedgerMonth) || other.firstLedgerMonth == _this.firstLedgerMonth)&&(identical(other.hasPreviousMonth, _this.hasPreviousMonth) || other.hasPreviousMonth == _this.hasPreviousMonth)&&(identical(other.currentMonthEmpty, _this.currentMonthEmpty) || other.currentMonthEmpty == _this.currentMonthEmpty)&&(identical(other.incomeCents, _this.incomeCents) || other.incomeCents == _this.incomeCents)&&(identical(other.expenseCents, _this.expenseCents) || other.expenseCents == _this.expenseCents)&&(identical(other.adjustmentCents, _this.adjustmentCents) || other.adjustmentCents == _this.adjustmentCents)&&(identical(other.previousIncomeCents, _this.previousIncomeCents) || other.previousIncomeCents == _this.previousIncomeCents)&&(identical(other.previousExpenseCents, _this.previousExpenseCents) || other.previousExpenseCents == _this.previousExpenseCents)&&const DeepCollectionEquality().equals(other.categoryRows, _this.categoryRows)&&(identical(other.categoryMaxPositiveNetCents, _this.categoryMaxPositiveNetCents) || other.categoryMaxPositiveNetCents == _this.categoryMaxPositiveNetCents)&&const DeepCollectionEquality().equals(other.budgetRows, _this.budgetRows)&&(identical(other.netWorthStartCents, _this.netWorthStartCents) || other.netWorthStartCents == _this.netWorthStartCents)&&(identical(other.netWorthEndCents, _this.netWorthEndCents) || other.netWorthEndCents == _this.netWorthEndCents)&&const DeepCollectionEquality().equals(other.trend, _this.trend)&&(identical(other.forecast, _this.forecast) || other.forecast == _this.forecast)&&const DeepCollectionEquality().equals(other.largestExpenses, _this.largestExpenses));
}


@override
int get hashCode {
  final _this = this as MonthlyReport;
  return Object.hashAll([runtimeType,_this.month,_this.currentMonth,_this.lastCompletedMonth,_this.firstLedgerMonth,_this.hasPreviousMonth,_this.currentMonthEmpty,_this.incomeCents,_this.expenseCents,_this.adjustmentCents,_this.previousIncomeCents,_this.previousExpenseCents,const DeepCollectionEquality().hash(_this.categoryRows),_this.categoryMaxPositiveNetCents,const DeepCollectionEquality().hash(_this.budgetRows),_this.netWorthStartCents,_this.netWorthEndCents,const DeepCollectionEquality().hash(_this.trend),_this.forecast,const DeepCollectionEquality().hash(_this.largestExpenses)]);
}

@override
String toString() {
  final _this = this as MonthlyReport;
  return 'MonthlyReport(month: ${_this.month}, currentMonth: ${_this.currentMonth}, lastCompletedMonth: ${_this.lastCompletedMonth}, firstLedgerMonth: ${_this.firstLedgerMonth}, hasPreviousMonth: ${_this.hasPreviousMonth}, currentMonthEmpty: ${_this.currentMonthEmpty}, incomeCents: ${_this.incomeCents}, expenseCents: ${_this.expenseCents}, adjustmentCents: ${_this.adjustmentCents}, previousIncomeCents: ${_this.previousIncomeCents}, previousExpenseCents: ${_this.previousExpenseCents}, categoryRows: ${_this.categoryRows}, categoryMaxPositiveNetCents: ${_this.categoryMaxPositiveNetCents}, budgetRows: ${_this.budgetRows}, netWorthStartCents: ${_this.netWorthStartCents}, netWorthEndCents: ${_this.netWorthEndCents}, trend: ${_this.trend}, forecast: ${_this.forecast}, largestExpenses: ${_this.largestExpenses})';
}


}

/// @nodoc
abstract mixin class $MonthlyReportCopyWith<$Res>  {
  factory $MonthlyReportCopyWith(MonthlyReport value, $Res Function(MonthlyReport) _then) = _$MonthlyReportCopyWithImpl;
@useResult
$Res call({
 String month, String currentMonth, String lastCompletedMonth, String? firstLedgerMonth, bool hasPreviousMonth, bool currentMonthEmpty, int incomeCents, int expenseCents, int adjustmentCents, int previousIncomeCents, int previousExpenseCents, List<ReportCategoryRow> categoryRows, int categoryMaxPositiveNetCents, List<ReportBudgetRow> budgetRows, int netWorthStartCents, int netWorthEndCents, List<WealthPoint> trend, MonthlyForecast forecast, List<LargestExpense> largestExpenses
});


$MonthlyForecastCopyWith<$Res> get forecast;

}
/// @nodoc
class _$MonthlyReportCopyWithImpl<$Res>
    implements $MonthlyReportCopyWith<$Res> {
  _$MonthlyReportCopyWithImpl(this._self, this._then);

  final MonthlyReport _self;
  final $Res Function(MonthlyReport) _then;

/// Create a copy of MonthlyReport
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? month = null,Object? currentMonth = null,Object? lastCompletedMonth = null,Object? firstLedgerMonth = freezed,Object? hasPreviousMonth = null,Object? currentMonthEmpty = null,Object? incomeCents = null,Object? expenseCents = null,Object? adjustmentCents = null,Object? previousIncomeCents = null,Object? previousExpenseCents = null,Object? categoryRows = null,Object? categoryMaxPositiveNetCents = null,Object? budgetRows = null,Object? netWorthStartCents = null,Object? netWorthEndCents = null,Object? trend = null,Object? forecast = null,Object? largestExpenses = null,}) {
  return _then(MonthlyReport(
month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as String,currentMonth: null == currentMonth ? _self.currentMonth : currentMonth // ignore: cast_nullable_to_non_nullable
as String,lastCompletedMonth: null == lastCompletedMonth ? _self.lastCompletedMonth : lastCompletedMonth // ignore: cast_nullable_to_non_nullable
as String,firstLedgerMonth: freezed == firstLedgerMonth ? _self.firstLedgerMonth : firstLedgerMonth // ignore: cast_nullable_to_non_nullable
as String?,hasPreviousMonth: null == hasPreviousMonth ? _self.hasPreviousMonth : hasPreviousMonth // ignore: cast_nullable_to_non_nullable
as bool,currentMonthEmpty: null == currentMonthEmpty ? _self.currentMonthEmpty : currentMonthEmpty // ignore: cast_nullable_to_non_nullable
as bool,incomeCents: null == incomeCents ? _self.incomeCents : incomeCents // ignore: cast_nullable_to_non_nullable
as int,expenseCents: null == expenseCents ? _self.expenseCents : expenseCents // ignore: cast_nullable_to_non_nullable
as int,adjustmentCents: null == adjustmentCents ? _self.adjustmentCents : adjustmentCents // ignore: cast_nullable_to_non_nullable
as int,previousIncomeCents: null == previousIncomeCents ? _self.previousIncomeCents : previousIncomeCents // ignore: cast_nullable_to_non_nullable
as int,previousExpenseCents: null == previousExpenseCents ? _self.previousExpenseCents : previousExpenseCents // ignore: cast_nullable_to_non_nullable
as int,categoryRows: null == categoryRows ? _self.categoryRows : categoryRows // ignore: cast_nullable_to_non_nullable
as List<ReportCategoryRow>,categoryMaxPositiveNetCents: null == categoryMaxPositiveNetCents ? _self.categoryMaxPositiveNetCents : categoryMaxPositiveNetCents // ignore: cast_nullable_to_non_nullable
as int,budgetRows: null == budgetRows ? _self.budgetRows : budgetRows // ignore: cast_nullable_to_non_nullable
as List<ReportBudgetRow>,netWorthStartCents: null == netWorthStartCents ? _self.netWorthStartCents : netWorthStartCents // ignore: cast_nullable_to_non_nullable
as int,netWorthEndCents: null == netWorthEndCents ? _self.netWorthEndCents : netWorthEndCents // ignore: cast_nullable_to_non_nullable
as int,trend: null == trend ? _self.trend : trend // ignore: cast_nullable_to_non_nullable
as List<WealthPoint>,forecast: null == forecast ? _self.forecast : forecast // ignore: cast_nullable_to_non_nullable
as MonthlyForecast,largestExpenses: null == largestExpenses ? _self.largestExpenses : largestExpenses // ignore: cast_nullable_to_non_nullable
as List<LargestExpense>,
  ));
}
/// Create a copy of MonthlyReport
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MonthlyForecastCopyWith<$Res> get forecast {
  
  return $MonthlyForecastCopyWith<$Res>(_self.forecast, (value) {
    return _then(_self.copyWith(forecast: value));
  });
}
}


/// Adds pattern-matching-related methods to [MonthlyReport].
extension MonthlyReportPatterns on MonthlyReport {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MonthlyReport value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MonthlyReport() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MonthlyReport value)  $default,){
final _that = this;
switch (_that) {
case _MonthlyReport():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MonthlyReport value)?  $default,){
final _that = this;
switch (_that) {
case _MonthlyReport() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String month,  String currentMonth,  String lastCompletedMonth,  String? firstLedgerMonth,  bool hasPreviousMonth,  bool currentMonthEmpty,  int incomeCents,  int expenseCents,  int adjustmentCents,  int previousIncomeCents,  int previousExpenseCents,  List<ReportCategoryRow> categoryRows,  int categoryMaxPositiveNetCents,  List<ReportBudgetRow> budgetRows,  int netWorthStartCents,  int netWorthEndCents,  List<WealthPoint> trend,  MonthlyForecast forecast,  List<LargestExpense> largestExpenses)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MonthlyReport() when $default != null:
return $default(_that.month,_that.currentMonth,_that.lastCompletedMonth,_that.firstLedgerMonth,_that.hasPreviousMonth,_that.currentMonthEmpty,_that.incomeCents,_that.expenseCents,_that.adjustmentCents,_that.previousIncomeCents,_that.previousExpenseCents,_that.categoryRows,_that.categoryMaxPositiveNetCents,_that.budgetRows,_that.netWorthStartCents,_that.netWorthEndCents,_that.trend,_that.forecast,_that.largestExpenses);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String month,  String currentMonth,  String lastCompletedMonth,  String? firstLedgerMonth,  bool hasPreviousMonth,  bool currentMonthEmpty,  int incomeCents,  int expenseCents,  int adjustmentCents,  int previousIncomeCents,  int previousExpenseCents,  List<ReportCategoryRow> categoryRows,  int categoryMaxPositiveNetCents,  List<ReportBudgetRow> budgetRows,  int netWorthStartCents,  int netWorthEndCents,  List<WealthPoint> trend,  MonthlyForecast forecast,  List<LargestExpense> largestExpenses)  $default,) {final _that = this;
switch (_that) {
case _MonthlyReport():
return $default(_that.month,_that.currentMonth,_that.lastCompletedMonth,_that.firstLedgerMonth,_that.hasPreviousMonth,_that.currentMonthEmpty,_that.incomeCents,_that.expenseCents,_that.adjustmentCents,_that.previousIncomeCents,_that.previousExpenseCents,_that.categoryRows,_that.categoryMaxPositiveNetCents,_that.budgetRows,_that.netWorthStartCents,_that.netWorthEndCents,_that.trend,_that.forecast,_that.largestExpenses);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String month,  String currentMonth,  String lastCompletedMonth,  String? firstLedgerMonth,  bool hasPreviousMonth,  bool currentMonthEmpty,  int incomeCents,  int expenseCents,  int adjustmentCents,  int previousIncomeCents,  int previousExpenseCents,  List<ReportCategoryRow> categoryRows,  int categoryMaxPositiveNetCents,  List<ReportBudgetRow> budgetRows,  int netWorthStartCents,  int netWorthEndCents,  List<WealthPoint> trend,  MonthlyForecast forecast,  List<LargestExpense> largestExpenses)?  $default,) {final _that = this;
switch (_that) {
case _MonthlyReport() when $default != null:
return $default(_that.month,_that.currentMonth,_that.lastCompletedMonth,_that.firstLedgerMonth,_that.hasPreviousMonth,_that.currentMonthEmpty,_that.incomeCents,_that.expenseCents,_that.adjustmentCents,_that.previousIncomeCents,_that.previousExpenseCents,_that.categoryRows,_that.categoryMaxPositiveNetCents,_that.budgetRows,_that.netWorthStartCents,_that.netWorthEndCents,_that.trend,_that.forecast,_that.largestExpenses);case _:
  return null;

}
}

}

/// @nodoc


class _MonthlyReport extends MonthlyReport {
  const _MonthlyReport({required this.month, required this.currentMonth, required this.lastCompletedMonth, this.firstLedgerMonth, this.hasPreviousMonth = false, this.currentMonthEmpty = false, this.incomeCents = 0, this.expenseCents = 0, this.adjustmentCents = 0, this.previousIncomeCents = 0, this.previousExpenseCents = 0,  List<ReportCategoryRow> categoryRows = const <ReportCategoryRow>[], this.categoryMaxPositiveNetCents = 0,  List<ReportBudgetRow> budgetRows = const <ReportBudgetRow>[], this.netWorthStartCents = 0, this.netWorthEndCents = 0,  List<WealthPoint> trend = const <WealthPoint>[], this.forecast = const MonthlyForecast(status: ForecastStatus.unavailable, anchorCents: 0),  List<LargestExpense> largestExpenses = const <LargestExpense>[]}): _categoryRows = categoryRows,_budgetRows = budgetRows,_trend = trend,_largestExpenses = largestExpenses,super._();
  

@override final  String month;
@override final  String currentMonth;
@override final  String lastCompletedMonth;
@override final  String? firstLedgerMonth;
@override@JsonKey() final  bool hasPreviousMonth;
@override@JsonKey() final  bool currentMonthEmpty;
@override@JsonKey() final  int incomeCents;
@override@JsonKey() final  int expenseCents;
@override@JsonKey() final  int adjustmentCents;
@override@JsonKey() final  int previousIncomeCents;
@override@JsonKey() final  int previousExpenseCents;
 final  List<ReportCategoryRow> _categoryRows;
@override@JsonKey() List<ReportCategoryRow> get categoryRows {
  if (_categoryRows is EqualUnmodifiableListView) return _categoryRows;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_categoryRows);
}

@override@JsonKey() final  int categoryMaxPositiveNetCents;
 final  List<ReportBudgetRow> _budgetRows;
@override@JsonKey() List<ReportBudgetRow> get budgetRows {
  if (_budgetRows is EqualUnmodifiableListView) return _budgetRows;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_budgetRows);
}

@override@JsonKey() final  int netWorthStartCents;
@override@JsonKey() final  int netWorthEndCents;
 final  List<WealthPoint> _trend;
@override@JsonKey() List<WealthPoint> get trend {
  if (_trend is EqualUnmodifiableListView) return _trend;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_trend);
}

@override@JsonKey() final  MonthlyForecast forecast;
 final  List<LargestExpense> _largestExpenses;
@override@JsonKey() List<LargestExpense> get largestExpenses {
  if (_largestExpenses is EqualUnmodifiableListView) return _largestExpenses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_largestExpenses);
}


/// Create a copy of MonthlyReport
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MonthlyReportCopyWith<_MonthlyReport> get copyWith => __$MonthlyReportCopyWithImpl<_MonthlyReport>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MonthlyReport&&(identical(other.month, month) || other.month == month)&&(identical(other.currentMonth, currentMonth) || other.currentMonth == currentMonth)&&(identical(other.lastCompletedMonth, lastCompletedMonth) || other.lastCompletedMonth == lastCompletedMonth)&&(identical(other.firstLedgerMonth, firstLedgerMonth) || other.firstLedgerMonth == firstLedgerMonth)&&(identical(other.hasPreviousMonth, hasPreviousMonth) || other.hasPreviousMonth == hasPreviousMonth)&&(identical(other.currentMonthEmpty, currentMonthEmpty) || other.currentMonthEmpty == currentMonthEmpty)&&(identical(other.incomeCents, incomeCents) || other.incomeCents == incomeCents)&&(identical(other.expenseCents, expenseCents) || other.expenseCents == expenseCents)&&(identical(other.adjustmentCents, adjustmentCents) || other.adjustmentCents == adjustmentCents)&&(identical(other.previousIncomeCents, previousIncomeCents) || other.previousIncomeCents == previousIncomeCents)&&(identical(other.previousExpenseCents, previousExpenseCents) || other.previousExpenseCents == previousExpenseCents)&&const DeepCollectionEquality().equals(other.categoryRows, _categoryRows)&&(identical(other.categoryMaxPositiveNetCents, categoryMaxPositiveNetCents) || other.categoryMaxPositiveNetCents == categoryMaxPositiveNetCents)&&const DeepCollectionEquality().equals(other.budgetRows, _budgetRows)&&(identical(other.netWorthStartCents, netWorthStartCents) || other.netWorthStartCents == netWorthStartCents)&&(identical(other.netWorthEndCents, netWorthEndCents) || other.netWorthEndCents == netWorthEndCents)&&const DeepCollectionEquality().equals(other.trend, _trend)&&(identical(other.forecast, forecast) || other.forecast == forecast)&&const DeepCollectionEquality().equals(other.largestExpenses, _largestExpenses));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,month,currentMonth,lastCompletedMonth,firstLedgerMonth,hasPreviousMonth,currentMonthEmpty,incomeCents,expenseCents,adjustmentCents,previousIncomeCents,previousExpenseCents,const DeepCollectionEquality().hash(_categoryRows),categoryMaxPositiveNetCents,const DeepCollectionEquality().hash(_budgetRows),netWorthStartCents,netWorthEndCents,const DeepCollectionEquality().hash(_trend),forecast,const DeepCollectionEquality().hash(_largestExpenses)]);
}

@override
String toString() {
    return 'MonthlyReport(month: $month, currentMonth: $currentMonth, lastCompletedMonth: $lastCompletedMonth, firstLedgerMonth: $firstLedgerMonth, hasPreviousMonth: $hasPreviousMonth, currentMonthEmpty: $currentMonthEmpty, incomeCents: $incomeCents, expenseCents: $expenseCents, adjustmentCents: $adjustmentCents, previousIncomeCents: $previousIncomeCents, previousExpenseCents: $previousExpenseCents, categoryRows: $categoryRows, categoryMaxPositiveNetCents: $categoryMaxPositiveNetCents, budgetRows: $budgetRows, netWorthStartCents: $netWorthStartCents, netWorthEndCents: $netWorthEndCents, trend: $trend, forecast: $forecast, largestExpenses: $largestExpenses)';
}


}

/// @nodoc
abstract mixin class _$MonthlyReportCopyWith<$Res> implements $MonthlyReportCopyWith<$Res> {
  factory _$MonthlyReportCopyWith(_MonthlyReport value, $Res Function(_MonthlyReport) _then) = __$MonthlyReportCopyWithImpl;
@override @useResult
$Res call({
 String month, String currentMonth, String lastCompletedMonth, String? firstLedgerMonth, bool hasPreviousMonth, bool currentMonthEmpty, int incomeCents, int expenseCents, int adjustmentCents, int previousIncomeCents, int previousExpenseCents, List<ReportCategoryRow> categoryRows, int categoryMaxPositiveNetCents, List<ReportBudgetRow> budgetRows, int netWorthStartCents, int netWorthEndCents, List<WealthPoint> trend, MonthlyForecast forecast, List<LargestExpense> largestExpenses
});


@override $MonthlyForecastCopyWith<$Res> get forecast;

}
/// @nodoc
class __$MonthlyReportCopyWithImpl<$Res>
    implements _$MonthlyReportCopyWith<$Res> {
  __$MonthlyReportCopyWithImpl(this._self, this._then);

  final _MonthlyReport _self;
  final $Res Function(_MonthlyReport) _then;

/// Create a copy of MonthlyReport
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? month = null,Object? currentMonth = null,Object? lastCompletedMonth = null,Object? firstLedgerMonth = freezed,Object? hasPreviousMonth = null,Object? currentMonthEmpty = null,Object? incomeCents = null,Object? expenseCents = null,Object? adjustmentCents = null,Object? previousIncomeCents = null,Object? previousExpenseCents = null,Object? categoryRows = null,Object? categoryMaxPositiveNetCents = null,Object? budgetRows = null,Object? netWorthStartCents = null,Object? netWorthEndCents = null,Object? trend = null,Object? forecast = null,Object? largestExpenses = null,}) {
  return _then(_MonthlyReport(
month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as String,currentMonth: null == currentMonth ? _self.currentMonth : currentMonth // ignore: cast_nullable_to_non_nullable
as String,lastCompletedMonth: null == lastCompletedMonth ? _self.lastCompletedMonth : lastCompletedMonth // ignore: cast_nullable_to_non_nullable
as String,firstLedgerMonth: freezed == firstLedgerMonth ? _self.firstLedgerMonth : firstLedgerMonth // ignore: cast_nullable_to_non_nullable
as String?,hasPreviousMonth: null == hasPreviousMonth ? _self.hasPreviousMonth : hasPreviousMonth // ignore: cast_nullable_to_non_nullable
as bool,currentMonthEmpty: null == currentMonthEmpty ? _self.currentMonthEmpty : currentMonthEmpty // ignore: cast_nullable_to_non_nullable
as bool,incomeCents: null == incomeCents ? _self.incomeCents : incomeCents // ignore: cast_nullable_to_non_nullable
as int,expenseCents: null == expenseCents ? _self.expenseCents : expenseCents // ignore: cast_nullable_to_non_nullable
as int,adjustmentCents: null == adjustmentCents ? _self.adjustmentCents : adjustmentCents // ignore: cast_nullable_to_non_nullable
as int,previousIncomeCents: null == previousIncomeCents ? _self.previousIncomeCents : previousIncomeCents // ignore: cast_nullable_to_non_nullable
as int,previousExpenseCents: null == previousExpenseCents ? _self.previousExpenseCents : previousExpenseCents // ignore: cast_nullable_to_non_nullable
as int,categoryRows: null == categoryRows ? _self._categoryRows : categoryRows // ignore: cast_nullable_to_non_nullable
as List<ReportCategoryRow>,categoryMaxPositiveNetCents: null == categoryMaxPositiveNetCents ? _self.categoryMaxPositiveNetCents : categoryMaxPositiveNetCents // ignore: cast_nullable_to_non_nullable
as int,budgetRows: null == budgetRows ? _self._budgetRows : budgetRows // ignore: cast_nullable_to_non_nullable
as List<ReportBudgetRow>,netWorthStartCents: null == netWorthStartCents ? _self.netWorthStartCents : netWorthStartCents // ignore: cast_nullable_to_non_nullable
as int,netWorthEndCents: null == netWorthEndCents ? _self.netWorthEndCents : netWorthEndCents // ignore: cast_nullable_to_non_nullable
as int,trend: null == trend ? _self._trend : trend // ignore: cast_nullable_to_non_nullable
as List<WealthPoint>,forecast: null == forecast ? _self.forecast : forecast // ignore: cast_nullable_to_non_nullable
as MonthlyForecast,largestExpenses: null == largestExpenses ? _self._largestExpenses : largestExpenses // ignore: cast_nullable_to_non_nullable
as List<LargestExpense>,
  ));
}

/// Create a copy of MonthlyReport
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MonthlyForecastCopyWith<$Res> get forecast {
  
  return $MonthlyForecastCopyWith<$Res>(_self.forecast, (value) {
    return _then(_self.copyWith(forecast: value));
  });
}
}

// dart format on
