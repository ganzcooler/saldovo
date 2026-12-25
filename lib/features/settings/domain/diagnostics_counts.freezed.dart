// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'diagnostics_counts.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DiagnosticsCounts {

 int get accounts; int get categories; int get transactions; int get budgets; int get recurringRules; int get importBatches;
/// Create a copy of DiagnosticsCounts
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DiagnosticsCountsCopyWith<DiagnosticsCounts> get copyWith => _$DiagnosticsCountsCopyWithImpl<DiagnosticsCounts>(this as DiagnosticsCounts, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DiagnosticsCounts;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DiagnosticsCounts&&(identical(other.accounts, _this.accounts) || other.accounts == _this.accounts)&&(identical(other.categories, _this.categories) || other.categories == _this.categories)&&(identical(other.transactions, _this.transactions) || other.transactions == _this.transactions)&&(identical(other.budgets, _this.budgets) || other.budgets == _this.budgets)&&(identical(other.recurringRules, _this.recurringRules) || other.recurringRules == _this.recurringRules)&&(identical(other.importBatches, _this.importBatches) || other.importBatches == _this.importBatches));
}


@override
int get hashCode {
  final _this = this as DiagnosticsCounts;
  return Object.hash(runtimeType,_this.accounts,_this.categories,_this.transactions,_this.budgets,_this.recurringRules,_this.importBatches);
}

@override
String toString() {
  final _this = this as DiagnosticsCounts;
  return 'DiagnosticsCounts(accounts: ${_this.accounts}, categories: ${_this.categories}, transactions: ${_this.transactions}, budgets: ${_this.budgets}, recurringRules: ${_this.recurringRules}, importBatches: ${_this.importBatches})';
}


}

/// @nodoc
abstract mixin class $DiagnosticsCountsCopyWith<$Res>  {
  factory $DiagnosticsCountsCopyWith(DiagnosticsCounts value, $Res Function(DiagnosticsCounts) _then) = _$DiagnosticsCountsCopyWithImpl;
@useResult
$Res call({
 int accounts, int categories, int transactions, int budgets, int recurringRules, int importBatches
});




}
/// @nodoc
class _$DiagnosticsCountsCopyWithImpl<$Res>
    implements $DiagnosticsCountsCopyWith<$Res> {
  _$DiagnosticsCountsCopyWithImpl(this._self, this._then);

  final DiagnosticsCounts _self;
  final $Res Function(DiagnosticsCounts) _then;

/// Create a copy of DiagnosticsCounts
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accounts = null,Object? categories = null,Object? transactions = null,Object? budgets = null,Object? recurringRules = null,Object? importBatches = null,}) {
  return _then(DiagnosticsCounts(
accounts: null == accounts ? _self.accounts : accounts // ignore: cast_nullable_to_non_nullable
as int,categories: null == categories ? _self.categories : categories // ignore: cast_nullable_to_non_nullable
as int,transactions: null == transactions ? _self.transactions : transactions // ignore: cast_nullable_to_non_nullable
as int,budgets: null == budgets ? _self.budgets : budgets // ignore: cast_nullable_to_non_nullable
as int,recurringRules: null == recurringRules ? _self.recurringRules : recurringRules // ignore: cast_nullable_to_non_nullable
as int,importBatches: null == importBatches ? _self.importBatches : importBatches // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [DiagnosticsCounts].
extension DiagnosticsCountsPatterns on DiagnosticsCounts {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DiagnosticsCounts value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DiagnosticsCounts() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DiagnosticsCounts value)  $default,){
final _that = this;
switch (_that) {
case _DiagnosticsCounts():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DiagnosticsCounts value)?  $default,){
final _that = this;
switch (_that) {
case _DiagnosticsCounts() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int accounts,  int categories,  int transactions,  int budgets,  int recurringRules,  int importBatches)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DiagnosticsCounts() when $default != null:
return $default(_that.accounts,_that.categories,_that.transactions,_that.budgets,_that.recurringRules,_that.importBatches);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int accounts,  int categories,  int transactions,  int budgets,  int recurringRules,  int importBatches)  $default,) {final _that = this;
switch (_that) {
case _DiagnosticsCounts():
return $default(_that.accounts,_that.categories,_that.transactions,_that.budgets,_that.recurringRules,_that.importBatches);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int accounts,  int categories,  int transactions,  int budgets,  int recurringRules,  int importBatches)?  $default,) {final _that = this;
switch (_that) {
case _DiagnosticsCounts() when $default != null:
return $default(_that.accounts,_that.categories,_that.transactions,_that.budgets,_that.recurringRules,_that.importBatches);case _:
  return null;

}
}

}

