// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'accounts_action_controller.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AccountsActionState {

 bool get busy; Object? get actionError;
/// Create a copy of AccountsActionState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountsActionStateCopyWith<AccountsActionState> get copyWith => _$AccountsActionStateCopyWithImpl<AccountsActionState>(this as AccountsActionState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AccountsActionState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountsActionState&&(identical(other.busy, _this.busy) || other.busy == _this.busy)&&const DeepCollectionEquality().equals(other.actionError, _this.actionError));
}


@override
int get hashCode {
  final _this = this as AccountsActionState;
  return Object.hash(runtimeType,_this.busy,const DeepCollectionEquality().hash(_this.actionError));
}

@override
String toString() {
  final _this = this as AccountsActionState;
  return 'AccountsActionState(busy: ${_this.busy}, actionError: ${_this.actionError})';
}


}

/// @nodoc
abstract mixin class $AccountsActionStateCopyWith<$Res>  {
  factory $AccountsActionStateCopyWith(AccountsActionState value, $Res Function(AccountsActionState) _then) = _$AccountsActionStateCopyWithImpl;
@useResult
$Res call({
 bool busy, Object? actionError
});




}
/// @nodoc
class _$AccountsActionStateCopyWithImpl<$Res>
    implements $AccountsActionStateCopyWith<$Res> {
  _$AccountsActionStateCopyWithImpl(this._self, this._then);

  final AccountsActionState _self;
  final $Res Function(AccountsActionState) _then;

/// Create a copy of AccountsActionState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? busy = null,Object? actionError = freezed,}) {
  return _then(AccountsActionState(
busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,actionError: freezed == actionError ? _self.actionError : actionError ,
  ));
}

}


/// Adds pattern-matching-related methods to [AccountsActionState].
extension AccountsActionStatePatterns on AccountsActionState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountsActionState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountsActionState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountsActionState value)  $default,){
final _that = this;
switch (_that) {
case _AccountsActionState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountsActionState value)?  $default,){
final _that = this;
switch (_that) {
case _AccountsActionState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool busy,  Object? actionError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountsActionState() when $default != null:
return $default(_that.busy,_that.actionError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool busy,  Object? actionError)  $default,) {final _that = this;
switch (_that) {
case _AccountsActionState():
return $default(_that.busy,_that.actionError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool busy,  Object? actionError)?  $default,) {final _that = this;
switch (_that) {
case _AccountsActionState() when $default != null:
return $default(_that.busy,_that.actionError);case _:
  return null;

}
}

}

/// @nodoc


class _AccountsActionState implements AccountsActionState {
  const _AccountsActionState({this.busy = false, this.actionError});
  

@override@JsonKey() final  bool busy;
@override final  Object? actionError;

/// Create a copy of AccountsActionState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountsActionStateCopyWith<_AccountsActionState> get copyWith => __$AccountsActionStateCopyWithImpl<_AccountsActionState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountsActionState&&(identical(other.busy, busy) || other.busy == busy)&&const DeepCollectionEquality().equals(other.actionError, actionError));
}


@override
int get hashCode {
    return Object.hash(runtimeType,busy,const DeepCollectionEquality().hash(actionError));
}

@override
String toString() {
    return 'AccountsActionState(busy: $busy, actionError: $actionError)';
}


}

/// @nodoc
abstract mixin class _$AccountsActionStateCopyWith<$Res> implements $AccountsActionStateCopyWith<$Res> {
  factory _$AccountsActionStateCopyWith(_AccountsActionState value, $Res Function(_AccountsActionState) _then) = __$AccountsActionStateCopyWithImpl;
@override @useResult
$Res call({
 bool busy, Object? actionError
});




}
/// @nodoc
class __$AccountsActionStateCopyWithImpl<$Res>
    implements _$AccountsActionStateCopyWith<$Res> {
  __$AccountsActionStateCopyWithImpl(this._self, this._then);

  final _AccountsActionState _self;
  final $Res Function(_AccountsActionState) _then;

/// Create a copy of AccountsActionState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? busy = null,Object? actionError = freezed,}) {
  return _then(_AccountsActionState(
busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,actionError: freezed == actionError ? _self.actionError : actionError ,
  ));
}


}

// dart format on
