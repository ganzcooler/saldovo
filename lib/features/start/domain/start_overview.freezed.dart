// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'start_overview.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountBalance {

 Account get account; int get balanceCents;
/// Create a copy of AccountBalance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountBalanceCopyWith<AccountBalance> get copyWith => _$AccountBalanceCopyWithImpl<AccountBalance>(this as AccountBalance, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountBalance;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountBalance&&(identical(other.account, _this.account) || other.account == _this.account)&&(identical(other.balanceCents, _this.balanceCents) || other.balanceCents == _this.balanceCents));
}


@override
int get hashCode {
  final _this = this as AccountBalance;
  return Object.hash(runtimeType,_this.account,_this.balanceCents);
}

@override
String toString() {
  final _this = this as AccountBalance;
  return 'AccountBalance(account: ${_this.account}, balanceCents: ${_this.balanceCents})';
}


}

/// @nodoc
abstract mixin class $AccountBalanceCopyWith<$Res>  {
  factory $AccountBalanceCopyWith(AccountBalance value, $Res Function(AccountBalance) _then) = _$AccountBalanceCopyWithImpl;
@useResult
$Res call({
 Account account, int balanceCents
});


$AccountCopyWith<$Res> get account;

}
/// @nodoc
class _$AccountBalanceCopyWithImpl<$Res>
    implements $AccountBalanceCopyWith<$Res> {
  _$AccountBalanceCopyWithImpl(this._self, this._then);

  final AccountBalance _self;
  final $Res Function(AccountBalance) _then;

/// Create a copy of AccountBalance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? account = null,Object? balanceCents = null,}) {
  return _then(AccountBalance(
account: null == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as Account,balanceCents: null == balanceCents ? _self.balanceCents : balanceCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of AccountBalance
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccountCopyWith<$Res> get account {
  
  return $AccountCopyWith<$Res>(_self.account, (value) {
    return _then(_self.copyWith(account: value));
  });
}
}


/// Adds pattern-matching-related methods to [AccountBalance].
extension AccountBalancePatterns on AccountBalance {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountBalance value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountBalance() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountBalance value)  $default,){
final _that = this;
switch (_that) {
case _AccountBalance():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountBalance value)?  $default,){
final _that = this;
switch (_that) {
case _AccountBalance() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Account account,  int balanceCents)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountBalance() when $default != null:
return $default(_that.account,_that.balanceCents);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Account account,  int balanceCents)  $default,) {final _that = this;
switch (_that) {
case _AccountBalance():
return $default(_that.account,_that.balanceCents);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Account account,  int balanceCents)?  $default,) {final _that = this;
switch (_that) {
case _AccountBalance() when $default != null:
return $default(_that.account,_that.balanceCents);case _:
  return null;

}
}

}

/// @nodoc


class _AccountBalance implements AccountBalance {
  const _AccountBalance({required this.account, required this.balanceCents});
  

@override final  Account account;
@override final  int balanceCents;

/// Create a copy of AccountBalance
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountBalanceCopyWith<_AccountBalance> get copyWith => __$AccountBalanceCopyWithImpl<_AccountBalance>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountBalance&&(identical(other.account, account) || other.account == account)&&(identical(other.balanceCents, balanceCents) || other.balanceCents == balanceCents));
}


@override
int get hashCode {
    return Object.hash(runtimeType,account,balanceCents);
}

@override
String toString() {
    return 'AccountBalance(account: $account, balanceCents: $balanceCents)';
}


}

