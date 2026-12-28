// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_lock_controller.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppLockState {

 bool get initialized; AppLockSettings get settings; bool get locked; bool get authenticating; AppLockIssue? get lockIssue; AppLockAvailability get availability; bool get settingsBusy; AppLockIssue? get settingsIssue; bool get timeoutSaving; Object? get settingsError; Object? get settingsLoadError;
/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppLockStateCopyWith<AppLockState> get copyWith => _$AppLockStateCopyWithImpl<AppLockState>(this as AppLockState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AppLockState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppLockState&&(identical(other.initialized, _this.initialized) || other.initialized == _this.initialized)&&(identical(other.settings, _this.settings) || other.settings == _this.settings)&&(identical(other.locked, _this.locked) || other.locked == _this.locked)&&(identical(other.authenticating, _this.authenticating) || other.authenticating == _this.authenticating)&&(identical(other.lockIssue, _this.lockIssue) || other.lockIssue == _this.lockIssue)&&(identical(other.availability, _this.availability) || other.availability == _this.availability)&&(identical(other.settingsBusy, _this.settingsBusy) || other.settingsBusy == _this.settingsBusy)&&(identical(other.settingsIssue, _this.settingsIssue) || other.settingsIssue == _this.settingsIssue)&&(identical(other.timeoutSaving, _this.timeoutSaving) || other.timeoutSaving == _this.timeoutSaving)&&const DeepCollectionEquality().equals(other.settingsError, _this.settingsError)&&const DeepCollectionEquality().equals(other.settingsLoadError, _this.settingsLoadError));
}


@override
int get hashCode {
  final _this = this as AppLockState;
  return Object.hash(runtimeType,_this.initialized,_this.settings,_this.locked,_this.authenticating,_this.lockIssue,_this.availability,_this.settingsBusy,_this.settingsIssue,_this.timeoutSaving,const DeepCollectionEquality().hash(_this.settingsError),const DeepCollectionEquality().hash(_this.settingsLoadError));
}

@override
String toString() {
  final _this = this as AppLockState;
  return 'AppLockState(initialized: ${_this.initialized}, settings: ${_this.settings}, locked: ${_this.locked}, authenticating: ${_this.authenticating}, lockIssue: ${_this.lockIssue}, availability: ${_this.availability}, settingsBusy: ${_this.settingsBusy}, settingsIssue: ${_this.settingsIssue}, timeoutSaving: ${_this.timeoutSaving}, settingsError: ${_this.settingsError}, settingsLoadError: ${_this.settingsLoadError})';
}


}

/// @nodoc
abstract mixin class $AppLockStateCopyWith<$Res>  {
  factory $AppLockStateCopyWith(AppLockState value, $Res Function(AppLockState) _then) = _$AppLockStateCopyWithImpl;
@useResult
$Res call({
 bool initialized, AppLockSettings settings, bool locked, bool authenticating, AppLockIssue? lockIssue, AppLockAvailability availability, bool settingsBusy, AppLockIssue? settingsIssue, bool timeoutSaving, Object? settingsError, Object? settingsLoadError
});


$AppLockSettingsCopyWith<$Res> get settings;

}
/// @nodoc
class _$AppLockStateCopyWithImpl<$Res>
    implements $AppLockStateCopyWith<$Res> {
  _$AppLockStateCopyWithImpl(this._self, this._then);

  final AppLockState _self;
  final $Res Function(AppLockState) _then;

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? initialized = null,Object? settings = null,Object? locked = null,Object? authenticating = null,Object? lockIssue = freezed,Object? availability = null,Object? settingsBusy = null,Object? settingsIssue = freezed,Object? timeoutSaving = null,Object? settingsError = freezed,Object? settingsLoadError = freezed,}) {
  return _then(AppLockState(
initialized: null == initialized ? _self.initialized : initialized // ignore: cast_nullable_to_non_nullable
as bool,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as AppLockSettings,locked: null == locked ? _self.locked : locked // ignore: cast_nullable_to_non_nullable
as bool,authenticating: null == authenticating ? _self.authenticating : authenticating // ignore: cast_nullable_to_non_nullable
as bool,lockIssue: freezed == lockIssue ? _self.lockIssue : lockIssue // ignore: cast_nullable_to_non_nullable
as AppLockIssue?,availability: null == availability ? _self.availability : availability // ignore: cast_nullable_to_non_nullable
as AppLockAvailability,settingsBusy: null == settingsBusy ? _self.settingsBusy : settingsBusy // ignore: cast_nullable_to_non_nullable
as bool,settingsIssue: freezed == settingsIssue ? _self.settingsIssue : settingsIssue // ignore: cast_nullable_to_non_nullable
as AppLockIssue?,timeoutSaving: null == timeoutSaving ? _self.timeoutSaving : timeoutSaving // ignore: cast_nullable_to_non_nullable
as bool,settingsError: freezed == settingsError ? _self.settingsError : settingsError ,settingsLoadError: freezed == settingsLoadError ? _self.settingsLoadError : settingsLoadError ,
  ));
}
/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AppLockSettingsCopyWith<$Res> get settings {
  
  return $AppLockSettingsCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}
}


