// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'budget_overview.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BudgetOverview {

 Budget get budget; String get categoryName; String? get categoryIcon; String? get categoryColor; bool get categoryArchived; int get consumptionCents;
/// Create a copy of BudgetOverview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BudgetOverviewCopyWith<BudgetOverview> get copyWith => _$BudgetOverviewCopyWithImpl<BudgetOverview>(this as BudgetOverview, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BudgetOverview;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BudgetOverview&&(identical(other.budget, _this.budget) || other.budget == _this.budget)&&(identical(other.categoryName, _this.categoryName) || other.categoryName == _this.categoryName)&&(identical(other.categoryIcon, _this.categoryIcon) || other.categoryIcon == _this.categoryIcon)&&(identical(other.categoryColor, _this.categoryColor) || other.categoryColor == _this.categoryColor)&&(identical(other.categoryArchived, _this.categoryArchived) || other.categoryArchived == _this.categoryArchived)&&(identical(other.consumptionCents, _this.consumptionCents) || other.consumptionCents == _this.consumptionCents));
}


@override
int get hashCode {
  final _this = this as BudgetOverview;
  return Object.hash(runtimeType,_this.budget,_this.categoryName,_this.categoryIcon,_this.categoryColor,_this.categoryArchived,_this.consumptionCents);
}

@override
String toString() {
  final _this = this as BudgetOverview;
  return 'BudgetOverview(budget: ${_this.budget}, categoryName: ${_this.categoryName}, categoryIcon: ${_this.categoryIcon}, categoryColor: ${_this.categoryColor}, categoryArchived: ${_this.categoryArchived}, consumptionCents: ${_this.consumptionCents})';
}


}

/// @nodoc
abstract mixin class $BudgetOverviewCopyWith<$Res>  {
  factory $BudgetOverviewCopyWith(BudgetOverview value, $Res Function(BudgetOverview) _then) = _$BudgetOverviewCopyWithImpl;
@useResult
$Res call({
 Budget budget, String categoryName, String? categoryIcon, String? categoryColor, bool categoryArchived, int consumptionCents
});


$BudgetCopyWith<$Res> get budget;

}
/// @nodoc
class _$BudgetOverviewCopyWithImpl<$Res>
    implements $BudgetOverviewCopyWith<$Res> {
  _$BudgetOverviewCopyWithImpl(this._self, this._then);

  final BudgetOverview _self;
  final $Res Function(BudgetOverview) _then;

/// Create a copy of BudgetOverview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? budget = null,Object? categoryName = null,Object? categoryIcon = freezed,Object? categoryColor = freezed,Object? categoryArchived = null,Object? consumptionCents = null,}) {
  return _then(BudgetOverview(
budget: null == budget ? _self.budget : budget // ignore: cast_nullable_to_non_nullable
as Budget,categoryName: null == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String,categoryIcon: freezed == categoryIcon ? _self.categoryIcon : categoryIcon // ignore: cast_nullable_to_non_nullable
as String?,categoryColor: freezed == categoryColor ? _self.categoryColor : categoryColor // ignore: cast_nullable_to_non_nullable
as String?,categoryArchived: null == categoryArchived ? _self.categoryArchived : categoryArchived // ignore: cast_nullable_to_non_nullable
as bool,consumptionCents: null == consumptionCents ? _self.consumptionCents : consumptionCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of BudgetOverview
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BudgetCopyWith<$Res> get budget {
  
  return $BudgetCopyWith<$Res>(_self.budget, (value) {
    return _then(_self.copyWith(budget: value));
  });
}
}


/// Adds pattern-matching-related methods to [BudgetOverview].
extension BudgetOverviewPatterns on BudgetOverview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BudgetOverview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BudgetOverview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BudgetOverview value)  $default,){
final _that = this;
switch (_that) {
case _BudgetOverview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BudgetOverview value)?  $default,){
final _that = this;
switch (_that) {
case _BudgetOverview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Budget budget,  String categoryName,  String? categoryIcon,  String? categoryColor,  bool categoryArchived,  int consumptionCents)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BudgetOverview() when $default != null:
return $default(_that.budget,_that.categoryName,_that.categoryIcon,_that.categoryColor,_that.categoryArchived,_that.consumptionCents);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Budget budget,  String categoryName,  String? categoryIcon,  String? categoryColor,  bool categoryArchived,  int consumptionCents)  $default,) {final _that = this;
switch (_that) {
case _BudgetOverview():
return $default(_that.budget,_that.categoryName,_that.categoryIcon,_that.categoryColor,_that.categoryArchived,_that.consumptionCents);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Budget budget,  String categoryName,  String? categoryIcon,  String? categoryColor,  bool categoryArchived,  int consumptionCents)?  $default,) {final _that = this;
switch (_that) {
case _BudgetOverview() when $default != null:
return $default(_that.budget,_that.categoryName,_that.categoryIcon,_that.categoryColor,_that.categoryArchived,_that.consumptionCents);case _:
  return null;

}
}

}