/// @nodoc
abstract mixin class _$AccountBalanceCopyWith<$Res> implements $AccountBalanceCopyWith<$Res> {
  factory _$AccountBalanceCopyWith(_AccountBalance value, $Res Function(_AccountBalance) _then) = __$AccountBalanceCopyWithImpl;
@override @useResult
$Res call({
 Account account, int balanceCents
});


@override $AccountCopyWith<$Res> get account;

}
/// @nodoc
class __$AccountBalanceCopyWithImpl<$Res>
    implements _$AccountBalanceCopyWith<$Res> {
  __$AccountBalanceCopyWithImpl(this._self, this._then);

  final _AccountBalance _self;
  final $Res Function(_AccountBalance) _then;

/// Create a copy of AccountBalance
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? account = null,Object? balanceCents = null,}) {
  return _then(_AccountBalance(
account: null == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as Account,balanceCents: null == balanceCents ? _self.balanceCents : balanceCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of AccountBalance
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccountCopyWith<$Res> get account {
  
  return $AccountCopyWith<$Res>(_self.account, (value) {
    return _then(_self.copyWith(account: value));
  });
}
}

/// @nodoc
mixin _$StartOverview {

 List<AccountBalance> get activeAccounts; int get netWorthCents; bool get hasAccounts; int get incomeCents; int get expenseCents; int get previousIncomeCents; int get previousExpenseCents; int get wealthDeltaCents; int get monthTransactionCount; List<StartCategoryRow> get categoryRows; int get categoryMaxActualCents; List<Transaction> get recentTransactions; List<Account> get allAccounts; List<Category> get allCategories;
/// Create a copy of StartOverview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StartOverviewCopyWith<StartOverview> get copyWith => _$StartOverviewCopyWithImpl<StartOverview>(this as StartOverview, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StartOverview;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StartOverview&&const DeepCollectionEquality().equals(other.activeAccounts, _this.activeAccounts)&&(identical(other.netWorthCents, _this.netWorthCents) || other.netWorthCents == _this.netWorthCents)&&(identical(other.hasAccounts, _this.hasAccounts) || other.hasAccounts == _this.hasAccounts)&&(identical(other.incomeCents, _this.incomeCents) || other.incomeCents == _this.incomeCents)&&(identical(other.expenseCents, _this.expenseCents) || other.expenseCents == _this.expenseCents)&&(identical(other.previousIncomeCents, _this.previousIncomeCents) || other.previousIncomeCents == _this.previousIncomeCents)&&(identical(other.previousExpenseCents, _this.previousExpenseCents) || other.previousExpenseCents == _this.previousExpenseCents)&&(identical(other.wealthDeltaCents, _this.wealthDeltaCents) || other.wealthDeltaCents == _this.wealthDeltaCents)&&(identical(other.monthTransactionCount, _this.monthTransactionCount) || other.monthTransactionCount == _this.monthTransactionCount)&&const DeepCollectionEquality().equals(other.categoryRows, _this.categoryRows)&&(identical(other.categoryMaxActualCents, _this.categoryMaxActualCents) || other.categoryMaxActualCents == _this.categoryMaxActualCents)&&const DeepCollectionEquality().equals(other.recentTransactions, _this.recentTransactions)&&const DeepCollectionEquality().equals(other.allAccounts, _this.allAccounts)&&const DeepCollectionEquality().equals(other.allCategories, _this.allCategories));
}


@override
int get hashCode {
  final _this = this as StartOverview;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.activeAccounts),_this.netWorthCents,_this.hasAccounts,_this.incomeCents,_this.expenseCents,_this.previousIncomeCents,_this.previousExpenseCents,_this.wealthDeltaCents,_this.monthTransactionCount,const DeepCollectionEquality().hash(_this.categoryRows),_this.categoryMaxActualCents,const DeepCollectionEquality().hash(_this.recentTransactions),const DeepCollectionEquality().hash(_this.allAccounts),const DeepCollectionEquality().hash(_this.allCategories));
}