/// Adds pattern-matching-related methods to [AppLockState].
extension AppLockStatePatterns on AppLockState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppLockState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppLockState value)  $default,){
final _that = this;
switch (_that) {
case _AppLockState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppLockState value)?  $default,){
final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool initialized,  AppLockSettings settings,  bool locked,  bool authenticating,  AppLockIssue? lockIssue,  AppLockAvailability availability,  bool settingsBusy,  AppLockIssue? settingsIssue,  bool timeoutSaving,  Object? settingsError,  Object? settingsLoadError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
return $default(_that.initialized,_that.settings,_that.locked,_that.authenticating,_that.lockIssue,_that.availability,_that.settingsBusy,_that.settingsIssue,_that.timeoutSaving,_that.settingsError,_that.settingsLoadError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool initialized,  AppLockSettings settings,  bool locked,  bool authenticating,  AppLockIssue? lockIssue,  AppLockAvailability availability,  bool settingsBusy,  AppLockIssue? settingsIssue,  bool timeoutSaving,  Object? settingsError,  Object? settingsLoadError)  $default,) {final _that = this;
switch (_that) {
case _AppLockState():
return $default(_that.initialized,_that.settings,_that.locked,_that.authenticating,_that.lockIssue,_that.availability,_that.settingsBusy,_that.settingsIssue,_that.timeoutSaving,_that.settingsError,_that.settingsLoadError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool initialized,  AppLockSettings settings,  bool locked,  bool authenticating,  AppLockIssue? lockIssue,  AppLockAvailability availability,  bool settingsBusy,  AppLockIssue? settingsIssue,  bool timeoutSaving,  Object? settingsError,  Object? settingsLoadError)?  $default,) {final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
return $default(_that.initialized,_that.settings,_that.locked,_that.authenticating,_that.lockIssue,_that.availability,_that.settingsBusy,_that.settingsIssue,_that.timeoutSaving,_that.settingsError,_that.settingsLoadError);case _:
  return null;

}
}

}

/// @nodoc


class _AppLockState implements AppLockState {
  const _AppLockState({this.initialized = false, this.settings = const AppLockSettings(), this.locked = false, this.authenticating = false, this.lockIssue, this.availability = AppLockAvailability.unknown, this.settingsBusy = false, this.settingsIssue, this.timeoutSaving = false, this.settingsError, this.settingsLoadError});
  

@override@JsonKey() final  bool initialized;
@override@JsonKey() final  AppLockSettings settings;
@override@JsonKey() final  bool locked;
@override@JsonKey() final  bool authenticating;
@override final  AppLockIssue? lockIssue;
@override@JsonKey() final  AppLockAvailability availability;
@override@JsonKey() final  bool settingsBusy;
@override final  AppLockIssue? settingsIssue;
@override@JsonKey() final  bool timeoutSaving;
@override final  Object? settingsError;
@override final  Object? settingsLoadError;

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppLockStateCopyWith<_AppLockState> get copyWith => __$AppLockStateCopyWithImpl<_AppLockState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppLockState&&(identical(other.initialized, initialized) || other.initialized == initialized)&&(identical(other.settings, settings) || other.settings == settings)&&(identical(other.locked, locked) || other.locked == locked)&&(identical(other.authenticating, authenticating) || other.authenticating == authenticating)&&(identical(other.lockIssue, lockIssue) || other.lockIssue == lockIssue)&&(identical(other.availability, availability) || other.availability == availability)&&(identical(other.settingsBusy, settingsBusy) || other.settingsBusy == settingsBusy)&&(identical(other.settingsIssue, settingsIssue) || other.settingsIssue == settingsIssue)&&(identical(other.timeoutSaving, timeoutSaving) || other.timeoutSaving == timeoutSaving)&&const DeepCollectionEquality().equals(other.settingsError, settingsError)&&const DeepCollectionEquality().equals(other.settingsLoadError, settingsLoadError));
}