/// @nodoc


class _DiagnosticsCounts implements DiagnosticsCounts {
  const _DiagnosticsCounts({required this.accounts, required this.categories, required this.transactions, required this.budgets, required this.recurringRules, required this.importBatches});
  

@override final  int accounts;
@override final  int categories;
@override final  int transactions;
@override final  int budgets;
@override final  int recurringRules;
@override final  int importBatches;

/// Create a copy of DiagnosticsCounts
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DiagnosticsCountsCopyWith<_DiagnosticsCounts> get copyWith => __$DiagnosticsCountsCopyWithImpl<_DiagnosticsCounts>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DiagnosticsCounts&&(identical(other.accounts, accounts) || other.accounts == accounts)&&(identical(other.categories, categories) || other.categories == categories)&&(identical(other.transactions, transactions) || other.transactions == transactions)&&(identical(other.budgets, budgets) || other.budgets == budgets)&&(identical(other.recurringRules, recurringRules) || other.recurringRules == recurringRules)&&(identical(other.importBatches, importBatches) || other.importBatches == importBatches));
}


@override
int get hashCode {
    return Object.hash(runtimeType,accounts,categories,transactions,budgets,recurringRules,importBatches);
}

@override
String toString() {
    return 'DiagnosticsCounts(accounts: $accounts, categories: $categories, transactions: $transactions, budgets: $budgets, recurringRules: $recurringRules, importBatches: $importBatches)';
}


}

/// @nodoc
abstract mixin class _$DiagnosticsCountsCopyWith<$Res> implements $DiagnosticsCountsCopyWith<$Res> {
  factory _$DiagnosticsCountsCopyWith(_DiagnosticsCounts value, $Res Function(_DiagnosticsCounts) _then) = __$DiagnosticsCountsCopyWithImpl;
@override @useResult
$Res call({
 int accounts, int categories, int transactions, int budgets, int recurringRules, int importBatches
});




}
/// @nodoc
class __$DiagnosticsCountsCopyWithImpl<$Res>
    implements _$DiagnosticsCountsCopyWith<$Res> {
  __$DiagnosticsCountsCopyWithImpl(this._self, this._then);

  final _DiagnosticsCounts _self;
  final $Res Function(_DiagnosticsCounts) _then;

/// Create a copy of DiagnosticsCounts
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accounts = null,Object? categories = null,Object? transactions = null,Object? budgets = null,Object? recurringRules = null,Object? importBatches = null,}) {
  return _then(_DiagnosticsCounts(
accounts: null == accounts ? _self.accounts : accounts // ignore: cast_nullable_to_non_nullable
as int,categories: null == categories ? _self.categories : categories // ignore: cast_nullable_to_non_nullable
as int,transactions: null == transactions ? _self.transactions : transactions // ignore: cast_nullable_to_non_nullable
as int,budgets: null == budgets ? _self.budgets : budgets // ignore: cast_nullable_to_non_nullable
as int,recurringRules: null == recurringRules ? _self.recurringRules : recurringRules // ignore: cast_nullable_to_non_nullable
as int,importBatches: null == importBatches ? _self.importBatches : importBatches // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