@override
String toString() {
  final _this = this as StartOverview;
  return 'StartOverview(activeAccounts: ${_this.activeAccounts}, netWorthCents: ${_this.netWorthCents}, hasAccounts: ${_this.hasAccounts}, incomeCents: ${_this.incomeCents}, expenseCents: ${_this.expenseCents}, previousIncomeCents: ${_this.previousIncomeCents}, previousExpenseCents: ${_this.previousExpenseCents}, wealthDeltaCents: ${_this.wealthDeltaCents}, monthTransactionCount: ${_this.monthTransactionCount}, categoryRows: ${_this.categoryRows}, categoryMaxActualCents: ${_this.categoryMaxActualCents}, recentTransactions: ${_this.recentTransactions}, allAccounts: ${_this.allAccounts}, allCategories: ${_this.allCategories})';
}


}

/// @nodoc
abstract mixin class $StartOverviewCopyWith<$Res>  {
  factory $StartOverviewCopyWith(StartOverview value, $Res Function(StartOverview) _then) = _$StartOverviewCopyWithImpl;
@useResult
$Res call({
 List<AccountBalance> activeAccounts, int netWorthCents, bool hasAccounts, int incomeCents, int expenseCents, int previousIncomeCents, int previousExpenseCents, int wealthDeltaCents, int monthTransactionCount, List<StartCategoryRow> categoryRows, int categoryMaxActualCents, List<Transaction> recentTransactions, List<Account> allAccounts, List<Category> allCategories
});




}
/// @nodoc
class _$StartOverviewCopyWithImpl<$Res>
    implements $StartOverviewCopyWith<$Res> {
  _$StartOverviewCopyWithImpl(this._self, this._then);

  final StartOverview _self;
  final $Res Function(StartOverview) _then;

/// Create a copy of StartOverview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activeAccounts = null,Object? netWorthCents = null,Object? hasAccounts = null,Object? incomeCents = null,Object? expenseCents = null,Object? previousIncomeCents = null,Object? previousExpenseCents = null,Object? wealthDeltaCents = null,Object? monthTransactionCount = null,Object? categoryRows = null,Object? categoryMaxActualCents = null,Object? recentTransactions = null,Object? allAccounts = null,Object? allCategories = null,}) {
  return _then(StartOverview(
activeAccounts: null == activeAccounts ? _self.activeAccounts : activeAccounts // ignore: cast_nullable_to_non_nullable
as List<AccountBalance>,netWorthCents: null == netWorthCents ? _self.netWorthCents : netWorthCents // ignore: cast_nullable_to_non_nullable
as int,hasAccounts: null == hasAccounts ? _self.hasAccounts : hasAccounts // ignore: cast_nullable_to_non_nullable
as bool,incomeCents: null == incomeCents ? _self.incomeCents : incomeCents // ignore: cast_nullable_to_non_nullable
as int,expenseCents: null == expenseCents ? _self.expenseCents : expenseCents // ignore: cast_nullable_to_non_nullable
as int,previousIncomeCents: null == previousIncomeCents ? _self.previousIncomeCents : previousIncomeCents // ignore: cast_nullable_to_non_nullable
as int,previousExpenseCents: null == previousExpenseCents ? _self.previousExpenseCents : previousExpenseCents // ignore: cast_nullable_to_non_nullable
as int,wealthDeltaCents: null == wealthDeltaCents ? _self.wealthDeltaCents : wealthDeltaCents // ignore: cast_nullable_to_non_nullable
as int,monthTransactionCount: null == monthTransactionCount ? _self.monthTransactionCount : monthTransactionCount // ignore: cast_nullable_to_non_nullable
as int,categoryRows: null == categoryRows ? _self.categoryRows : categoryRows // ignore: cast_nullable_to_non_nullable
as List<StartCategoryRow>,categoryMaxActualCents: null == categoryMaxActualCents ? _self.categoryMaxActualCents : categoryMaxActualCents // ignore: cast_nullable_to_non_nullable
as int,recentTransactions: null == recentTransactions ? _self.recentTransactions : recentTransactions // ignore: cast_nullable_to_non_nullable
as List<Transaction>,allAccounts: null == allAccounts ? _self.allAccounts : allAccounts // ignore: cast_nullable_to_non_nullable
as List<Account>,allCategories: null == allCategories ? _self.allCategories : allCategories // ignore: cast_nullable_to_non_nullable
as List<Category>,
  ));
}

}