/// @nodoc


class _BudgetOverview extends BudgetOverview {
  const _BudgetOverview({required this.budget, required this.categoryName, this.categoryIcon, this.categoryColor, this.categoryArchived = false, this.consumptionCents = 0}): super._();
  

@override final  Budget budget;
@override final  String categoryName;
@override final  String? categoryIcon;
@override final  String? categoryColor;
@override@JsonKey() final  bool categoryArchived;
@override@JsonKey() final  int consumptionCents;

/// Create a copy of BudgetOverview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BudgetOverviewCopyWith<_BudgetOverview> get copyWith => __$BudgetOverviewCopyWithImpl<_BudgetOverview>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BudgetOverview&&(identical(other.budget, budget) || other.budget == budget)&&(identical(other.categoryName, categoryName) || other.categoryName == categoryName)&&(identical(other.categoryIcon, categoryIcon) || other.categoryIcon == categoryIcon)&&(identical(other.categoryColor, categoryColor) || other.categoryColor == categoryColor)&&(identical(other.categoryArchived, categoryArchived) || other.categoryArchived == categoryArchived)&&(identical(other.consumptionCents, consumptionCents) || other.consumptionCents == consumptionCents));
}


@override
int get hashCode {
    return Object.hash(runtimeType,budget,categoryName,categoryIcon,categoryColor,categoryArchived,consumptionCents);
}

@override
String toString() {
    return 'BudgetOverview(budget: $budget, categoryName: $categoryName, categoryIcon: $categoryIcon, categoryColor: $categoryColor, categoryArchived: $categoryArchived, consumptionCents: $consumptionCents)';
}


}

/// @nodoc
abstract mixin class _$BudgetOverviewCopyWith<$Res> implements $BudgetOverviewCopyWith<$Res> {
  factory _$BudgetOverviewCopyWith(_BudgetOverview value, $Res Function(_BudgetOverview) _then) = __$BudgetOverviewCopyWithImpl;
@override @useResult
$Res call({
 Budget budget, String categoryName, String? categoryIcon, String? categoryColor, bool categoryArchived, int consumptionCents
});


@override $BudgetCopyWith<$Res> get budget;

}
/// @nodoc
class __$BudgetOverviewCopyWithImpl<$Res>
    implements _$BudgetOverviewCopyWith<$Res> {
  __$BudgetOverviewCopyWithImpl(this._self, this._then);

  final _BudgetOverview _self;
  final $Res Function(_BudgetOverview) _then;

/// Create a copy of BudgetOverview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? budget = null,Object? categoryName = null,Object? categoryIcon = freezed,Object? categoryColor = freezed,Object? categoryArchived = null,Object? consumptionCents = null,}) {
  return _then(_BudgetOverview(
budget: null == budget ? _self.budget : budget // ignore: cast_nullable_to_non_nullable
as Budget,categoryName: null == categoryName ? _self.categoryName : categoryName // ignore: cast_nullable_to_non_nullable
as String,categoryIcon: freezed == categoryIcon ? _self.categoryIcon : categoryIcon // ignore: cast_nullable_to_non_nullable
as String?,categoryColor: freezed == categoryColor ? _self.categoryColor : categoryColor // ignore: cast_nullable_to_non_nullable
as String?,categoryArchived: null == categoryArchived ? _self.categoryArchived : categoryArchived // ignore: cast_nullable_to_non_nullable
as bool,consumptionCents: null == consumptionCents ? _self.consumptionCents : consumptionCents // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of BudgetOverview
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BudgetCopyWith<$Res> get budget {
  
  return $BudgetCopyWith<$Res>(_self.budget, (value) {
    return _then(_self.copyWith(budget: value));
  });
}
}

// dart format on