@override
int get hashCode {
    return Object.hash(runtimeType,initialized,settings,locked,authenticating,lockIssue,availability,settingsBusy,settingsIssue,timeoutSaving,const DeepCollectionEquality().hash(settingsError),const DeepCollectionEquality().hash(settingsLoadError));
}

@override
String toString() {
    return 'AppLockState(initialized: $initialized, settings: $settings, locked: $locked, authenticating: $authenticating, lockIssue: $lockIssue, availability: $availability, settingsBusy: $settingsBusy, settingsIssue: $settingsIssue, timeoutSaving: $timeoutSaving, settingsError: $settingsError, settingsLoadError: $settingsLoadError)';
}


}

/// @nodoc
abstract mixin class _$AppLockStateCopyWith<$Res> implements $AppLockStateCopyWith<$Res> {
  factory _$AppLockStateCopyWith(_AppLockState value, $Res Function(_AppLockState) _then) = __$AppLockStateCopyWithImpl;
@override @useResult
$Res call({
 bool initialized, AppLockSettings settings, bool locked, bool authenticating, AppLockIssue? lockIssue, AppLockAvailability availability, bool settingsBusy, AppLockIssue? settingsIssue, bool timeoutSaving, Object? settingsError, Object? settingsLoadError
});


@override $AppLockSettingsCopyWith<$Res> get settings;

}
/// @nodoc
class __$AppLockStateCopyWithImpl<$Res>
    implements _$AppLockStateCopyWith<$Res> {
  __$AppLockStateCopyWithImpl(this._self, this._then);

  final _AppLockState _self;
  final $Res Function(_AppLockState) _then;

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? initialized = null,Object? settings = null,Object? locked = null,Object? authenticating = null,Object? lockIssue = freezed,Object? availability = null,Object? settingsBusy = null,Object? settingsIssue = freezed,Object? timeoutSaving = null,Object? settingsError = freezed,Object? settingsLoadError = freezed,}) {
  return _then(_AppLockState(
initialized: null == initialized ? _self.initialized : initialized // ignore: cast_nullable_to_non_nullable
as bool,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as AppLockSettings,locked: null == locked ? _self.locked : locked // ignore: cast_nullable_to_non_nullable
as bool,authenticating: null == authenticating ? _self.authenticating : authenticating // ignore: cast_nullable_to_non_nullable
as bool,lockIssue: freezed == lockIssue ? _self.lockIssue : lockIssue // ignore: cast_nullable_to_non_nullable
as AppLockIssue?,availability: null == availability ? _self.availability : availability // ignore: cast_nullable_to_non_nullable
as AppLockAvailability,settingsBusy: null == settingsBusy ? _self.settingsBusy : settingsBusy // ignore: cast_nullable_to_non_nullable
as bool,settingsIssue: freezed == settingsIssue ? _self.settingsIssue : settingsIssue // ignore: cast_nullable_to_non_nullable
as AppLockIssue?,timeoutSaving: null == timeoutSaving ? _self.timeoutSaving : timeoutSaving // ignore: cast_nullable_to_non_nullable
as bool,settingsError: freezed == settingsError ? _self.settingsError : settingsError ,settingsLoadError: freezed == settingsLoadError ? _self.settingsLoadError : settingsLoadError ,
  ));
}

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AppLockSettingsCopyWith<$Res> get settings {
  
  return $AppLockSettingsCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}
}

// dart format on