/// Adds pattern-matching-related methods to [StartOverview].
extension StartOverviewPatterns on StartOverview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StartOverview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StartOverview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StartOverview value)  $default,){
final _that = this;
switch (_that) {
case _StartOverview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StartOverview value)?  $default,){
final _that = this;
switch (_that) {
case _StartOverview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<AccountBalance> activeAccounts,  int netWorthCents,  bool hasAccounts,  int incomeCents,  int expenseCents,  int previousIncomeCents,  int previousExpenseCents,  int wealthDeltaCents,  int monthTransactionCount,  List<StartCategoryRow> categoryRows,  int categoryMaxActualCents,  List<Transaction> recentTransactions,  List<Account> allAccounts,  List<Category> allCategories)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StartOverview() when $default != null:
return $default(_that.activeAccounts,_that.netWorthCents,_that.hasAccounts,_that.incomeCents,_that.expenseCents,_that.previousIncomeCents,_that.previousExpenseCents,_that.wealthDeltaCents,_that.monthTransactionCount,_that.categoryRows,_that.categoryMaxActualCents,_that.recentTransactions,_that.allAccounts,_that.allCategories);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<AccountBalance> activeAccounts,  int netWorthCents,  bool hasAccounts,  int incomeCents,  int expenseCents,  int previousIncomeCents,  int previousExpenseCents,  int wealthDeltaCents,  int monthTransactionCount,  List<StartCategoryRow> categoryRows,  int categoryMaxActualCents,  List<Transaction> recentTransactions,  List<Account> allAccounts,  List<Category> allCategories)  $default,) {final _that = this;
switch (_that) {
case _StartOverview():
return $default(_that.activeAccounts,_that.netWorthCents,_that.hasAccounts,_that.incomeCents,_that.expenseCents,_that.previousIncomeCents,_that.previousExpenseCents,_that.wealthDeltaCents,_that.monthTransactionCount,_that.categoryRows,_that.categoryMaxActualCents,_that.recentTransactions,_that.allAccounts,_that.allCategories);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<AccountBalance> activeAccounts,  int netWorthCents,  bool hasAccounts,  int incomeCents,  int expenseCents,  int previousIncomeCents,  int previousExpenseCents,  int wealthDeltaCents,  int monthTransactionCount,  List<StartCategoryRow> categoryRows,  int categoryMaxActualCents,  List<Transaction> recentTransactions,  List<Account> allAccounts,  List<Category> allCategories)?  $default,) {final _that = this;
switch (_that) {
case _StartOverview() when $default != null:
return $default(_that.activeAccounts,_that.netWorthCents,_that.hasAccounts,_that.incomeCents,_that.expenseCents,_that.previousIncomeCents,_that.previousExpenseCents,_that.wealthDeltaCents,_that.monthTransactionCount,_that.categoryRows,_that.categoryMaxActualCents,_that.recentTransactions,_that.allAccounts,_that.allCategories);case _:
  return null;

}
}

}

/// @nodoc


class _StartOverview extends StartOverview {
  const _StartOverview({required  List<AccountBalance> activeAccounts, required this.netWorthCents, required this.hasAccounts, this.incomeCents = 0, this.expenseCents = 0, this.previousIncomeCents = 0, this.previousExpenseCents = 0, this.wealthDeltaCents = 0, this.monthTransactionCount = 0,  List<StartCategoryRow> categoryRows = const <StartCategoryRow>[], this.categoryMaxActualCents = 0,  List<Transaction> recentTransactions = const <Transaction>[],  List<Account> allAccounts = const <Account>[],  List<Category> allCategories = const <Category>[]}): _activeAccounts = activeAccounts,_categoryRows = categoryRows,_recentTransactions = recentTransactions,_allAccounts = allAccounts,_allCategories = allCategories,super._();
  

