// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_opening.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountOpening {

 String get name; AccountType get type; AccountIcon get icon; String? get iban; int? get openingBalanceCents; String? get openingBalanceDate;
/// Create a copy of AccountOpening
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountOpeningCopyWith<AccountOpening> get copyWith => _$AccountOpeningCopyWithImpl<AccountOpening>(this as AccountOpening, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountOpening;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountOpening&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.icon, _this.icon) || other.icon == _this.icon)&&(identical(other.iban, _this.iban) || other.iban == _this.iban)&&(identical(other.openingBalanceCents, _this.openingBalanceCents) || other.openingBalanceCents == _this.openingBalanceCents)&&(identical(other.openingBalanceDate, _this.openingBalanceDate) || other.openingBalanceDate == _this.openingBalanceDate));
}


@override
int get hashCode {
  final _this = this as AccountOpening;
  return Object.hash(runtimeType,_this.name,_this.type,_this.icon,_this.iban,_this.openingBalanceCents,_this.openingBalanceDate);
}

@override
String toString() {
  final _this = this as AccountOpening;
  return 'AccountOpening(name: ${_this.name}, type: ${_this.type}, icon: ${_this.icon}, iban: ${_this.iban}, openingBalanceCents: ${_this.openingBalanceCents}, openingBalanceDate: ${_this.openingBalanceDate})';
}


}

/// @nodoc
abstract mixin class $AccountOpeningCopyWith<$Res>  {
  factory $AccountOpeningCopyWith(AccountOpening value, $Res Function(AccountOpening) _then) = _$AccountOpeningCopyWithImpl;
@useResult
$Res call({
 String name, AccountType type, AccountIcon icon, String? iban, int? openingBalanceCents, String? openingBalanceDate
});




}
/// @nodoc
class _$AccountOpeningCopyWithImpl<$Res>
    implements $AccountOpeningCopyWith<$Res> {
  _$AccountOpeningCopyWithImpl(this._self, this._then);

  final AccountOpening _self;
  final $Res Function(AccountOpening) _then;

/// Create a copy of AccountOpening
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? type = null,Object? icon = null,Object? iban = freezed,Object? openingBalanceCents = freezed,Object? openingBalanceDate = freezed,}) {
  return _then(AccountOpening(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as AccountType,icon: null == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as AccountIcon,iban: freezed == iban ? _self.iban : iban // ignore: cast_nullable_to_non_nullable
as String?,openingBalanceCents: freezed == openingBalanceCents ? _self.openingBalanceCents : openingBalanceCents // ignore: cast_nullable_to_non_nullable
as int?,openingBalanceDate: freezed == openingBalanceDate ? _self.openingBalanceDate : openingBalanceDate // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AccountOpening].
extension AccountOpeningPatterns on AccountOpening {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountOpening value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountOpening() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountOpening value)  $default,){
final _that = this;
switch (_that) {
case _AccountOpening():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountOpening value)?  $default,){
final _that = this;
switch (_that) {
case _AccountOpening() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  AccountType type,  AccountIcon icon,  String? iban,  int? openingBalanceCents,  String? openingBalanceDate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountOpening() when $default != null:
return $default(_that.name,_that.type,_that.icon,_that.iban,_that.openingBalanceCents,_that.openingBalanceDate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  AccountType type,  AccountIcon icon,  String? iban,  int? openingBalanceCents,  String? openingBalanceDate)  $default,) {final _that = this;
switch (_that) {
case _AccountOpening():
return $default(_that.name,_that.type,_that.icon,_that.iban,_that.openingBalanceCents,_that.openingBalanceDate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  AccountType type,  AccountIcon icon,  String? iban,  int? openingBalanceCents,  String? openingBalanceDate)?  $default,) {final _that = this;
switch (_that) {
case _AccountOpening() when $default != null:
return $default(_that.name,_that.type,_that.icon,_that.iban,_that.openingBalanceCents,_that.openingBalanceDate);case _:
  return null;

}
}

}

/// @nodoc


class _AccountOpening extends AccountOpening {
  const _AccountOpening({required this.name, required this.type, required this.icon, this.iban, this.openingBalanceCents, this.openingBalanceDate}): super._();
  

@override final  String name;
@override final  AccountType type;
@override final  AccountIcon icon;
@override final  String? iban;
@override final  int? openingBalanceCents;
@override final  String? openingBalanceDate;

/// Create a copy of AccountOpening
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountOpeningCopyWith<_AccountOpening> get copyWith => __$AccountOpeningCopyWithImpl<_AccountOpening>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountOpening&&(identical(other.name, name) || other.name == name)&&(identical(other.type, type) || other.type == type)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.iban, iban) || other.iban == iban)&&(identical(other.openingBalanceCents, openingBalanceCents) || other.openingBalanceCents == openingBalanceCents)&&(identical(other.openingBalanceDate, openingBalanceDate) || other.openingBalanceDate == openingBalanceDate));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,type,icon,iban,openingBalanceCents,openingBalanceDate);
}

@override
String toString() {
    return 'AccountOpening(name: $name, type: $type, icon: $icon, iban: $iban, openingBalanceCents: $openingBalanceCents, openingBalanceDate: $openingBalanceDate)';
}


}

/// @nodoc
abstract mixin class _$AccountOpeningCopyWith<$Res> implements $AccountOpeningCopyWith<$Res> {
  factory _$AccountOpeningCopyWith(_AccountOpening value, $Res Function(_AccountOpening) _then) = __$AccountOpeningCopyWithImpl;
@override @useResult
$Res call({
 String name, AccountType type, AccountIcon icon, String? iban, int? openingBalanceCents, String? openingBalanceDate
});




}
/// @nodoc
class __$AccountOpeningCopyWithImpl<$Res>
    implements _$AccountOpeningCopyWith<$Res> {
  __$AccountOpeningCopyWithImpl(this._self, this._then);

  final _AccountOpening _self;
  final $Res Function(_AccountOpening) _then;

/// Create a copy of AccountOpening
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? type = null,Object? icon = null,Object? iban = freezed,Object? openingBalanceCents = freezed,Object? openingBalanceDate = freezed,}) {
  return _then(_AccountOpening(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as AccountType,icon: null == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as AccountIcon,iban: freezed == iban ? _self.iban : iban // ignore: cast_nullable_to_non_nullable
as String?,openingBalanceCents: freezed == openingBalanceCents ? _self.openingBalanceCents : openingBalanceCents // ignore: cast_nullable_to_non_nullable
as int?,openingBalanceDate: freezed == openingBalanceDate ? _self.openingBalanceDate : openingBalanceDate // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