 final  List<AccountBalance> _activeAccounts;
@override List<AccountBalance> get activeAccounts {
  if (_activeAccounts is EqualUnmodifiableListView) return _activeAccounts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_activeAccounts);
}

@override final  int netWorthCents;
@override final  bool hasAccounts;
@override@JsonKey() final  int incomeCents;
@override@JsonKey() final  int expenseCents;
@override@JsonKey() final  int previousIncomeCents;
@override@JsonKey() final  int previousExpenseCents;
@override@JsonKey() final  int wealthDeltaCents;
@override@JsonKey() final  int monthTransactionCount;
 final  List<StartCategoryRow> _categoryRows;
@override@JsonKey() List<StartCategoryRow> get categoryRows {
  if (_categoryRows is EqualUnmodifiableListView) return _categoryRows;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_categoryRows);
}

@override@JsonKey() final  int categoryMaxActualCents;
 final  List<Transaction> _recentTransactions;
@override@JsonKey() List<Transaction> get recentTransactions {
  if (_recentTransactions is EqualUnmodifiableListView) return _recentTransactions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_recentTransactions);
}

 final  List<Account> _allAccounts;
@override@JsonKey() List<Account> get allAccounts {
  if (_allAccounts is EqualUnmodifiableListView) return _allAccounts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allAccounts);
}

 final  List<Category> _allCategories;
@override@JsonKey() List<Category> get allCategories {
  if (_allCategories is EqualUnmodifiableListView) return _allCategories;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allCategories);
}


/// Create a copy of StartOverview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StartOverviewCopyWith<_StartOverview> get copyWith => __$StartOverviewCopyWithImpl<_StartOverview>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StartOverview&&const DeepCollectionEquality().equals(other.activeAccounts, _activeAccounts)&&(identical(other.netWorthCents, netWorthCents) || other.netWorthCents == netWorthCents)&&(identical(other.hasAccounts, hasAccounts) || other.hasAccounts == hasAccounts)&&(identical(other.incomeCents, incomeCents) || other.incomeCents == incomeCents)&&(identical(other.expenseCents, expenseCents) || other.expenseCents == expenseCents)&&(identical(other.previousIncomeCents, previousIncomeCents) || other.previousIncomeCents == previousIncomeCents)&&(identical(other.previousExpenseCents, previousExpenseCents) || other.previousExpenseCents == previousExpenseCents)&&(identical(other.wealthDeltaCents, wealthDeltaCents) || other.wealthDeltaCents == wealthDeltaCents)&&(identical(other.monthTransactionCount, monthTransactionCount) || other.monthTransactionCount == monthTransactionCount)&&const DeepCollectionEquality().equals(other.categoryRows, _categoryRows)&&(identical(other.categoryMaxActualCents, categoryMaxActualCents) || other.categoryMaxActualCents == categoryMaxActualCents)&&const DeepCollectionEquality().equals(other.recentTransactions, _recentTransactions)&&const DeepCollectionEquality().equals(other.allAccounts, _allAccounts)&&const DeepCollectionEquality().equals(other.allCategories, _allCategories));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_activeAccounts),netWorthCents,hasAccounts,incomeCents,expenseCents,previousIncomeCents,previousExpenseCents,wealthDeltaCents,monthTransactionCount,const DeepCollectionEquality().hash(_categoryRows),categoryMaxActualCents,const DeepCollectionEquality().hash(_recentTransactions),const DeepCollectionEquality().hash(_allAccounts),const DeepCollectionEquality().hash(_allCategories));
}

@override
String toString() {
    return 'StartOverview(activeAccounts: $activeAccounts, netWorthCents: $netWorthCents, hasAccounts: $hasAccounts, incomeCents: $incomeCents, expenseCents: $expenseCents, previousIncomeCents: $previousIncomeCents, previousExpenseCents: $previousExpenseCents, wealthDeltaCents: $wealthDeltaCents, monthTransactionCount: $monthTransactionCount, categoryRows: $categoryRows, categoryMaxActualCents: $categoryMaxActualCents, recentTransactions: $recentTransactions, allAccounts: $allAccounts, allCategories: $allCategories)';
}


}

/// @nodoc
abstract mixin class _$StartOverviewCopyWith<$Res> implements $StartOverviewCopyWith<$Res> {
  factory _$StartOverviewCopyWith(_StartOverview value, $Res Function(_StartOverview) _then) = __$StartOverviewCopyWithImpl;
@override @useResult
$Res call({
 List<AccountBalance> activeAccounts, int netWorthCents, bool hasAccounts, int incomeCents, int expenseCents, int previousIncomeCents, int previousExpenseCents, int wealthDeltaCents, int monthTransactionCount, List<StartCategoryRow> categoryRows, int categoryMaxActualCents, List<Transaction> recentTransactions, List<Account> allAccounts, List<Category> allCategories
});




}
/// @nodoc
class __$StartOverviewCopyWithImpl<$Res>
    implements _$StartOverviewCopyWith<$Res> {
  __$StartOverviewCopyWithImpl(this._self, this._then);

  final _StartOverview _self;
  final $Res Function(_StartOverview) _then;

/// Create a copy of StartOverview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activeAccounts = null,Object? netWorthCents = null,Object? hasAccounts = null,Object? incomeCents = null,Object? expenseCents = null,Object? previousIncomeCents = null,Object? previousExpenseCents = null,Object? wealthDeltaCents = null,Object? monthTransactionCount = null,Object? categoryRows = null,Object? categoryMaxActualCents = null,Object? recentTransactions = null,Object? allAccounts = null,Object? allCategories = null,}) {
  return _then(_StartOverview(
activeAccounts: null == activeAccounts ? _self._activeAccounts : activeAccounts // ignore: cast_nullable_to_non_nullable
as List<AccountBalance>,netWorthCents: null == netWorthCents ? _self.netWorthCents : netWorthCents // ignore: cast_nullable_to_non_nullable
as int,hasAccounts: null == hasAccounts ? _self.hasAccounts : hasAccounts // ignore: cast_nullable_to_non_nullable
as bool,incomeCents: null == incomeCents ? _self.incomeCents : incomeCents // ignore: cast_nullable_to_non_nullable
as int,expenseCents: null == expenseCents ? _self.expenseCents : expenseCents // ignore: cast_nullable_to_non_nullable
as int,previousIncomeCents: null == previousIncomeCents ? _self.previousIncomeCents : previousIncomeCents // ignore: cast_nullable_to_non_nullable
as int,previousExpenseCents: null == previousExpenseCents ? _self.previousExpenseCents : previousExpenseCents // ignore: cast_nullable_to_non_nullable
as int,wealthDeltaCents: null == wealthDeltaCents ? _self.wealthDeltaCents : wealthDeltaCents // ignore: cast_nullable_to_non_nullable
as int,monthTransactionCount: null == monthTransactionCount ? _self.monthTransactionCount : monthTransactionCount // ignore: cast_nullable_to_non_nullable
as int,categoryRows: null == categoryRows ? _self._categoryRows : categoryRows // ignore: cast_nullable_to_non_nullable
as List<StartCategoryRow>,categoryMaxActualCents: null == categoryMaxActualCents ? _self.categoryMaxActualCents : categoryMaxActualCents // ignore: cast_nullable_to_non_nullable
as int,recentTransactions: null == recentTransactions ? _self._recentTransactions : recentTransactions // ignore: cast_nullable_to_non_nullable
as List<Transaction>,allAccounts: null == allAccounts ? _self._allAccounts : allAccounts // ignore: cast_nullable_to_non_nullable
as List<Account>,allCategories: null == allCategories ? _self._allCategories : allCategories // ignore: cast_nullable_to_non_nullable
as List<Category>,
  ));
}


}

// dart format on
